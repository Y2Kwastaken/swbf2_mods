package install

import (
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"runtime"
	"slices"
	"sort"
	"strings"
)

// A Game is the GameData folder: the one with BattlefrontII.exe.
type Game struct{ Root string }

func (g Game) lvl() string { return ci(g.Root, "data", "_lvl_pc") }

func (g Game) addons() string { return ci(g.Root, "addon") }

func (g Game) backups() string { return filepath.Join(g.Root, "mod_backups") }

func (g Game) Valid() error {
	if !isDir(g.lvl()) {
		return fmt.Errorf("%s has no data/_lvl_pc: it is not the GameData folder (the one with BattlefrontII.exe)", g.Root)
	}
	return nil
}

// Found is one thing of ours in the game folder.
type Found struct {
	Component string `json:"component"`
	Kind      string `json:"kind"` // file, tree, loader, settings
	Path      string `json:"path"`
	Slot      int    `json:"slot,omitempty"`
	LoaderOf  string `json:"loaderOf,omitempty"` // custom_gc or user_script
}

type BFXState string

const (
	BFXMissing  BFXState = "missing"
	BFXOriginal BFXState = "original" // BFX 2.2's mission.lvl
	BFXOurs     BFXState = "ours"     // patched by a BFX CIS Plus
	BFXUnknown  BFXState = "unknown"  // something else: another version of BFX, or another mod's patch
)

type Report struct {
	Game      string    `json:"game"`
	Patch13   bool      `json:"patch13"`
	BFX       BFXState  `json:"bfx"`
	BFXBackup bool      `json:"bfxBackup"` // mod_backups/BFX_mission.lvl is the original
	DT2       bool      `json:"dt2"`
	Found     []Found   `json:"found"`
	Manifest  *Manifest `json:"manifest,omitempty"`
	// InstalledVersion: the version of the pack that is in the game ("" when none is recorded).
	InstalledVersion string              `json:"installedVersion,omitempty"`
	Running          bool                `json:"running"`
	Warnings         []string            `json:"warnings,omitempty"`
	Installed        map[string][]string `json:"installed"` // component -> what was found (names)
}

// addonsOf is the addons that may be ours: the known ones, and those that this installer brings itself (a mod outside of the pack).
func addonsOf(p *Payload) []knownAddon {
	all := slices.Clone(knownAddons)
	if p == nil {
		return all
	}
	for _, c := range p.Components {
		for _, it := range c.Items {
			folder, ok := strings.CutPrefix(it.Dest, "addon/")
			if it.Kind != "tree" || !ok || strings.Contains(folder, "/") ||
				slices.ContainsFunc(all, func(k knownAddon) bool { return strings.EqualFold(k.Folder, folder) }) {
				continue
			}
			all = append(all, knownAddon{c.ID, folder, folder + ": addon"})
		}
	}
	return all
}

// Scan looks at the game folder. It changes nothing.
func Scan(g Game, p *Payload) (*Report, error) {
	if err := g.Valid(); err != nil {
		return nil, err
	}
	r := &Report{Game: g.Root, Installed: map[string][]string{}}
	r.Running = GameRunning()
	r.Patch13 = exists(ci(g.lvl(), "user_script_10.lvl")) || isDir(ci(g.addons(), "AAA-v1.3patch"))
	r.DT2 = isDir(ci(g.addons(), "BDT"))
	r.BFX, r.BFXBackup = bfxState(g, p)

	// loaders
	for _, kl := range knownLoaders {
		for n := loaderMin; n <= loaderMax; n++ {
			f := ci(g.lvl(), fmt.Sprintf("%s_%d.lvl", kl.Kind, n))
			if st, err := os.Stat(f); err == nil && st.Size() <= loaderMaxSize && fileHas(f, loaderMaxSize, kl.Marker...) {
				r.Found = append(r.Found, Found{kl.Component, "loader", f, n, kl.Kind})
			}
		}
	}
	// files by name
	if entries, err := os.ReadDir(g.lvl()); err == nil {
		for _, e := range entries {
			name := strings.ToLower(e.Name())
			if e.IsDir() || !strings.HasSuffix(name, ".lvl") {
				continue
			}
			for _, kp := range knownPrefixes {
				if strings.HasPrefix(name, kp.Prefix) {
					r.Found = append(r.Found, Found{Component: kp.Component, Kind: "file", Path: filepath.Join(g.lvl(), e.Name())})
				}
			}
		}
	}
	// DLLs: ours only with our marker inside; another mod's stays
	seen := map[string]bool{}
	for _, d := range knownDLLs {
		f := ci(g.Root, d.File)
		if !exists(f) {
			continue
		}
		if fileHas(f, 8<<20, d.Marker...) {
			r.Found = append(r.Found, Found{Component: d.Component, Kind: "file", Path: f})
			seen[d.File] = true
		}
	}
	for _, d := range knownDLLs {
		if f := ci(g.Root, d.File); exists(f) && !seen[d.File] {
			seen[d.File] = true
			r.Warnings = append(r.Warnings, fmt.Sprintf("%s is another mod's: it stays, and what needs it will not be installed over it", d.File))
		}
	}
	// addons
	for _, ka := range addonsOf(p) {
		dir := ci(g.addons(), ka.Folder)
		if isDir(dir) && (ka.Marker == "" || fileHas(filepath.Join(dir, "addme.script"), 4<<20, ka.Marker)) {
			r.Found = append(r.Found, Found{Component: ka.Component, Kind: "tree", Path: dir})
		}
	}
	for _, kt := range knownTrees {
		if dir := ci(g.Root, strings.Split(kt.Path, "/")...); isDir(dir) {
			r.Found = append(r.Found, Found{Component: kt.Component, Kind: "tree", Path: dir})
		}
	}
	for _, kf := range knownFiles {
		f := ci(g.Root, strings.Split(kf.Path, "/")...)
		if !exists(f) || (len(kf.Marker) > 0 && !fileHas(f, loaderMaxSize*4, kf.Marker...)) {
			continue
		}
		if kf.Kind != "" {
			r.Found = append(r.Found, Found{kf.Component, "loader", f, kf.Slot, kf.Kind})
		} else {
			r.Found = append(r.Found, Found{Component: kf.Component, Kind: "file", Path: f})
		}
	}
	for _, ks := range knownSettings {
		if f := ci(g.Root, ks.File); exists(f) {
			r.Found = append(r.Found, Found{Component: ks.Component, Kind: "settings", Path: f})
		}
	}
	sort.SliceStable(r.Found, func(i, j int) bool { return r.Found[i].Path < r.Found[j].Path })
	for _, f := range r.Found {
		if f.Kind != "settings" {
			r.Installed[f.Component] = append(r.Installed[f.Component], filepath.Base(f.Path))
		}
	}
	if r.BFX == BFXOurs {
		r.Installed["cisplus"] = append(r.Installed["cisplus"], "BFX mission.lvl (patched)")
	}
	if r.Manifest, _ = ReadManifest(g); r.Manifest != nil {
		r.InstalledVersion = r.Manifest.Version
	}
	return r, nil
}

func missionPath(g Game, addon string) string {
	dir := ci(g.addons(), addon)
	if !isDir(dir) {
		return ""
	}
	p := ci(dir, "data", "_lvl_pc", "mission.lvl")
	if !exists(p) {
		return ""
	}
	return p
}

// patchItem is the payload's patch of BFX (the hashes), or nil when this pack has none.
func patchItem(p *Payload, addon string) *Item {
	if p == nil {
		return nil
	}
	if p.BFX != nil && strings.EqualFold(p.BFX.Addon, addon) {
		return p.BFX
	}
	for _, c := range p.Components {
		for i := range c.Items {
			if c.Items[i].Kind == "patch" && strings.EqualFold(c.Items[i].Addon, addon) {
				return &c.Items[i]
			}
		}
	}
	return nil
}

func (it *Item) isOurs(sha string) bool {
	if sha == it.PatchedSha {
		return true
	}
	for _, s := range it.PatchedShas {
		if s == sha {
			return true
		}
	}
	return false
}

func bfxState(g Game, p *Payload) (BFXState, bool) {
	path := missionPath(g, "BFX")
	if path == "" {
		return BFXMissing, false
	}
	it := patchItem(p, "BFX")
	if it == nil {
		return BFXUnknown, false
	}
	sha, err := sha256File(path)
	if err != nil {
		return BFXUnknown, false
	}
	backup := false
	if b := filepath.Join(g.backups(), "BFX_mission.lvl"); exists(b) {
		if bs, err := sha256File(b); err == nil && bs == it.OriginalSha {
			backup = true
		}
	}
	switch {
	case sha == it.OriginalSha:
		return BFXOriginal, backup
	case it.isOurs(sha), backup && recordedPatch(g, "BFX") == sha:
		return BFXOurs, backup
	}
	return BFXUnknown, backup
}

// recordedPatch is the hash of the mission.lvl that an install of ours put in an addon (a version this payload may not know).
func recordedPatch(g Game, addon string) string {
	m, err := ReadManifest(g)
	if err != nil {
		return ""
	}
	for _, c := range m.Components {
		if !strings.EqualFold(c.Patch, addon) {
			continue
		}
		for rel, sha := range c.Files {
			if strings.HasSuffix(strings.ToLower(rel), "/mission.lvl") {
				return sha
			}
		}
	}
	return ""
}

// GameRunning says whether the game is running: nothing is installed while it is, it holds its files open and reads them again.
func GameRunning() bool {
	if os.Getenv("BFPLUS_IGNORE_RUNNING") != "" {
		return false
	}
	if runtime.GOOS == "windows" {
		if underWine() {
			return runningOnLinux(`Z:\proc`) // (Proton's programs are not in this Wine's own list)
		}
		out, err := hidden(exec.Command("tasklist", "/FI", "IMAGENAME eq BattlefrontII.exe", "/NH")).Output()
		return err == nil && strings.Contains(strings.ToLower(string(out)), "battlefrontii.exe")
	}
	return runningOnLinux("/proc")
}

// underWine says whether this Windows program runs under Wine, where the Linux disk is drive Z.
func underWine() bool { return runtime.GOOS == "windows" && exists(`Z:\proc\version`) }

// System is what the player's PC runs: "windows" or "linux" (Wine too).
func System() string {
	if runtime.GOOS != "windows" || underWine() {
		return "linux"
	}
	return "windows"
}

var gameCommand = regexp.MustCompile(`(?i)GameData.BattlefrontII\.exe`)

func runningOnLinux(proc string) bool {
	entries, _ := os.ReadDir(proc)
	for _, e := range entries {
		if e.Name()[0] < '0' || e.Name()[0] > '9' {
			continue
		}
		if b, err := os.ReadFile(filepath.Join(proc, e.Name(), "cmdline")); err == nil && gameCommand.Match(b) {
			return true
		}
	}
	return false
}

// NeedName is a need in plain words.
func NeedName(n string) string {
	switch n {
	case NeedPatch13:
		return "the unofficial 1.3 patch"
	case NeedBFX:
		return "Battlefront Extreme 2.2"
	case NeedDT2:
		return "Dark Times II"
	}
	return n
}

// Has says whether the game folder has a need now.
func (r *Report) Has(n string) bool {
	switch n {
	case NeedPatch13:
		return r.Patch13
	case NeedBFX:
		return r.BFX == BFXOriginal || r.BFX == BFXOurs
	case NeedDT2:
		return r.DT2
	}
	return false
}

// Missing says what a component needs that it will not have. `brought`: needs that components of this run provide. `clean`: the run
// starts by taking everything of ours out, so what is in the game folder does not count, apart from the 1.3 patch (not ours).
func (r *Report) Missing(c *Component, brought map[string]bool, clean bool) []string {
	var out []string
	for _, n := range c.Needs {
		if brought[n] || (r.Has(n) && !(clean && n != NeedPatch13)) {
			continue
		}
		out = append(out, NeedName(n))
	}
	return out
}
