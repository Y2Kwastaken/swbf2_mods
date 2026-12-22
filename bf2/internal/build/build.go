// Package build makes the mods: Haxe to scripts, scripts and models to the game's files (with the Mod Tools), and C to DLLs. Everything is
// tried out in a simulated game first.
package build

import (
	_ "embed"
	"errors"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"strings"
	"sync"

	"bf2/internal/haxe"
	"bf2/internal/lvl"
	"bf2/internal/modtools"
	"bf2/internal/repo"
)

// Builder builds mods of a repository.
type Builder struct {
	Repo  repo.Repo
	Game  string // GameData
	Tools modtools.Tools
	Log   io.Writer
}

// New is a builder with the settings of this PC.
func New(r repo.Repo, log io.Writer) (*Builder, error) {
	b := &Builder{Repo: r, Game: r.Setting("SWBF2_GAMEDATA"), Log: log}
	b.Tools = modtools.Tools{Folder: r.ModTools(), Log: log}
	if b.Game == "" || !exists(b.Game) {
		return nil, errors.New("set SWBF2_GAMEDATA in build.local to the game's GameData folder")
	}
	return b, nil
}

// job is one mod being built.
type job struct {
	*Builder
	mod     repo.Mod
	project string // the folder with build.hxml
	dir     string // project/build
	code    string // the script

	texts lvl.Texts // the game's own text, once it is read
}

// Build builds a mod. With check it stops after the simulated game.
func (b *Builder) Build(m repo.Mod, check bool) error {
	if m.Kind == "dll" {
		if check {
			return nil
		}
		return b.dll(m)
	}
	inner, _, ok := strings.Cut("/"+m.Output, "/build/")
	if !ok {
		return fmt.Errorf("%s: the output of a Haxe mod is in a folder build", m.Title)
	}
	j := &job{Builder: b, mod: m, project: b.Repo.Path(m.Dir, inner)}
	j.dir = filepath.Join(j.project, "build")
	if err := j.build(check); err != nil {
		return fmt.Errorf("%s: %w", m.Title, err)
	}
	return nil
}

func (j *job) say(format string, a ...any) { fmt.Fprintf(j.Log, "== "+format+"\n", a...) }

func (j *job) build(check bool) (err error) {
	if err := os.RemoveAll(j.dir); err != nil {
		return err
	}
	if err := os.MkdirAll(j.path("scripts"), 0o755); err != nil {
		return err
	}
	if j.code, err = haxe.Compile(j.project, j.dir, j.Log); err != nil {
		return err
	}
	if err := j.write("scripts/addon.lua", j.code); err != nil {
		return err
	}
	c, err := describe(j.path("scripts"), "addon")
	os.Remove(j.path("scripts/addon.lua"))
	if err != nil {
		return err
	}
	if j.texts, err = lvl.ReadTexts(lvl.Find("data/_lvl_pc/core.lvl", j.Game)); err != nil {
		return err
	}
	switch {
	case c.script != nil:
		err = j.scriptMod(c.script, check)
	case c.menus != nil:
		err = j.menuMod(c.menus, check)
	default:
		err = j.addon(c.addon, check)
	}
	if err == nil && !check {
		j.say("built %s", j.path())
	}
	return err
}

// path is a file of the build folder.
func (j *job) path(parts ...string) string {
	return filepath.Join(append([]string{j.dir}, parts...)...)
}

func (j *job) write(name, text string) error { return save(j.path(name), []byte(text)) }

func save(path string, data []byte) error {
	if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
		return err
	}
	return os.WriteFile(path, data, 0o644)
}

func copyTo(from, to string) error {
	b, err := os.ReadFile(from)
	if err != nil {
		return err
	}
	return save(to, b)
}

func exists(p string) bool { _, err := os.Stat(p); return err == nil }

// made checks that a tool made a file: the Mod Tools can fail without saying so.
func made(path string) error {
	if st, err := os.Stat(path); err != nil || st.Size() == 0 {
		return fmt.Errorf("%s was not made (see the Mod Tools' .log files near it)", path)
	}
	return nil
}

// all does things at the same time and gives their errors.
func all(do ...func() error) error {
	errs := make([]error, len(do))
	var wg sync.WaitGroup
	for i, f := range do {
		wg.Add(1)
		go func() {
			defer wg.Done()
			errs[i] = f()
		}()
	}
	wg.Wait()
	return errors.Join(errs...)
}

// sideFile is where a side file of the game (or of BFX) is: `SIDE\bfx\cis.lvl`.
func (b *Builder) sideFile(file string) (string, error) {
	if f := lvl.Find(file, filepath.Join(b.Game, "data", "_lvl_pc")); f != "" {
		return f, nil
	}
	return "", fmt.Errorf("there is no side file %s", file)
}
