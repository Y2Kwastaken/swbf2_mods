package install

import (
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"strconv"
)

// A patch is all or nothing. Before it touches the game it writes down what it is about to do (undo.json) and it keeps every file it
// replaces. When something fails, or the PC goes off in the middle, what was there is put back: at once, or by Recover on the next start.

const (
	undoFolder  = "modpack_undo" // in GameData
	journalName = "undo.json"
)

// change is one file of the game: replaced by Src, or removed when Src is empty.
type change struct {
	Rel string // under GameData, with /
	Src string
	Sha string // of Src
}

type journalEntry struct {
	Dest string `json:"dest"` // under GameData, with /
	Had  bool   `json:"had"`  // there was a file, and it is kept in the undo folder under its number
}

// stopAfter is for tests: it stops a run after that many changes, as a power cut would (nothing is put back).
var stopAfter = -1

var errStopped = fmt.Errorf("stopped by a test")

func (g Game) undo() string { return filepath.Join(g.Root, undoFolder) }

// transact makes all the changes, or none.
func transact(g Game, changes []change, progress func(int64)) error {
	if err := os.MkdirAll(g.undo(), 0o755); err != nil {
		return err
	}
	journal := make([]journalEntry, len(changes))
	for i, c := range changes {
		journal[i] = journalEntry{Dest: c.Rel, Had: exists(filepath.Join(g.Root, filepath.FromSlash(c.Rel)))}
	}
	if err := writeJournal(g, journal); err != nil {
		return err
	}
	for i, c := range changes {
		if i == stopAfter {
			return errStopped
		}
		if err := makeChange(g, c, i, journal[i].Had, progress); err != nil {
			if back := Recover(g); back != nil {
				return fmt.Errorf("%w; and putting the old files back failed too: %v (run this again to finish it)", err, back)
			}
			return fmt.Errorf("%w (the old files were put back)", err)
		}
	}
	// without its journal the undo folder means nothing: this is the moment the patch is done
	if err := os.Remove(filepath.Join(g.undo(), journalName)); err != nil {
		return err
	}
	os.RemoveAll(g.undo())
	return nil
}

func makeChange(g Game, c change, n int, had bool, progress func(int64)) error {
	dest := filepath.Join(g.Root, filepath.FromSlash(c.Rel))
	if had {
		if err := os.Rename(dest, kept(g, n)); err != nil {
			return err
		}
	}
	if c.Src == "" {
		return nil
	}
	sha, err := copyFileSum(c.Src, dest, progress)
	if err != nil {
		return err
	}
	if c.Sha != "" && sha != c.Sha {
		return fmt.Errorf("%s of the patch is damaged: download the patch again", filepath.Base(c.Src))
	}
	return nil
}

func kept(g Game, n int) string { return filepath.Join(g.undo(), strconv.Itoa(n)) }

func writeJournal(g Game, journal []journalEntry) error {
	b, err := json.MarshalIndent(journal, "", " ")
	if err != nil {
		return err
	}
	path := filepath.Join(g.undo(), journalName)
	f, err := os.Create(path + ".tmp")
	if err != nil {
		return err
	}
	if _, err = f.Write(b); err == nil {
		err = f.Sync()
	}
	if cerr := f.Close(); err == nil {
		err = cerr
	}
	if err != nil {
		return err
	}
	return os.Rename(path+".tmp", path)
}

// Recover puts back what a patch that did not finish had changed. It does nothing when there was none.
func Recover(g Game) error {
	b, err := os.ReadFile(filepath.Join(g.undo(), journalName))
	if os.IsNotExist(err) {
		return os.RemoveAll(g.undo()) // a finished patch that was stopped while it cleaned up, or nothing at all
	} else if err != nil {
		return err
	}
	var journal []journalEntry
	if err := json.Unmarshal(b, &journal); err != nil {
		return fmt.Errorf("%s/%s cannot be read: %w", undoFolder, journalName, err)
	}
	for i, e := range journal {
		dest := filepath.Join(g.Root, filepath.FromSlash(e.Dest))
		os.Remove(dest + tmpSuffix)
		switch {
		case e.Had && exists(kept(g, i)):
			if err := os.MkdirAll(filepath.Dir(dest), 0o755); err != nil { // (a folder of new files may have been emptied and removed)
				return err
			}
			if err := os.Rename(kept(g, i), dest); err != nil {
				return err
			}
		case !e.Had && exists(dest):
			if err := os.Remove(dest); err != nil {
				return err
			}
			removeEmptyFolders(g, filepath.Dir(dest))
		}
	}
	if err := os.Remove(filepath.Join(g.undo(), journalName)); err != nil {
		return err
	}
	return os.RemoveAll(g.undo())
}

// removeEmptyFolders takes out a folder with nothing in it, and the ones above it that this leaves empty, up to GameData.
func removeEmptyFolders(g Game, dir string) {
	for dir != g.Root && len(dir) > len(g.Root) && os.Remove(dir) == nil {
		dir = filepath.Dir(dir)
	}
}
