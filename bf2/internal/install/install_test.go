package install

import (
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"testing"
)

func sum(b []byte) string { h := sha256.Sum256(b); return hex.EncodeToString(h[:]) }

func put(t *testing.T, path string, content string) {
	t.Helper()
	if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(path, []byte(content), 0o644); err != nil {
		t.Fatal(err)
	}
}

const (
	bfxOriginal = "BFX ORIGINAL MISSION"
	bfxPatched  = "BFX PATCHED MISSION v1.2"
	dtLoader    = "Dark Times II loader: Dark Times: The Rising Son"
)

// payload builds a small pack with the same shape as the real one.
func payload(t *testing.T) *Payload {
	dir := t.TempDir()
	for _, n := range []string{"vanilla_plus_menus.lvl", "vanilla_plus_menus_hud70.lvl"} {
		put(t, filepath.Join(dir, "vpm", n), "VPM "+n)
	}
	put(t, filepath.Join(dir, "vpm", "dinput8.dll"), "MZ vpm_SaveSettings vpm_LoadSettings")
	for n := 11; n <= 20; n++ {
		put(t, filepath.Join(dir, "vpm", "slots", fmt.Sprintf("custom_gc_%d.lvl", n)), "loader vpm_LoaderSlot")
		put(t, filepath.Join(dir, "cisplus", "slots", fmt.Sprintf("user_script_%d.lvl", n)), "loader bfx_cis_plus_LoaderSlot")
	}
	put(t, filepath.Join(dir, "netfix", "dsound.dll"), "MZ swbf2_netfix 1.3")
	put(t, filepath.Join(dir, "cisplus", "bfx_cis_plus.lvl"), "CIS PLUS")
	put(t, filepath.Join(dir, "cisplus", "bfx_cis_plus_bx.lvl"), "BX")
	put(t, filepath.Join(dir, "cisplus", "mission.lvl"), bfxPatched)
	put(t, filepath.Join(dir, "cvl", "CVL", "addme.script"), "CVL: addon x is not installed")
	put(t, filepath.Join(dir, "cvl", "CVL", "data", "_LVL_PC", "core.lvl"), "CVL core")
	put(t, filepath.Join(dir, "bdx", "BDX", "addme.script"), "BDX: addon x is not installed")
	put(t, filepath.Join(dir, "bfx", "addon", "BFX", "addme.script"), "bfx")
	put(t, filepath.Join(dir, "bfx", "addon", "BFX", "data", "_LVL_PC", "mission.lvl"), bfxOriginal)
	put(t, filepath.Join(dir, "bfx", "side", "BFX", "rep.lvl"), "BFX rep")
	put(t, filepath.Join(dir, "bfx", "fpm", "rep", "repgree.lvl"), "gree")
	put(t, filepath.Join(dir, "dt2", "addon", "BDT", "addme.script"), "dark times")
	put(t, filepath.Join(dir, "dt2", "custom_gc_11.lvl"), dtLoader)
	p := &Payload{Name: "Battlefront Plus Pack", Version: "1.0", Dir: dir, Components: []Component{
		{ID: "bfx", Title: "Battlefront Extreme", Version: "2.2", Needs: []string{NeedPatch13}, Provides: NeedBFX, Items: []Item{
			{Kind: "tree", Src: "bfx/addon/BFX", Dest: "addon/BFX"},
			{Kind: "tree", Src: "bfx/side/BFX", Dest: "data/_lvl_pc/side/BFX"},
			{Kind: "file", Src: "bfx/fpm/rep/repgree.lvl", Dest: "data/_lvl_pc/fpm/rep/repgree.lvl"},
		}},
		{ID: "dt2", Title: "Dark Times II", Version: "2", Needs: []string{NeedPatch13}, Provides: NeedDT2, Items: []Item{
			{Kind: "tree", Src: "dt2/addon/BDT", Dest: "addon/BDT"},
			{Kind: "file", Src: "dt2/custom_gc_11.lvl", Dest: "data/_lvl_pc/custom_gc_11.lvl", Marker: []string{"Dark Times: The Rising Son"}},
		}},
		{ID: "vpm", Title: "Vanilla Plus Menus", Version: "1.0", Needs: []string{NeedPatch13}, Items: []Item{
			{Kind: "file", Src: "vpm/vanilla_plus_menus.lvl", Dest: "data/_lvl_pc/vanilla_plus_menus.lvl"},
			{Kind: "file", Src: "vpm/vanilla_plus_menus_hud70.lvl", Dest: "data/_lvl_pc/vanilla_plus_menus_hud70.lvl"},
			{Kind: "file", Src: "vpm/dinput8.dll", Dest: "dinput8.dll", Marker: []string{"vpm_SaveSettings"}},
			{Kind: "loader", LoaderKind: "custom_gc", SrcDir: "vpm/slots", Marker: []string{"vpm_LoaderSlot"}},
		}},
		{ID: "netfix", Title: "Net fix", Version: "1.3", Items: []Item{
			{Kind: "file", Src: "netfix/dsound.dll", Dest: "dsound.dll", Marker: []string{"swbf2_netfix"}},
		}},
		{ID: "cisplus", Title: "BFX CIS Plus", Version: "1.2", Needs: []string{NeedPatch13, NeedBFX}, Items: []Item{
			{Kind: "file", Src: "cisplus/bfx_cis_plus.lvl", Dest: "data/_lvl_pc/bfx_cis_plus.lvl"},
			{Kind: "file", Src: "cisplus/bfx_cis_plus_bx.lvl", Dest: "data/_lvl_pc/bfx_cis_plus_bx.lvl"},
			{Kind: "patch", Addon: "BFX", Src: "cisplus/mission.lvl", OriginalSha: sum([]byte(bfxOriginal)), PatchedSha: sum([]byte(bfxPatched))},
			{Kind: "loader", LoaderKind: "user_script", SrcDir: "cisplus/slots", Marker: []string{"bfx_cis_plus_LoaderSlot"}},
		}},
		{ID: "cvl", Title: "Conversion Lite", Version: "0.3.1", Needs: []string{NeedPatch13}, Wants: []string{NeedBFX}, Items: []Item{
			{Kind: "tree", Src: "cvl/CVL", Dest: "addon/CVL"},
		}},
		{ID: "bdx", Title: "BFX for Dark Times", Version: "0.2.1", Needs: []string{NeedPatch13, NeedBFX, NeedDT2}, Items: []Item{
			{Kind: "tree", Src: "bdx/BDX", Dest: "addon/BDX"},
		}},
	}}
	return listed(t, p, "", "1.0")
}

// fixture: a game folder with the 1.3 patch, and BFX 2.2 and Dark Times II (with its custom_gc_11) put there by their own installers.
func fixture(t *testing.T) (Game, *Payload) {
	g := bare(t)
	oldInstallers(t, g)
	return g, payload(t)
}

func oldInstallers(t *testing.T, g Game) {
	root := g.Root
	put(t, filepath.Join(root, "data", "_lvl_pc", "custom_gc_11.lvl"), dtLoader)
	put(t, filepath.Join(root, "addon", "BDT", "addme.script"), "dark times")
	put(t, filepath.Join(root, "addon", "BFX", "data", "_LVL_PC", "mission.lvl"), bfxOriginal)
	put(t, filepath.Join(root, "addon", "BFX", "addme.script"), "bfx")
	put(t, filepath.Join(root, "addon", "BFX", "unins000.dat"), "its own uninstaller")
	put(t, filepath.Join(root, "data", "_lvl_pc", "side", "BFX", "rep.lvl"), "BFX rep")
	put(t, filepath.Join(root, "data", "_lvl_pc", "fpm", "rep", "repgree.lvl"), "gree")
}

// bare: the game with the 1.3 patch and nothing else.
func bare(t *testing.T) Game {
	root := filepath.Join(t.TempDir(), "GameData")
	put(t, filepath.Join(root, "BattlefrontII.exe"), "EXE")
	put(t, filepath.Join(root, "data", "_lvl_pc", "common.lvl"), "common")
	put(t, filepath.Join(root, "data", "_lvl_pc", "user_script_10.lvl"), "v1.3 loader")
	put(t, filepath.Join(root, "data", "_lvl_pc", "custom_gc_10.lvl"), "v1.3 menu loader")
	put(t, filepath.Join(root, "addon", "AAA-v1.3patch", "addme.script"), "patch")
	return Game{Root: root}
}

// snapshot: every file under the game folder and its hash (the install log aside).
func snapshot(t *testing.T, g Game) map[string]string {
	out := map[string]string{}
	filepath.Walk(g.Root, func(p string, info os.FileInfo, err error) error {
		if err != nil || info.IsDir() || strings.HasSuffix(p, "modpack_install.log") {
			return nil
		}
		rel, _ := filepath.Rel(g.Root, p)
		s, _ := sha256File(p)
		out[filepath.ToSlash(rel)] = s
		return nil
	})
	return out
}

func same(t *testing.T, a, b map[string]string, what string) {
	t.Helper()
	var diff []string
	for k, v := range a {
		if w, ok := b[k]; !ok {
			diff = append(diff, "gone: "+k)
		} else if v != w {
			diff = append(diff, "changed: "+k)
		}
	}
	for k := range b {
		if _, ok := a[k]; !ok {
			diff = append(diff, "new: "+k)
		}
	}
	sort.Strings(diff)
	if len(diff) > 0 {
		t.Fatalf("%s: %s", what, strings.Join(diff, "; "))
	}
}

func run_(t *testing.T, g Game, p *Payload, mode Mode, comps ...string) *Plan {
	t.Helper()
	t.Setenv("BFPLUS_IGNORE_RUNNING", "1")
	plan, err := Apply(g, p, Options{Mode: mode, Components: comps})
	if err != nil {
		t.Fatalf("%s %v: %v", mode, comps, err)
	}
	return plan
}

var all = []string{"bfx", "dt2", "vpm", "netfix", "cisplus", "cvl", "bdx"}

func TestInstallEverythingThenUninstallLeavesTheGameAsItWas(t *testing.T) {
	g, p := bare(t), payload(t)
	before := snapshot(t, g)
	run_(t, g, p, ModeInstall, all...)
	for _, f := range []string{"data/_lvl_pc/vanilla_plus_menus.lvl", "dinput8.dll", "dsound.dll", "data/_lvl_pc/custom_gc_12.lvl", "data/_lvl_pc/user_script_11.lvl",
		"data/_lvl_pc/bfx_cis_plus_bx.lvl", "addon/CVL/addme.script", "addon/BDX/addme.script", "mod_backups/BFX_mission.lvl", manifestName,
		"addon/BFX/addme.script", "data/_lvl_pc/side/BFX/rep.lvl", "data/_lvl_pc/fpm/rep/repgree.lvl", "addon/BDT/addme.script"} {
		if !exists(filepath.Join(g.Root, f)) {
			t.Errorf("%s is missing after the install", f)
		}
	}
	if b, _ := os.ReadFile(missionPath(g, "BFX")); string(b) != bfxPatched {
		t.Errorf("BFX's mission.lvl is not patched")
	}
	if b, _ := os.ReadFile(filepath.Join(g.Root, "data/_lvl_pc/custom_gc_11.lvl")); string(b) != dtLoader {
		t.Errorf("Dark Times II's loader is not in slot 11")
	}
	run_(t, g, p, ModeUninstall)
	same(t, before, snapshot(t, g), "after the uninstall")
}

// BFX and Dark Times II came from their own installers, and are the pack's all the same: an uninstall takes them out, and what stands on them.
func TestUninstallTakesBFXAndDarkTimesOutToo(t *testing.T) {
	bareSnap := snapshot(t, bare(t))
	g, p := fixture(t)
	run_(t, g, p, ModeUninstall)
	same(t, bareSnap, snapshot(t, g), "after an uninstall of a game with BFX and Dark Times II")

	// only BFX out: BFX CIS Plus and BFX for Dark Times stand on it and go; Conversion Lite and Dark Times II stay
	g, p = fixture(t)
	run_(t, g, p, ModeInstall, "cisplus", "cvl", "bdx")
	plan := run_(t, g, p, ModeUninstall, "bfx")
	for _, f := range []string{"addon/BFX", "data/_lvl_pc/side/BFX", "data/_lvl_pc/fpm/rep/repgree.lvl", "data/_lvl_pc/bfx_cis_plus.lvl", "data/_lvl_pc/user_script_11.lvl", "addon/BDX", "mod_backups"} {
		if exists(filepath.Join(g.Root, f)) {
			t.Errorf("%s should be gone after BFX is taken out", f)
		}
	}
	for _, f := range []string{"addon/CVL/addme.script", "addon/BDT/addme.script", "data/_lvl_pc/custom_gc_11.lvl"} {
		if !exists(filepath.Join(g.Root, f)) {
			t.Errorf("%s should stay", f)
		}
	}
	if len(plan.Summary) == 0 || !strings.Contains(plan.Summary[0], "BFX CIS Plus") || !strings.Contains(plan.Summary[0], "BFX for Dark Times") {
		t.Errorf("the summary should name what goes with BFX: %v", plan.Summary)
	}
	// only Dark Times II out: BFX for Dark Times goes with it, and its menu slot file stays while another loader sits after it
	g, p = fixture(t)
	run_(t, g, p, ModeInstall, "vpm", "bdx")
	run_(t, g, p, ModeUninstall, "dt2")
	if exists(filepath.Join(g.Root, "addon/BDT")) || exists(filepath.Join(g.Root, "addon/BDX")) {
		t.Errorf("Dark Times II and BFX for Dark Times should be gone")
	}
	if !exists(filepath.Join(g.Root, "data/_lvl_pc/custom_gc_11.lvl")) || !exists(filepath.Join(g.Root, "data/_lvl_pc/custom_gc_12.lvl")) {
		t.Errorf("slot 11 must stay while Vanilla Plus Menus is in slot 12")
	}
}

// BFX put in again takes what changes its files with it (the patch), and puts it back.
func TestPuttingBFXInAgainKeepsTheCISPatch(t *testing.T) {
	g, p := fixture(t)
	run_(t, g, p, ModeInstall, "cisplus")
	plan := run_(t, g, p, ModeInstall, "bfx")
	if b, _ := os.ReadFile(missionPath(g, "BFX")); string(b) != bfxPatched {
		t.Errorf("BFX CIS Plus should be in again after BFX: %q (%v)", b, plan.Summary)
	}
	if b, _ := os.ReadFile(filepath.Join(g.Root, "mod_backups/BFX_mission.lvl")); string(b) != bfxOriginal {
		t.Errorf("the original should be kept again")
	}
}

func TestNeedsMetByTheSameRun(t *testing.T) {
	g := bare(t)
	p := payload(t)
	t.Setenv("BFPLUS_IGNORE_RUNNING", "1")
	if _, err := Apply(g, p, Options{Mode: ModeInstall, Components: []string{"cisplus"}}); err == nil {
		t.Fatalf("BFX CIS Plus without BFX anywhere should be refused")
	}
	run_(t, g, p, ModeInstall, "cisplus", "bfx")
	if b, _ := os.ReadFile(missionPath(g, "BFX")); string(b) != bfxPatched {
		t.Errorf("the patch should be on the BFX of the same run")
	}
	// a clean start does not count what is there: BFX is out first
	g, p = fixture(t)
	if _, err := Apply(g, p, Options{Mode: ModeReset, Components: []string{"cisplus"}, DryRun: true}); err == nil {
		t.Errorf("a clean start with BFX CIS Plus and no BFX would leave it without BFX")
	}
}

// Dark Times II must be in custom_gc_11: an install over another loader that holds it is refused, a clean start puts it right.
func TestDarkTimesSlot(t *testing.T) {
	g, p := bare(t), payload(t)
	run_(t, g, p, ModeInstall, "vpm") // takes 11
	t.Setenv("BFPLUS_IGNORE_RUNNING", "1")
	if _, err := Apply(g, p, Options{Mode: ModeInstall, Components: []string{"dt2"}}); err == nil || !strings.Contains(err.Error(), "Start clean") {
		t.Fatalf("expected a refusal that points to a clean start: %v", err)
	}
	run_(t, g, p, ModeReset, "dt2", "vpm")
	if b, _ := os.ReadFile(filepath.Join(g.Root, "data/_lvl_pc/custom_gc_11.lvl")); string(b) != dtLoader {
		t.Errorf("Dark Times II's loader should hold slot 11")
	}
	if b, _ := os.ReadFile(filepath.Join(g.Root, "data/_lvl_pc/custom_gc_12.lvl")); !strings.Contains(string(b), "vpm_LoaderSlot") {
		t.Errorf("Vanilla Plus Menus should be in slot 12")
	}
}

func TestResetOfAMessyFolder(t *testing.T) {
	g, p := fixture(t)
	root := g.Root
	// old installs: Modern Shell UI, an old Vanilla Plus Menus in slot 13, an old BFX CIS Plus and its patched BFX, an old Conversion Lite
	put(t, filepath.Join(root, "data/_lvl_pc/modern_shell_ui.lvl"), "old menus")
	put(t, filepath.Join(root, "data/_lvl_pc/custom_gc_12.lvl"), "loader bfm_LoaderSlot")
	put(t, filepath.Join(root, "Modern_Shell_UI.cfg"), "setup1=Hoth\nsetup1_name=My setup\nother=1\n")
	put(t, filepath.Join(root, "data/_lvl_pc/vanilla_plus_menus.lvl"), "OLD VPM")
	put(t, filepath.Join(root, "data/_lvl_pc/custom_gc_13.lvl"), "loader vpm_LoaderSlot")
	put(t, filepath.Join(root, "dinput8.dll"), "MZ old vpm_SaveSettings")
	put(t, filepath.Join(root, "data/_lvl_pc/bfx_cis_plus.lvl"), "OLD CIS PLUS")
	put(t, filepath.Join(root, "data/_lvl_pc/bfx_cis_plus_e5.lvl"), "OLD E5")
	put(t, filepath.Join(root, "data/_lvl_pc/user_script_11.lvl"), "loader bfx_cis_plus_LoaderSlot")
	put(t, filepath.Join(root, "mod_backups/BFX_mission.lvl"), bfxOriginal)
	put(t, filepath.Join(root, "addon/BFX/data/_LVL_PC/mission.lvl"), bfxPatched)
	put(t, filepath.Join(root, "addon/CVL/addme.script"), "CVL: addon old")
	put(t, filepath.Join(root, "addon/CVL/data/_LVL_PC/stale.lvl"), "stale")
	put(t, filepath.Join(root, "dsound.dll"), "MZ somebody else's dsound")
	rep, _ := Scan(g, p)
	if rep.BFX != BFXOurs || !rep.BFXBackup {
		t.Fatalf("BFX should be ours with a backup, it is %s backup=%v", rep.BFX, rep.BFXBackup)
	}
	run_(t, g, p, ModeReset, "bfx", "dt2", "vpm", "cisplus", "cvl")
	for _, gone := range []string{"data/_lvl_pc/modern_shell_ui.lvl", "data/_lvl_pc/bfx_cis_plus_e5.lvl", "addon/CVL/data/_LVL_PC/stale.lvl", "data/_lvl_pc/custom_gc_13.lvl"} {
		if exists(filepath.Join(root, gone)) {
			t.Errorf("%s should be gone", gone)
		}
	}
	if b, _ := os.ReadFile(filepath.Join(root, "dsound.dll")); !strings.Contains(string(b), "somebody else's") {
		t.Errorf("another mod's dsound.dll was touched")
	}
	if b, _ := os.ReadFile(filepath.Join(root, "data/_lvl_pc/custom_gc_11.lvl")); string(b) != dtLoader {
		t.Errorf("Dark Times II's loader should be in slot 11 again")
	}
	if exists(filepath.Join(root, "addon/BFX/unins000.dat")) {
		t.Errorf("BFX should have been put in fresh")
	}
	if b, _ := os.ReadFile(filepath.Join(root, "Vanilla_Plus_Menus.cfg")); !strings.Contains(string(b), "setup1_name=My setup") || strings.Contains(string(b), "other=1") {
		t.Errorf("the old setups were not taken over: %q", b)
	}
	if b, _ := os.ReadFile(missionPath(g, "BFX")); string(b) != bfxPatched {
		t.Errorf("BFX's mission.lvl should be the pack's")
	}
	rep, _ = Scan(g, p)
	if len(rep.Installed["msui"]) != 0 {
		t.Errorf("the old menu mod is still there: %v", rep.Installed["msui"])
	}
	// and a reset that chooses BFX but not BFX CIS Plus gives the original mission.lvl
	run_(t, g, p, ModeReset, "bfx", "vpm")
	if b, _ := os.ReadFile(missionPath(g, "BFX")); string(b) != bfxOriginal {
		t.Errorf("BFX's own mission.lvl was not put back: %q", b)
	}
	if exists(filepath.Join(root, "mod_backups")) {
		t.Errorf("mod_backups should be gone with nothing in it")
	}
}

func TestLoaderOfAnotherModAfterOursKeepsTheNumbering(t *testing.T) {
	g, p := fixture(t)
	run_(t, g, p, ModeInstall, "vpm")
	put(t, filepath.Join(g.Root, "data/_lvl_pc/custom_gc_13.lvl"), "somebody else's loader")
	run_(t, g, p, ModeUninstall, "vpm")
	if !exists(filepath.Join(g.Root, "data/_lvl_pc/custom_gc_12.lvl")) {
		t.Errorf("our loader was removed, which hides custom_gc_13 from the 1.3 patch")
	}
	if exists(filepath.Join(g.Root, "data/_lvl_pc/vanilla_plus_menus.lvl")) {
		t.Errorf("its data file should be gone")
	}
	run_(t, g, p, ModeInstall, "vpm") // takes the number it has
	if b, _ := os.ReadFile(filepath.Join(g.Root, "data/_lvl_pc/custom_gc_13.lvl")); string(b) != "somebody else's loader" {
		t.Errorf("another mod's loader was overwritten")
	}
}

func TestBFXThatIsNotTheOneWeKnow(t *testing.T) {
	g, p := fixture(t)
	put(t, filepath.Join(g.Root, "addon/BFX/data/_LVL_PC/mission.lvl"), "SOME OTHER BFX")
	t.Setenv("BFPLUS_IGNORE_RUNNING", "1")
	if _, err := Apply(g, p, Options{Mode: ModeInstall, Components: []string{"cisplus"}}); err == nil || !strings.Contains(err.Error(), "Battlefront Extreme") {
		t.Fatalf("should refuse, got %v", err)
	}
	// the rest does not need it
	run_(t, g, p, ModeInstall, "netfix", "cvl")
	if b, _ := os.ReadFile(missionPath(g, "BFX")); string(b) != "SOME OTHER BFX" {
		t.Errorf("BFX was touched")
	}
	// with the pack's own BFX it is put right
	run_(t, g, p, ModeInstall, "bfx", "cisplus")
	if b, _ := os.ReadFile(missionPath(g, "BFX")); string(b) != bfxPatched {
		t.Errorf("BFX should be the pack's, patched")
	}
}

func TestOursWithoutACopyOfTheOriginal(t *testing.T) {
	g, p := fixture(t)
	put(t, filepath.Join(g.Root, "addon/BFX/data/_LVL_PC/mission.lvl"), bfxPatched)
	plan := run_(t, g, p, ModeUninstall, "cisplus")
	if b, _ := os.ReadFile(missionPath(g, "BFX")); string(b) != bfxPatched {
		t.Errorf("a patched file with no original was changed")
	}
	if len(plan.Warnings) == 0 {
		t.Errorf("there should be a warning that the original cannot be put back")
	}
}

func TestRepair(t *testing.T) {
	g, p := fixture(t)
	run_(t, g, p, ModeInstall, all...)
	good := snapshot(t, g)
	os.WriteFile(filepath.Join(g.Root, "data/_lvl_pc/bfx_cis_plus_bx.lvl"), []byte("damaged"), 0o644)
	os.Remove(filepath.Join(g.Root, "addon/CVL/data/_LVL_PC/core.lvl"))
	run_(t, g, p, ModeRepair)
	same(t, good, snapshot(t, g), "after the repair")
	plan := run_(t, g, p, ModeRepair)
	if len(plan.Steps) != 0 {
		t.Errorf("nothing is wrong, but the repair has steps: %v", plan.Steps)
	}
}

func TestDryRunChangesNothing(t *testing.T) {
	g, p := fixture(t)
	before := snapshot(t, g)
	t.Setenv("BFPLUS_IGNORE_RUNNING", "1")
	plan, err := Apply(g, p, Options{Mode: ModeReset, Components: all, DryRun: true})
	if err != nil || len(plan.Steps) == 0 {
		t.Fatalf("dry run: %v, %d steps", err, len(plan.Steps))
	}
	same(t, before, snapshot(t, g), "after a dry run")
}

func TestNeedsAreChecked(t *testing.T) {
	g, p := fixture(t)
	os.RemoveAll(filepath.Join(g.Root, "addon", "BDT"))
	t.Setenv("BFPLUS_IGNORE_RUNNING", "1")
	if _, err := Apply(g, p, Options{Mode: ModeInstall, Components: []string{"bdx"}}); err == nil || !strings.Contains(err.Error(), "Dark Times II") {
		t.Fatalf("BFX for Dark Times should need Dark Times II: %v", err)
	}
	run_(t, g, p, ModeInstall, "bdx", "dt2") // the pack brings it
}

func TestOurDLLIsNotCalledForeign(t *testing.T) {
	g, p := fixture(t)
	run_(t, g, p, ModeInstall, "vpm", "netfix")
	r, _ := Scan(g, p)
	if len(r.Warnings) != 0 {
		t.Errorf("our own DLLs gave warnings: %v", r.Warnings)
	}
	put(t, filepath.Join(g.Root, "dsound.dll"), "MZ somebody else's")
	r, _ = Scan(g, p)
	if len(r.Warnings) != 1 || !strings.Contains(r.Warnings[0], "dsound.dll") {
		t.Errorf("another mod's dsound.dll should give one warning: %v", r.Warnings)
	}
}

// A PC where the game is in no usual place: the answer is an empty list, not nil. It is sent to the page as JSON, and a null there
// broke the page (it read the list's length and stopped at "Starting...": seen under Wine, and a Windows PC would do the same).
func TestFindGamesNoneIsEmptyList(t *testing.T) {
	t.Setenv("HOME", t.TempDir())
	if got := FindGames(); got == nil {
		t.Fatal("FindGames gave nil when it found nothing; the page needs an empty list")
	}
}

// What a player types for the game's folder, under Wine (a Windows program on a Linux disk) and anywhere else.
func TestNormalizePath(t *testing.T) {
	for _, c := range []struct{ in, goos, want string }{
		{`/run/media/me/SteamLibrary/steamapps/common/Star Wars Battlefront II Classic/GameData`, "windows", `Z:\run\media\me\SteamLibrary\steamapps\common\Star Wars Battlefront II Classic\GameData`},
		{`"/home/me/game/"`, "windows", `Z:\home\me\game`},
		{`file:///home/me/Star%20Wars/GameData`, "windows", `Z:\home\me\Star Wars\GameData`},
		{`file:///C:/Games/GameData`, "windows", `C:\Games\GameData`},
		{`D:\Games\GameData\`, "windows", `D:\Games\GameData`},
		{`C:/Games/GameData`, "windows", `C:\Games\GameData`},
		{`\\server\share\game`, "windows", `\\server\share\game`},
		{`/home/me/game/`, "linux", `/home/me/game`},
		{`file:///home/me/a%20b`, "linux", `/home/me/a b`},
		{`/`, "linux", `/`},
		{``, "windows", ``},
	} {
		if got := NormalizePath(c.in, c.goos); got != c.want {
			t.Errorf("NormalizePath(%q, %s) = %q, want %q", c.in, c.goos, got, c.want)
		}
	}
}

// An install that was stopped while it unpacked can leave half a file in the unpacked folder: it must not end up in the game.
func TestStrayFileStaysOut(t *testing.T) {
	g, p := bare(t), payload(t)
	put(t, filepath.Join(p.Dir, "cvl", "CVL", "data", "_LVL_PC", "is-ABCDEFGH.tmp"), "half a file")
	if _, err := Apply(g, p, Options{Mode: ModeInstall, Components: []string{"cvl"}, Move: true}); err != nil {
		t.Fatal(err)
	}
	for path := range snapshot(t, g) {
		if strings.Contains(path, "is-ABCDEFGH") {
			t.Errorf("%s was installed", path)
		}
	}
}

// A mod outside of the pack, by its own installer: the uninstall takes its addon out, and leaves a folder of the same name that is another mod's.
func TestAddonThatOnlyItsInstallerKnows(t *testing.T) {
	dir := t.TempDir()
	put(t, filepath.Join(dir, "deathwatch", "DWM", "addme.script"), "DWM: addon x is not installed")
	put(t, filepath.Join(dir, "deathwatch", "DWM", "data", "_LVL_PC", "core.lvl"), "core")
	p := listed(t, &Payload{Name: "Death Watch", Version: "0.1", Kind: KindSingle, Dir: dir, Components: []Component{
		{ID: "deathwatch", Title: "Death Watch", Version: "0.1", Needs: []string{NeedPatch13}, Items: []Item{{Kind: "tree", Src: "deathwatch/DWM", Dest: "addon/DWM"}}},
	}}, "", "0.1")
	g := bare(t)
	before := snapshot(t, g)
	run_(t, g, p, ModeInstall, "deathwatch")
	run_(t, g, p, ModeUninstall, "deathwatch")
	same(t, before, snapshot(t, g), "after the uninstall")

	put(t, filepath.Join(g.Root, "addon", "DWM", "addme.script"), "another mod")
	before = snapshot(t, g)
	run_(t, g, p, ModeUninstall, "deathwatch")
	same(t, before, snapshot(t, g), "another mod's folder")
}
