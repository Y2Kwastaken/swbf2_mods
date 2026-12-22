package install

import (
	"encoding/json"
	"errors"
	"fmt"
	"io/fs"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"testing"
)

// listed fills in the payload's list of files, as a release has it, and says it is of this kind and version.
func listed(t *testing.T, p *Payload, kind Kind, version string) *Payload {
	t.Helper()
	p.Kind, p.Version = kind, version
	for i := range p.Components {
		p.Components[i].Files = nil
	}
	for i := range p.Components {
		c := &p.Components[i]
		for _, it := range c.Items {
			root := it.Src
			if it.Kind == "loader" {
				root = it.SrcDir
			}
			filepath.WalkDir(filepath.Join(p.Dir, root), func(path string, d fs.DirEntry, err error) error {
				if err != nil {
					t.Fatal(err)
				}
				if !d.IsDir() {
					rel, _ := filepath.Rel(p.Dir, path)
					sha, _ := sha256File(path)
					c.Files = append(c.Files, File{filepath.ToSlash(rel), sha, fileSize(path)})
				}
				return nil
			})
		}
	}
	return reload(t, p)
}

func reload(t *testing.T, p *Payload) *Payload {
	t.Helper()
	b, _ := json.Marshal(p)
	put(t, filepath.Join(p.Dir, "payload.json"), string(b))
	q, err := LoadPayload(p.Dir)
	if err != nil {
		t.Fatal(err)
	}
	return q
}

// next makes version 1.0.1 of the pack: a changed file, a new one, one that is gone, a new mission.lvl for BFX and new loaders.
func next(t *testing.T) *Payload {
	p := payload(t)
	d := p.Dir
	put(t, filepath.Join(d, "cisplus", "bfx_cis_plus.lvl"), "CIS PLUS, better")
	put(t, filepath.Join(d, "cisplus", "mission.lvl"), bfxPatched+" and more")
	put(t, filepath.Join(d, "cvl", "CVL", "data", "_LVL_PC", "NEW", "new.lvl"), "a new map")
	os.Remove(filepath.Join(d, "cvl", "CVL", "data", "_LVL_PC", "core.lvl"))
	for n := 11; n <= 20; n++ {
		put(t, filepath.Join(d, "vpm", "slots", "custom_gc_"+string(rune('0'+n/10))+string(rune('0'+n%10))+".lvl"), "loader 2 vpm_LoaderSlot")
	}
	for i := range p.Components {
		for j := range p.Components[i].Items {
			if it := &p.Components[i].Items[j]; it.Kind == "patch" {
				it.PatchedSha = sum([]byte(bfxPatched + " and more"))
				it.PatchedShas = []string{sum([]byte(bfxPatched))}
			}
		}
		if p.Components[i].ID == "cisplus" {
			p.Components[i].Version = "1.3"
		}
	}
	return listed(t, p, KindMain, "1.0.1")
}

// patchFrom leaves in `to` only what differs from `from`, as a patch release does.
func patchFrom(t *testing.T, from, to *Payload) *Payload {
	t.Helper()
	to.Kind, to.Carried = KindPatch, nil
	for path, f := range to.files {
		if from.files[path].Sha == f.Sha {
			os.Remove(filepath.Join(to.Dir, path))
		} else {
			to.Carried = append(to.Carried, path)
		}
	}
	sort.Strings(to.Carried)
	return reload(t, to)
}

func tryPatch(t *testing.T, g Game, p *Payload) error {
	t.Helper()
	t.Setenv("BFPLUS_IGNORE_RUNNING", "1")
	_, err := Apply(g, p, Options{Mode: ModePatch})
	return err
}

// A patched game is the same, file by file, as one that got the new main release.
func TestPatchIsTheSameAsTheMainRelease(t *testing.T) {
	for _, comps := range [][]string{all, {"cvl", "vpm"}, {"bfx"}, {"bfx", "cisplus"}} {
		v1, v2 := listed(t, payload(t), KindMain, "1.0"), next(t)
		want := bare(t)
		run_(t, want, v2, ModeInstall, comps...)
		wantSnap := snapshot(t, want)

		g := bare(t)
		run_(t, g, v1, ModeInstall, comps...)
		plan := run_(t, g, patchFrom(t, v1, v2), ModePatch)
		got := snapshot(t, g)
		delete(wantSnap, manifestName) // (the time in it differs)
		delete(got, manifestName)
		same(t, wantSnap, got, strings.Join(comps, "+")+" patched")
		if len(plan.Summary) == 0 || !strings.Contains(plan.Summary[0], "from 1.0 to 1.0.1") {
			t.Errorf("summary: %v", plan.Summary)
		}
		m1, _ := ReadManifest(want)
		m2, _ := ReadManifest(g)
		m1.Time, m2.Time = "", ""
		a, _ := json.Marshal(m1)
		b, _ := json.Marshal(m2)
		if string(a) != string(b) {
			t.Errorf("%v: the records differ:\n%s\n%s", comps, a, b)
		}
		// again: nothing to do, and the uninstall still leaves the bare game
		if err := tryPatch(t, g, v2); err != nil {
			t.Errorf("the patch a second time: %v", err)
		}
		run_(t, g, v2, ModeUninstall)
		same(t, snapshot(t, bare(t)), snapshot(t, g), "uninstall after a patch")
	}
}

// A patch counts from the last main release, so patches in between can be skipped or not.
func TestPatchOverAnEarlierPatch(t *testing.T) {
	v1, v2, v3 := listed(t, payload(t), KindMain, "1.0"), next(t), next(t)
	put(t, filepath.Join(v3.Dir, "cisplus", "bfx_cis_plus.lvl"), "CIS PLUS, better still")
	v3 = listed(t, v3, KindMain, "1.0.2")
	p2, p3 := patchFrom(t, v1, v2), patchFrom(t, v1, v3)
	g, h := bare(t), bare(t)
	run_(t, g, v1, ModeInstall, all...)
	run_(t, h, v1, ModeInstall, all...)
	run_(t, g, p2, ModePatch)
	run_(t, g, p3, ModePatch)
	run_(t, h, p3, ModePatch)
	a, b := snapshot(t, g), snapshot(t, h)
	delete(a, manifestName)
	delete(b, manifestName)
	same(t, a, b, "1.0.1 then 1.0.2, and 1.0.2 at once")
	if err := tryPatch(t, g, p2); err == nil || IsNeedMain(err) || !strings.Contains(err.Error(), "newer") {
		t.Errorf("an older patch should be refused as older: %v", err)
	}
}

func TestPatchRefusals(t *testing.T) {
	v1, v2 := listed(t, payload(t), KindMain, "1.0"), next(t)
	p := patchFrom(t, v1, v2)
	refused := func(what string, g Game) {
		t.Helper()
		before := snapshot(t, g)
		if err := tryPatch(t, g, p); !IsNeedMain(err) {
			t.Errorf("%s: should ask for the main release, got %v", what, err)
		}
		same(t, before, snapshot(t, g), what)
	}
	refused("no pack", bare(t))

	installed := func() Game { g := bare(t); run_(t, g, v1, ModeInstall, all...); return g }
	g := installed()
	os.Remove(filepath.Join(g.Root, "addon/CVL/addme.script"))
	refused("a file the patch does not replace is missing", g)
	g = installed()
	put(t, filepath.Join(g.Root, "addon/BDT/addme.script"), "cut")
	refused("a file the patch does not replace has another size", g)
	g = installed()
	put(t, filepath.Join(g.Root, "addon/BFX/data/_LVL_PC/mission.lvl"), "another mod's missions")
	refused("BFX's mission.lvl was changed by another mod", g)

	// a release so old that the patch does not have all that changed since
	old := payload(t)
	put(t, filepath.Join(old.Dir, "bfx", "side", "BFX", "rep.lvl"), "older BFX rep")
	old = listed(t, old, KindMain, "0.5")
	g = bare(t)
	run_(t, g, old, ModeInstall, all...)
	refused("too old", g)
}

// What the patch has goes in, whatever happened to the file in the game since the install.
func TestPatchRepairs(t *testing.T) {
	v1, v2 := listed(t, payload(t), KindMain, "1.0"), next(t)
	want := bare(t)
	run_(t, want, v2, ModeInstall, all...)
	p := patchFrom(t, v1, v2)
	const mission, backup = "addon/BFX/data/_LVL_PC/mission.lvl", "mod_backups/BFX_mission.lvl"
	cases := map[string]struct {
		spoil func(g Game)
		says  string
	}{
		"changed by hand":     {func(g Game) { put(t, filepath.Join(g.Root, "data/_lvl_pc/bfx_cis_plus.lvl"), "changed by hand") }, "Put right"},
		"deleted":             {func(g Game) { os.Remove(filepath.Join(g.Root, "data/_lvl_pc/bfx_cis_plus.lvl")) }, "Put right"},
		"already new":         {func(g Game) { put(t, filepath.Join(g.Root, "data/_lvl_pc/bfx_cis_plus.lvl"), "CIS PLUS, better") }, ""},
		"BFX installed again": {func(g Game) { put(t, filepath.Join(g.Root, mission), bfxOriginal) }, "Put right"},
		"BFX installed again, no copy": {func(g Game) {
			put(t, filepath.Join(g.Root, mission), bfxOriginal)
			os.RemoveAll(filepath.Join(g.Root, "mod_backups"))
		}, "Put right"},
		"a file that is gone in the new version was changed": {func(g Game) { put(t, filepath.Join(g.Root, "addon/CVL/data/_LVL_PC/core.lvl"), "?") }, ""},
		"a loader deleted": {func(g Game) { os.Remove(filepath.Join(g.Root, "data/_lvl_pc/custom_gc_12.lvl")) }, "Put right"},
	}
	for name, c := range cases {
		g := bare(t)
		run_(t, g, v1, ModeInstall, all...)
		c.spoil(g)
		plan := run_(t, g, p, ModePatch)
		a, b := snapshot(t, want), snapshot(t, g)
		delete(a, manifestName)
		delete(b, manifestName)
		same(t, a, b, name)
		if !strings.Contains(strings.Join(plan.Summary, "\n"), c.says) {
			t.Errorf("%s: should say %q: %v", name, c.says, plan.Summary)
		}
		run_(t, g, v2, ModeUninstall)
		same(t, snapshot(t, bare(t)), snapshot(t, g), name+", then uninstalled")
	}

	// our mission.lvl without a copy of the original: patched all the same, with a warning
	g := bare(t)
	run_(t, g, v1, ModeInstall, all...)
	os.Remove(filepath.Join(g.Root, backup))
	plan := run_(t, g, p, ModePatch)
	if b, _ := os.ReadFile(filepath.Join(g.Root, mission)); string(b) != bfxPatched+" and more" || len(plan.Warnings) != 1 {
		t.Errorf("no copy of the original: %q, %v", b, plan.Warnings)
	}
}

// Another mod's file in the place of ours stays, and the rest is patched.
func TestPatchLeavesOtherModsAlone(t *testing.T) {
	v1, v2 := listed(t, payload(t), KindMain, "1.0"), next(t)
	p := patchFrom(t, v1, v2)
	g := bare(t)
	run_(t, g, v1, ModeInstall, all...)
	put(t, filepath.Join(g.Root, "dsound.dll"), "MZ another mod's sound")
	put(t, filepath.Join(g.Root, "data/_lvl_pc/custom_gc_12.lvl"), "another mod's script")
	plan := run_(t, g, p, ModePatch)
	for f, want := range map[string]string{"dsound.dll": "MZ another mod's sound", "data/_lvl_pc/custom_gc_12.lvl": "another mod's script",
		"data/_lvl_pc/custom_gc_13.lvl": "loader 2 vpm_LoaderSlot", "data/_lvl_pc/bfx_cis_plus.lvl": "CIS PLUS, better"} {
		if b, _ := os.ReadFile(filepath.Join(g.Root, f)); string(b) != want {
			t.Errorf("%s is %q", f, b)
		}
	}
	m, _ := ReadManifest(g)
	if l := m.Components["vpm"].Loaders; len(l) != 1 || l[0] != "custom_gc_13.lvl" || len(m.Components["netfix"].Files) != 0 || len(plan.Warnings) != 2 {
		t.Errorf("the record: %v %v, warnings %v", l, m.Components["netfix"].Files, plan.Warnings)
	}
}

// One mod installed by itself is not the pack.
func TestOneModByItself(t *testing.T) {
	v1, v2 := listed(t, payload(t), KindMain, "1.0"), next(t)
	p := patchFrom(t, v1, v2)
	single := listed(t, payload(t), KindSingle, "1.2")
	g := bare(t)
	run_(t, g, single, ModeInstall, "netfix")
	if err := tryPatch(t, g, p); !IsNeedMain(err) {
		t.Errorf("a mod by itself is not the pack: %v", err)
	}
	g = bare(t)
	run_(t, g, v1, ModeInstall, all...)
	run_(t, g, single, ModeInstall, "netfix")
	if m, _ := ReadManifest(g); m.Version != "1.0" {
		t.Errorf("a mod by itself changed the pack's version to %s", m.Version)
	}
}

// The payload of one mod by itself knows BFX by the hashes it carries.
func TestOneModThatNeedsBFX(t *testing.T) {
	p := listed(t, payload(t), KindMain, "1.0")
	bdx, bfx := *p.Component("bdx"), *patchItem(p, "BFX")
	p.Components, p.BFX, p.Kind = []Component{bdx}, &bfx, KindSingle
	p = reload(t, p)
	g, _ := fixture(t)
	run_(t, g, p, ModeInstall, "bdx")
	run_(t, g, p, ModeUninstall, "bdx")
}

func TestPatchThatFailsPutsEverythingBack(t *testing.T) {
	v1, v2 := listed(t, payload(t), KindMain, "1.0"), next(t)
	p := patchFrom(t, v1, v2)
	g := bare(t)
	run_(t, g, v1, ModeInstall, all...)
	before := snapshot(t, g)
	put(t, filepath.Join(p.Dir, p.Carried[len(p.Carried)-1]), "damaged on the way")
	put(t, filepath.Join(p.Dir, "cvl/CVL/data/_LVL_PC/NEW/new.lvl"), "damaged too")
	if err := tryPatch(t, g, p); err == nil || !strings.Contains(err.Error(), "put back") {
		t.Fatalf("a damaged file should stop the patch: %v", err)
	}
	same(t, before, snapshot(t, g), "after a patch that failed")
}

// The PC goes off after any number of changes: the next start puts everything back, and the patch then works.
func TestPatchStoppedHalfway(t *testing.T) {
	defer func() { stopAfter = -1 }()
	v1, v2 := listed(t, payload(t), KindMain, "1.0"), next(t)
	p := patchFrom(t, v1, v2)
	stops := 0
	for n := 0; ; n++ {
		g := bare(t)
		stopAfter = -1
		run_(t, g, v1, ModeInstall, all...)
		before := snapshot(t, g)
		stopAfter = n
		err := tryPatch(t, g, p)
		if err == nil {
			break
		}
		if !errors.Is(err, errStopped) {
			t.Fatal(err)
		}
		stops++
		stopAfter = -1
		if err := Recover(g); err != nil {
			t.Fatal(err)
		}
		same(t, before, snapshot(t, g), "after a stop")
		if exists(filepath.Join(g.Root, "addon/CVL/data/_LVL_PC/NEW")) || exists(g.undo()) {
			t.Error("something of the patch is left")
		}
		if err := tryPatch(t, g, p); err != nil {
			t.Fatalf("the patch after a stop: %v", err)
		}
	}
	if stops < 5 {
		t.Errorf("only %d places to stop were tried", stops)
	}
}

// A release unpacks beside the game and its files are moved into place.
func TestMoveInsteadOfCopy(t *testing.T) {
	t.Setenv("BFPLUS_IGNORE_RUNNING", "1")
	copied, moved := bare(t), bare(t)
	run_(t, copied, listed(t, payload(t), KindMain, "1.0"), ModeInstall, all...)
	p := listed(t, payload(t), KindMain, "1.0")
	if _, err := Apply(moved, p, Options{Mode: ModeInstall, Components: all, Move: true}); err != nil {
		t.Fatal(err)
	}
	a, b := snapshot(t, copied), snapshot(t, moved)
	delete(a, manifestName)
	delete(b, manifestName)
	same(t, a, b, "moved")
	m1, _ := ReadManifest(copied)
	m2, _ := ReadManifest(moved)
	for id, c := range m1.Components {
		same(t, c.Files, m2.Components[id].Files, "the record of "+id)
	}
	if exists(filepath.Join(p.Dir, "cvl/CVL/addme.script")) {
		t.Error("the files were copied, not moved")
	}
}

// An older BFX CIS Plus than this payload knows is still ours when the record says so.
func TestAnOlderPatchOfBFXIsOurs(t *testing.T) {
	g, p := bare(t), listed(t, payload(t), KindMain, "1.0")
	run_(t, g, p, ModeInstall, "bfx", "cisplus")
	q := next(t)
	patchItem(q, "BFX").PatchedShas = nil
	if r, _ := Scan(g, q); r.BFX != BFXOurs {
		t.Errorf("BFX is %s", r.BFX)
	}
	run_(t, g, q, ModeInstall, "cisplus")
}

func TestCompareVersions(t *testing.T) {
	for _, c := range []struct {
		a, b string
		want int
	}{{"0.1", "0.2.0", -1}, {"0.2.0", "0.2", 0}, {"0.10.0", "0.9.9", 1}, {"0.2.1", "0.2.1", 0}} {
		if got := CompareVersions(c.a, c.b); got != c.want {
			t.Errorf("%s and %s: %d", c.a, c.b, got)
		}
	}
}

// The 1.3 patch's switch for the colors of the map list: on with Conversion Lite, as it was without it.
func TestMapColors(t *testing.T) {
	off := func(g Game) string {
		return filepath.Join(g.Root, "addon", "AAA-v1.3patch", "settings", "noColors.txt")
	}
	v1, v2 := listed(t, payload(t), KindMain, "1.0"), next(t)
	full := next(t) // (patchFrom empties the other)
	p := patchFrom(t, v1, v2)

	for name, update := range map[string]func(Game){
		"main release": func(g Game) { run_(t, g, full, ModeInstall, "cvl", "vpm") },
		"patch":        func(g Game) { run_(t, g, p, ModePatch) },
	} {
		g := bare(t)
		run_(t, g, v1, ModeInstall, "cvl", "vpm")
		put(t, off(g), "")
		update(g)
		if exists(off(g)) || !exists(g.noColorsBackup()) {
			t.Fatalf("%s: the colors are still off", name)
		}
		put(t, off(g), "") // the player does not want them
		update(g)
		if !exists(off(g)) {
			t.Fatalf("%s: a player who switched the colors off again should keep them off", name)
		}
		os.Remove(off(g))
		run_(t, g, full, ModeUninstall)
		if !exists(off(g)) || exists(g.backups()) {
			t.Fatalf("%s: the player's setting should be back after the uninstall", name)
		}
	}

	// a game that is up to date already
	g := bare(t)
	run_(t, g, full, ModeInstall, "cvl")
	put(t, off(g), "")
	if plan := run_(t, g, p, ModePatch); exists(off(g)) || len(plan.Summary) != 1 {
		t.Fatalf("the same version again should still switch the colors on: %v", plan.Summary)
	}

	// without Conversion Lite it is not our business
	g = bare(t)
	put(t, off(g), "")
	run_(t, g, v1, ModeInstall, "vpm")
	run_(t, g, p, ModePatch)
	if !exists(off(g)) {
		t.Fatal("the colors were switched on without Conversion Lite")
	}
}

// Two mods with the same kind of loader lost their numbers: each gets one of its own.
func TestPatchGivesEachLoaderItsOwnNumber(t *testing.T) {
	two := func(p *Payload, text, version string) *Payload {
		var both Component
		for i := range p.Components {
			if p.Components[i].ID == "cisplus" {
				both = p.Components[i]
			}
		}
		for n := loaderMin; n <= loaderMax; n++ {
			put(t, filepath.Join(p.Dir, "cisplus", "slots", fmt.Sprintf("user_script_%d.lvl", n)), text+" bfx_cis_plus_LoaderSlot")
			put(t, filepath.Join(p.Dir, "laststand", "slots", fmt.Sprintf("user_script_%d.lvl", n)), text+" last_stand_LoaderSlot")
		}
		p.Components = append(p.Components, Component{ID: "laststand", Title: "Last Stand", Version: both.Version, Items: []Item{
			{Kind: "loader", LoaderKind: "user_script", SrcDir: "laststand/slots", Marker: []string{"last_stand_LoaderSlot"}},
		}})
		return listed(t, p, KindMain, version)
	}
	v1, v2 := two(payload(t), "loader", "1.0"), two(next(t), "loader 2", "1.0.1")
	p := patchFrom(t, v1, v2)
	spoil := map[string]func(f string){
		"overwritten": func(f string) { put(t, f, "another mod's script") },
		"deleted":     func(f string) { os.Remove(f) },
	}
	for first, one := range spoil {
		for second, other := range spoil {
			g := bare(t)
			run_(t, g, v1, ModeInstall, append([]string{"laststand"}, all...)...)
			one(filepath.Join(g.lvl(), "user_script_11.lvl"))
			other(filepath.Join(g.lvl(), "user_script_12.lvl"))
			run_(t, g, p, ModePatch)
			m, _ := ReadManifest(g)
			seen := map[string]bool{}
			for id, marker := range map[string]string{"cisplus": "bfx_cis_plus_LoaderSlot", "laststand": "last_stand_LoaderSlot"} {
				l := m.Components[id].Loaders
				if len(l) != 1 || seen[l[0]] || !fileHas(filepath.Join(g.lvl(), l[0]), loaderMaxSize, "loader 2 "+marker) {
					t.Errorf("11 %s, 12 %s: %s has %v", first, second, id, l)
					continue
				}
				seen[l[0]] = true
			}
		}
	}
}

// A mod that the player updated by itself is not set back by a patch of the pack.
func TestPatchKeepsANewerMod(t *testing.T) {
	v1, v2 := listed(t, payload(t), KindMain, "1.0"), next(t)
	p := patchFrom(t, v1, v2)
	single := payload(t)
	put(t, filepath.Join(single.Dir, "cisplus", "bfx_cis_plus.lvl"), "CIS PLUS, the newest")
	single.Component("cisplus").Version = "9.0"
	single = listed(t, single, KindSingle, "9.0")
	g := bare(t)
	run_(t, g, v1, ModeInstall, all...)
	run_(t, g, single, ModeInstall, "cisplus")
	run_(t, g, p, ModePatch)
	if b, _ := os.ReadFile(filepath.Join(g.lvl(), "bfx_cis_plus.lvl")); string(b) != "CIS PLUS, the newest" {
		t.Errorf("the newer mod was replaced: %q", b)
	}
	if m, _ := ReadManifest(g); m.Components["cisplus"].Version != "9.0" || m.Version != "1.0.1" {
		t.Errorf("the record: %s in %s", m.Components["cisplus"].Version, m.Version)
	}
}

// The player's color setting comes back even when they deleted Conversion Lite's folder.
func TestMapColorsWithoutTheFolder(t *testing.T) {
	v1 := listed(t, payload(t), KindMain, "1.0")
	for _, mode := range []Mode{ModeUninstall, ModeReset} {
		g := bare(t)
		off := filepath.Join(g.Root, "addon", "AAA-v1.3patch", "settings", "noColors.txt")
		put(t, off, "")
		run_(t, g, v1, ModeInstall, "cvl")
		os.RemoveAll(filepath.Join(g.Root, "addon", "CVL"))
		if mode == ModeReset {
			run_(t, g, v1, mode, "vpm")
		} else {
			run_(t, g, v1, mode)
		}
		if !exists(off) || exists(g.noColorsBackup()) {
			t.Errorf("%v: the setting did not come back", mode)
		}
	}
}
