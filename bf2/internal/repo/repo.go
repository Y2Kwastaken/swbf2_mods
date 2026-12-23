// Package repo knows the repository: its mods (mod.json), the pack, and the settings of this PC.
package repo

import (
	"bufio"
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"slices"
	"strings"
)

// Repo is the root folder of the repository.
type Repo string

// Path is a file or folder of the repository.
func (r Repo) Path(parts ...string) string {
	return filepath.Join(append([]string{string(r)}, parts...)...)
}

// Here finds the repository that the current folder is in.
func Here() (Repo, error) {
	dir, err := os.Getwd()
	if err != nil {
		return "", err
	}
	for {
		if exists(filepath.Join(dir, "modpack", "pack.json")) {
			return Repo(dir), nil
		}
		up := filepath.Dir(dir)
		if up == dir {
			return "", errors.New("run this inside the repository (no modpack/pack.json was found)")
		}
		dir = up
	}
}

// Pack is modpack/pack.json.
type Pack struct {
	Name    string   `json:"name"`
	Version string   `json:"version"`
	Parts   []string `json:"parts"` // folders with a mod.json, in the order they are installed
}

// Mod is a mod.json: what a mod is, and where its built files are.
type Mod struct {
	ID       string   `json:"id"`
	Title    string   `json:"title"`
	Version  string   `json:"version"`
	About    string   `json:"about"`
	Needs    []string `json:"needs"`
	Wants    []string `json:"wants"`
	Provides string   `json:"provides"`

	// Kind: "match" (a script run in every match), "menus", "dll", "addon" (a folder in GameData/addon) or "files" (Items says which).
	Kind         string   `json:"kind"`
	Output       string   `json:"output"` // where the build leaves its files, in the mod's folder
	DLL          string   `json:"dll"`
	DLLMarker    []string `json:"dllMarker"` // text in the DLL that says it is ours
	LoaderMarker []string `json:"loaderMarker"`

	Items  []Item `json:"items"`
	Unpack *struct {
		Installer string `json:"installer"` // opened with innoextract, never run
		Folder    string `json:"folder"`
	} `json:"unpack"`

	Compile *struct { // the C sources of the DLL, and the options for the compiler
		Sources []string `json:"sources"`
		Flags   []string `json:"flags"`
	} `json:"compile"`

	Dir string `json:"-"` // in the repository
}

// Item is a file or folder of a mod of kind "files".
type Item struct {
	Kind   string   `json:"kind"`
	From   string   `json:"from"` // in the repository
	Src    string   `json:"src"`  // in the payload
	Dest   string   `json:"dest"`
	Marker []string `json:"marker"`
}

// ReadJSON reads a file that may only have what v has.
func ReadJSON(path string, v any) error {
	b, err := os.ReadFile(path)
	if err != nil {
		return err
	}
	dec := json.NewDecoder(bytes.NewReader(b))
	dec.DisallowUnknownFields()
	if err := dec.Decode(v); err != nil {
		return fmt.Errorf("%s: %w", path, err)
	}
	return nil
}

// Pack is the pack and its mods.
func (r Repo) Pack() (Pack, []Mod, error) {
	var p Pack
	if err := ReadJSON(r.Path("modpack", "pack.json"), &p); err != nil {
		return p, nil, err
	}
	var mods []Mod
	for _, part := range p.Parts {
		m, err := r.Mod(part)
		if err != nil {
			return p, nil, err
		}
		mods = append(mods, m)
	}
	return p, mods, nil
}

// Mod reads a mod's mod.json. dir is in the repository.
func (r Repo) Mod(dir string) (Mod, error) {
	m := Mod{Dir: dir}
	err := ReadJSON(r.Path(dir, "mod.json"), &m)
	return m, err
}

// Setting reads a path from the environment, or from build.local in the root of the repository (lines like NAME="value").
func (r Repo) Setting(name string) string {
	if v := os.Getenv(name); v != "" {
		return v
	}
	f, err := os.Open(r.Path("build.local"))
	if err != nil {
		return ""
	}
	defer f.Close()
	sc := bufio.NewScanner(f)
	for sc.Scan() {
		k, v, ok := strings.Cut(strings.TrimSpace(sc.Text()), "=")
		if ok && strings.TrimPrefix(k, "export ") == name {
			return os.ExpandEnv(strings.Trim(v, `"'`))
		}
	}
	return ""
}

// Find is a mod by its short name (cisplus) or its folder (bfx_cis_plus).
func (r Repo) Find(name string) (Mod, error) {
	_, mods, err := r.Pack()
	if err != nil {
		return Mod{}, err
	}
	var known []string
	for _, m := range mods {
		if m.ID == name || m.Dir == filepath.Clean(name) {
			return m, nil
		}
		known = append(known, m.ID)
	}
	for _, dir := range []string{name, filepath.Join("bf2_haxe", "examples", name)} { // (one that is not in the pack)
		if exists(r.Path(dir, "mod.json")) {
			return r.Mod(filepath.Clean(dir))
		}
	}
	files, _ := filepath.Glob(r.Path("*", "mod.json"))
	for _, f := range files { // (not in the pack either, but asked for by its short name)
		m, err := r.Mod(filepath.Base(filepath.Dir(f)))
		if err != nil {
			return m, err
		}
		if m.ID == name {
			return m, nil
		}
		if !slices.Contains(known, m.ID) {
			known = append(known, m.ID)
		}
	}
	return Mod{}, fmt.Errorf("there is no mod %q; there are %s", name, strings.Join(known, ", "))
}

func exists(p string) bool { _, err := os.Stat(p); return err == nil }

// ModTools is where Pandemic's Mod Tools are.
func (r Repo) ModTools() string {
	if t := r.Setting("BF2_MODTOOLS"); t != "" {
		return t
	}
	return filepath.Join(os.Getenv("HOME"), "BF2_ModTools")
}
