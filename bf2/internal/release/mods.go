// Package release makes what is handed out: the pack's main releases and patches, and a zip for each mod.
package release

import (
	"bf2/internal/repo"
	"bytes"
	"fmt"
	"io/fs"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"sort"
	"strings"

	"bf2/internal/install"
)

// Repo is the repository, with what makes the releases.
type Repo struct{ repo.Repo }

func findRepo() (Repo, error) {
	r, err := repo.Here()
	return Repo{r}, err
}

// stage gathers a mod's files into the payload folder and says how they are installed.
func (r Repo) stage(m repo.Mod, payload string) (install.Component, error) {
	c := install.Component{ID: m.ID, Title: m.Title, Version: m.Version, About: m.About, Needs: m.Needs, Wants: m.Wants, Provides: m.Provides}
	s := stager{repo: r, mod: m, payload: payload, c: &c}
	var err error
	switch m.Kind {
	case "files":
		err = s.files()
	case "dll":
		err = s.dll()
	case "menus":
		err = s.menus()
	case "match":
		err = s.match()
	case "addon":
		folder := filepath.Base(m.Output)
		err = s.tree(r.Path(m.Dir, m.Output), m.ID+"/"+folder, "addon/"+folder)
	default:
		err = fmt.Errorf("unknown kind %q", m.Kind)
	}
	if err == nil {
		c.Files, err = list(payload, m.ID)
	}
	if err != nil {
		return c, fmt.Errorf("%s: %w", m.Title, err)
	}
	for _, f := range c.Files {
		if !strings.Contains(f.Path, "/slots/") { // (only one of the loaders is installed)
			c.Size += f.Size
		}
	}
	return c, nil
}

type stager struct {
	repo    Repo
	mod     repo.Mod
	payload string
	c       *install.Component
}

func (s *stager) out(name string) string { return s.repo.Path(s.mod.Dir, s.mod.Output, name) }

func (s *stager) item(it install.Item) { s.c.Items = append(s.c.Items, it) }

func (s *stager) file(from, src, dest string, marker []string) error {
	s.item(install.Item{Kind: "file", Src: src, Dest: dest, Marker: marker})
	return link(from, filepath.Join(s.payload, src))
}

func (s *stager) tree(from, src, dest string) error {
	s.item(install.Item{Kind: "tree", Src: src, Dest: dest})
	return linkTree(from, filepath.Join(s.payload, src))
}

func (s *stager) files() error {
	if u := s.mod.Unpack; u != nil {
		if err := unpack(s.repo.Path(u.Installer), s.repo.Path(u.Folder)); err != nil {
			return err
		}
	}
	for _, it := range s.mod.Items {
		var err error
		if it.Kind == "tree" {
			err = s.tree(s.repo.Path(it.From), it.Src, it.Dest)
		} else {
			err = s.file(s.repo.Path(it.From), it.Src, it.Dest, it.Marker)
		}
		if err != nil {
			return err
		}
	}
	return nil
}

// unpack opens another mod's installer, once: `.done` marks a folder that is complete.
func unpack(installer, folder string) error {
	done := filepath.Join(folder, ".done")
	if exists(done) {
		return nil
	}
	if !exists(installer) {
		return fmt.Errorf("%s is missing", installer)
	}
	if err := os.RemoveAll(folder); err != nil {
		return err
	}
	if err := os.MkdirAll(folder, 0o755); err != nil {
		return err
	}
	if out, err := exec.Command("innoextract", "-s", "-m", "-d", folder, installer).CombinedOutput(); err != nil {
		return fmt.Errorf("innoextract could not open %s: %w\n%s", installer, err, out)
	}
	return os.WriteFile(done, []byte("ok"), 0o644)
}

func (s *stager) dll() error {
	from := s.out(s.mod.DLL)
	b, err := os.ReadFile(from)
	if err != nil {
		return err
	}
	for _, m := range s.mod.DLLMarker {
		if !bytes.Contains(b, []byte(m)) {
			return fmt.Errorf("%s does not have the text %q in it, which the installer knows it by", s.mod.DLL, m)
		}
	}
	return s.file(from, s.mod.ID+"/"+s.mod.DLL, s.mod.DLL, s.mod.DLLMarker)
}

// levels puts in the .lvl files of the build's output folder.
func (s *stager) levels() error {
	found, err := filepath.Glob(s.out("*.lvl"))
	if err != nil {
		return err
	}
	if len(found) == 0 {
		return fmt.Errorf("%s has no .lvl files: build the mod first", s.out(""))
	}
	for _, f := range found {
		if err := s.file(f, s.mod.ID+"/"+filepath.Base(f), "data/_lvl_pc/"+filepath.Base(f), nil); err != nil {
			return err
		}
	}
	return nil
}

func (s *stager) loaders(kind string) error {
	src := s.mod.ID + "/slots"
	found, err := filepath.Glob(s.out("slots/" + kind + "_*.lvl"))
	if err != nil {
		return err
	}
	if len(found) != 10 {
		return fmt.Errorf("%s has %d loaders, not 10", s.out("slots"), len(found))
	}
	for _, f := range found {
		if err := link(f, filepath.Join(s.payload, src, filepath.Base(f))); err != nil {
			return err
		}
	}
	s.item(install.Item{Kind: "loader", LoaderKind: kind, SrcDir: src, Marker: s.mod.LoaderMarker})
	return nil
}

func (s *stager) menus() error {
	if err := s.levels(); err != nil {
		return err
	}
	if err := s.dll(); err != nil {
		return err
	}
	return s.loaders("custom_gc")
}

func (s *stager) match() error {
	if err := s.levels(); err != nil {
		return err
	}
	patches, _ := filepath.Glob(s.out("patches/*"))
	for _, dir := range patches {
		addon := filepath.Base(dir)
		var hashes [2]string
		for i, n := range []string{"original.sha256", "patched.sha256"} {
			b, err := os.ReadFile(filepath.Join(dir, n))
			if err != nil {
				return err
			}
			hashes[i] = strings.TrimSpace(string(b))
		}
		src := s.mod.ID + "/mission.lvl"
		if err := link(filepath.Join(dir, "mission.lvl"), filepath.Join(s.payload, src)); err != nil {
			return err
		}
		if sha, err := install.HashFile(filepath.Join(s.payload, src)); err != nil || sha != hashes[1] {
			return fmt.Errorf("the patched mission.lvl of %s does not match its hash", addon)
		}
		s.item(install.Item{Kind: "patch", Addon: addon, Src: src, OriginalSha: hashes[0], PatchedSha: hashes[1]})
	}
	return s.loaders("user_script")
}

// --- files

func exists(p string) bool { _, err := os.Stat(p); return err == nil }

// link puts a file at another place without using disk (a copy where that is not possible).
func link(from, to string) error {
	if err := os.MkdirAll(filepath.Dir(to), 0o755); err != nil {
		return err
	}
	if from, err := filepath.EvalSymlinks(from); err == nil && os.Link(from, to) == nil {
		return nil
	}
	b, err := os.ReadFile(from)
	if err != nil {
		return err
	}
	return os.WriteFile(to, b, 0o644)
}

func linkTree(from, to string) error {
	from, err := filepath.EvalSymlinks(from)
	if err != nil {
		return err
	}
	return filepath.WalkDir(from, func(p string, d fs.DirEntry, err error) error {
		if err != nil || d.IsDir() {
			return err
		}
		rel, _ := filepath.Rel(from, p)
		return link(p, filepath.Join(to, rel))
	})
}

// list names the files under a folder of the payload, with their hashes.
func list(payload, folder string) ([]install.File, error) {
	var out []install.File
	err := filepath.WalkDir(filepath.Join(payload, folder), func(p string, d fs.DirEntry, err error) error {
		if err != nil || d.IsDir() {
			return err
		}
		info, err := d.Info()
		if err != nil {
			return err
		}
		sha, err := install.HashFile(p)
		if err != nil {
			return err
		}
		rel, _ := filepath.Rel(payload, p)
		out = append(out, install.File{Path: filepath.ToSlash(rel), Sha: sha, Size: info.Size()})
		return nil
	})
	sort.Slice(out, func(i, j int) bool { return out[i].Path < out[j].Path })
	return out, err
}

var notWord = regexp.MustCompile(`\W+`)

// fileName is a title as part of a file's name.
func fileName(title string) string { return notWord.ReplaceAllString(title, "_") }
