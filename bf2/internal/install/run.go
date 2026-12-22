package install

import (
	"bufio"
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strings"
	"time"
)

type Mode string

const (
	ModeInstall   Mode = "install"   // the chosen components, over what is there
	ModeReset     Mode = "reset"     // everything of ours out, then the chosen components
	ModeRepair    Mode = "repair"    // what the manifest says is wrong, put right
	ModeUninstall Mode = "uninstall" // the chosen components out (all of ours when none is chosen)
	ModePatch     Mode = "patch"     // what is installed, brought to the payload's version (patch.go)
)

type Options struct {
	Mode           Mode
	Components     []string
	DeleteSettings bool // the menus' settings file goes too
	DryRun         bool
	Move           bool // the payload is a temporary copy on the game's drive: move its files, do not copy them
	Log            func(string)
	Progress       func(done, total int64) // bytes of work done, and in all (copying is nearly all of it)
}

type step struct {
	text   string
	weight int64
	do     func() error
}

// Plan is what a run does, in order, as sentences. Run does the same steps.
type Plan struct {
	Summary  []string `json:"summary"` // what it comes to, in plain words (Steps are the details)
	Steps    []string `json:"steps"`
	Details  []string `json:"details,omitempty"` // the files of a step that changes many at once
	Warnings []string `json:"warnings,omitempty"`
	steps    []step
	run      *run
}

type run struct {
	g    Game
	p    *Payload
	o    Options
	r    *Report
	m    *Manifest
	plan *Plan

	brought map[string]bool // needs that components of this run provide
	done    int64
	total   int64
}

// advance counts n bytes of work as done.
func (x *run) advance(n int64) {
	x.done += n
	if x.o.Progress != nil {
		x.o.Progress(x.done, x.total)
	}
}

// MakePlan works out what a run would do and changes nothing.
func MakePlan(g Game, p *Payload, o Options) (*Plan, *Report, error) {
	r, err := Scan(g, p)
	if err != nil {
		return nil, nil, err
	}
	x := &run{g: g, p: p, o: o, r: r, plan: &Plan{}}
	x.m = r.Manifest
	if x.m == nil {
		x.m = &Manifest{Components: map[string]ManifestComponent{}}
	}
	if p.Kind != KindSingle {
		x.m.Pack, x.m.Version = p.Name, p.Version
	}
	if x.m.Components == nil {
		x.m.Components = map[string]ManifestComponent{}
	}
	if err := x.build(); err != nil {
		return nil, r, err
	}
	for _, s := range x.plan.steps {
		x.plan.Steps = append(x.plan.Steps, s.text)
		x.total += s.weight
	}
	x.plan.Warnings = append(x.plan.Warnings, r.Warnings...)
	x.plan.run = x
	return x.plan, r, nil
}

// Apply does the plan. The game must be closed.
func Apply(g Game, p *Payload, o Options) (*Plan, error) {
	if !o.DryRun {
		if err := Recover(g); err != nil {
			return nil, err
		}
	}
	plan, r, err := MakePlan(g, p, o)
	if err != nil {
		return nil, err
	}
	if o.DryRun {
		return plan, nil
	}
	if r.Running {
		return plan, fmt.Errorf("the game is running: close it first")
	}
	logf := func(s string) {
		if o.Log != nil {
			o.Log(s)
		}
		if f, err := os.OpenFile(filepath.Join(g.Root, "modpack_install.log"), os.O_APPEND|os.O_CREATE|os.O_WRONLY, 0o644); err == nil {
			fmt.Fprintf(f, "%s %s\n", time.Now().Format("2006-01-02 15:04:05"), s)
			f.Close()
		}
	}
	logf(fmt.Sprintf("--- %s, %s %s", o.Mode, p.Name, p.Version))
	x := plan.run
	for _, s := range plan.steps {
		logf(s.text)
		start := x.done
		if err := s.do(); err != nil {
			logf("!! " + err.Error())
			return plan, fmt.Errorf("%s: %w", s.text, err)
		}
		x.done = start
		x.advance(s.weight)
	}
	logf("done")
	return plan, nil
}

func (x *run) add(text string, do func() error) { x.addW(text, 1<<20, do) }

// addW is add for a step that moves `weight` bytes.
func (x *run) addW(text string, weight int64, do func() error) {
	x.plan.steps = append(x.plan.steps, step{text, weight, do})
}

func (x *run) warn(s string) { x.plan.Warnings = append(x.plan.Warnings, s) }

func (x *run) say(s string) { x.plan.Summary = append(x.plan.Summary, s) }

func (x *run) rel(path string) string {
	rel, err := filepath.Rel(x.g.Root, path)
	if err != nil {
		return path
	}
	return filepath.ToSlash(rel)
}

func (x *run) title(id string) string {
	if c := x.p.Component(id); c != nil {
		return c.Title
	}
	if t, ok := legacyTitles[id]; ok {
		return t
	}
	return id
}

func (x *run) build() error {
	chosen := map[string]bool{}
	for _, id := range x.o.Components {
		if x.p.Component(id) == nil {
			return fmt.Errorf("the pack has no component %q", id)
		}
		chosen[id] = true
	}
	switch x.o.Mode {
	case ModeInstall, ModeReset:
		if len(chosen) == 0 {
			return fmt.Errorf("nothing is chosen to install")
		}
		clean := x.o.Mode == ModeReset
		if !clean {
			x.addDependents(chosen)
		}
		x.brought = map[string]bool{}
		for id := range chosen {
			if pr := x.p.Component(id).Provides; pr != "" {
				x.brought[pr] = true
			}
		}
		for _, c := range x.p.Components {
			if !chosen[c.ID] {
				continue
			}
			if miss := x.r.Missing(&c, x.brought, clean); len(miss) > 0 {
				return fmt.Errorf("%s needs %s, which is not in the game%s", c.Title, strings.Join(miss, ", "), map[bool]string{true: ": install that first", false: ": tick it too, or install it first"}[x.p.Kind == KindSingle])
			}
			if !clean { // a clean start takes the other loaders out first
				if err := x.slotConflict(&c); err != nil {
					return err
				}
			}
		}
		out := map[string]bool{}
		if x.o.Mode == ModeReset {
			for _, f := range x.r.Found {
				out[f.Component] = true
			}
			if x.r.BFX == BFXOurs {
				out["cisplus"] = true
			}
		} else {
			for id := range chosen {
				out[id] = true
			}
			if chosen["vpm"] {
				out["msui"] = true // the old menu mod changes the same menus
			}
		}
		if x.o.Mode == ModeReset && exists(x.g.noColorsBackup()) {
			out[coloredMaps] = true // (even when somebody deleted its folder)
		}
		x.removals(out, x.o.DeleteSettings && x.o.Mode == ModeReset, chosen)
		x.installs(chosen)
	case ModeUninstall:
		out := map[string]bool{}
		if len(chosen) == 0 {
			for _, f := range x.r.Found {
				out[f.Component] = true
			}
			if x.r.BFX == BFXOurs {
				out["cisplus"] = true
			}
			if exists(x.g.noColorsBackup()) {
				out[coloredMaps] = true // (even when somebody deleted its folder)
			}
		}
		for id := range chosen {
			out[id] = true
		}
		x.closeOver(out)
		x.removals(out, x.o.DeleteSettings, nil)
	case ModeRepair:
		return x.repair(chosen)
	case ModePatch:
		return x.patch()
	default:
		return fmt.Errorf("unknown mode %q", x.o.Mode)
	}
	x.add("write "+manifestName, func() error {
		if len(x.m.Components) == 0 {
			os.Remove(filepath.Join(x.g.Root, manifestName))
			return nil
		}
		return x.m.write(x.g)
	})
	return nil
}

// removals takes out what is ours of these components. `keepForInstall`: components about to be put in again (their BFX patch is
// replaced in place, so the original is not put back first).
func (x *run) removals(out map[string]bool, settings bool, keepForInstall map[string]bool) {
	byLoader := map[string][]Found{}
	var ids []string
	for id := range out {
		ids = append(ids, id)
	}
	sort.Strings(ids)
	var titles []string
	for _, id := range ids {
		for _, f := range x.r.Found {
			if f.Component == id && (f.Kind != "settings" || settings) {
				titles = append(titles, x.title(id))
				break
			}
		}
	}
	if len(titles) > 0 {
		if x.o.Mode == ModeUninstall {
			x.say("Remove: " + strings.Join(titles, ", "))
		} else {
			x.say("Take out the copies that are already there: " + strings.Join(titles, ", "))
		}
	}
	for _, f := range x.r.Found {
		if !out[f.Component] {
			continue
		}
		switch f.Kind {
		case "file":
			f := f
			x.add("remove "+x.rel(f.Path), func() error { return os.Remove(f.Path) })
		case "tree":
			f := f
			x.add("remove the folder "+x.rel(f.Path), func() error { return os.RemoveAll(f.Path) })
		case "loader":
			byLoader[f.LoaderOf] = append(byLoader[f.LoaderOf], f)
		case "settings":
			if settings {
				f := f
				x.add("remove "+x.rel(f.Path)+" (settings)", func() error { return os.Remove(f.Path) })
			}
		}
	}
	for kind, list := range byLoader {
		sort.Slice(list, func(i, j int) bool { return list[i].Slot > list[j].Slot }) // from the top: the 1.3 patch stops at the first number that is missing
		for _, f := range list {
			f := f
			next := ci(x.g.lvl(), fmt.Sprintf("%s_%d.lvl", kind, f.Slot+1))
			x.add(fmt.Sprintf("remove %s_%d.lvl (or keep it, when another mod uses the next number)", kind, f.Slot), func() error {
				if exists(next) {
					return nil // removing it would hide the mods after it from the 1.3 patch; without our files it does nothing
				}
				return os.Remove(f.Path)
			})
		}
	}
	switch {
	case out["bfx"]:
		x.dropBFXBackup() // the folder it patched is going: no original to put back, and no spare copy to keep
	case out["cisplus"] && !(keepForInstall != nil && keepForInstall["cisplus"]):
		x.restoreBFX()
	}
	if out[coloredMaps] && !keepForInstall[coloredMaps] {
		x.restoreNoColors()
	}
	for id := range out {
		id := id
		x.add("forget "+id, func() error { delete(x.m.Components, id); return nil })
	}
}

// dropBFXBackup removes the spare copy of BFX's mission.lvl (BFX itself is being removed).
func (x *run) dropBFXBackup() {
	backup := filepath.Join(x.g.backups(), "BFX_mission.lvl")
	if exists(backup) {
		x.add("remove the spare copy of BFX's mission.lvl in mod_backups", func() error { return os.Remove(backup) })
	}
	x.add("remove mod_backups if it is empty", func() error { os.Remove(x.g.backups()); return nil })
}

func hasNeed(c *Component, n string) bool {
	for _, x := range c.Needs {
		if x == n {
			return true
		}
	}
	return false
}

func hasPatch(c *Component) bool {
	for _, it := range c.Items {
		if it.Kind == "patch" {
			return true
		}
	}
	return false
}

// addDependents: what sits on top of a component that is put in again, by changing its files (BFX CIS Plus replaces a file of BFX),
// has to go in again with it.
func (x *run) addDependents(chosen map[string]bool) {
	for _, c := range x.p.Components {
		if !chosen[c.ID] || c.Provides == "" {
			continue
		}
		for _, d := range x.p.Components {
			if !chosen[d.ID] && hasNeed(&d, c.Provides) && hasPatch(&d) && len(x.r.Installed[d.ID]) > 0 {
				chosen[d.ID] = true
				x.say(fmt.Sprintf("%s goes in again too: it changes a file of %s", d.Title, c.Title))
			}
		}
	}
}

// closeOver: what is taken out takes out what stands on it (BFX out: BFX CIS Plus and BFX for Dark Times have nothing to stand on).
func (x *run) closeOver(out map[string]bool) {
	for changed := true; changed; {
		changed = false
		for _, c := range x.p.Components {
			if !out[c.ID] || c.Provides == "" {
				continue
			}
			for _, d := range x.p.Components {
				if !out[d.ID] && hasNeed(&d, c.Provides) && len(x.r.Installed[d.ID]) > 0 {
					out[d.ID], changed = true, true
				}
			}
		}
	}
}

var slotFile = regexp.MustCompile(`(?i)^data/_lvl_pc/(custom_gc|user_script)_(\d+)\.lvl$`)

// slotConflict: a component that has to sit in one numbered menu slot (Dark Times II is custom_gc_11) cannot take one that another
// mod's loader holds. A clean start sorts it out: the components are put in the order of the pack, and the loaders take what is free.
func (x *run) slotConflict(c *Component) error {
	for _, it := range c.Items {
		if it.Kind != "file" || !slotFile.MatchString(it.Dest) {
			continue
		}
		dest := ci(x.g.Root, strings.Split(it.Dest, "/")...)
		for _, f := range x.r.Found {
			if f.Kind == "loader" && f.Component != c.ID && strings.EqualFold(f.Path, dest) {
				return fmt.Errorf("%s needs the menu slot that %s uses: choose \"Start clean, then install\"", c.Title, x.title(f.Component))
			}
		}
	}
	return nil
}

// restoreBFX puts BFX's own mission.lvl back.
func (x *run) restoreBFX() {
	path := missionPath(x.g, "BFX")
	it := patchItem(x.p, "BFX")
	backup := filepath.Join(x.g.backups(), "BFX_mission.lvl")
	switch x.r.BFX {
	case BFXOurs:
		if !x.r.BFXBackup {
			x.warn("BFX's mission.lvl is ours and there is no copy of the original (mod_backups/BFX_mission.lvl): it stays as it is. Reinstall BFX (or verify its files in Steam) to get the original back.")
			return
		}
		x.say("Put back Battlefront Extreme's own mission file (the original is kept safe in mod_backups)")
		x.add("put back BFX's own mission.lvl from mod_backups", func() error {
			if err := copyFile(backup, path); err != nil {
				return err
			}
			return os.Remove(backup)
		})
	case BFXOriginal:
		if x.r.BFXBackup && it != nil {
			x.add("remove the spare copy of BFX's mission.lvl in mod_backups", func() error { return os.Remove(backup) })
		}
	}
	x.add("remove mod_backups if it is empty", func() error { os.Remove(x.g.backups()); return nil })
}

// installs puts the chosen components in.
func (x *run) installs(chosen map[string]bool) {
	var ids []string
	for _, c := range x.p.Components {
		if chosen[c.ID] {
			ids = append(ids, c.ID)
		}
	}
	for _, id := range ids {
		c := x.p.Component(id)
		for _, w := range c.Wants {
			if !x.brought[w] && !(x.o.Mode != ModeReset && x.r.Has(w)) {
				x.warn(c.Title + " works without " + map[string]string{NeedBFX: "Battlefront Extreme 2.2", NeedDT2: "Dark Times II"}[w] + ", with less: some of its eras need it")
			}
		}
		x.say(fmt.Sprintf("Install %s %s", c.Title, c.Version))
		for _, it := range c.Items {
			if it.Kind == "patch" {
				x.say(fmt.Sprintf("   (%s replaces one of %s's files; the original is kept and put back if you uninstall)", c.Title, it.Addon))
			}
		}
		mc := ManifestComponent{Version: c.Version, Files: map[string]string{}}
		// loaders last: nothing of the component is loaded until all of it is there
		items := append([]Item{}, c.Items...)
		sort.SliceStable(items, func(i, j int) bool { return items[i].Kind != "loader" && items[j].Kind == "loader" })
		for _, it := range items {
			x.install(c, it, &mc)
		}
		if c.ID == coloredMaps {
			x.colorsOn()
		}
		id := id
		x.add("record "+c.Title+" "+c.Version, func() error { x.m.Components[id] = mc; return nil })
	}
}

func (x *run) install(c *Component, it Item, mc *ManifestComponent) {
	g := x.g
	switch it.Kind {
	case "file":
		src, dest := x.p.src(it.Src), ci(g.Root, it.Dest)
		x.addW("install "+filepath.ToSlash(it.Dest), fileSize(src), func() error {
			if len(it.Marker) > 0 && exists(dest) && !fileHas(dest, 8<<20, it.Marker...) {
				x.warn(it.Dest + " is another mod's: left alone, " + c.Title + " is not complete")
				return nil
			}
			sha, err := x.put(it.Src, dest)
			if err != nil {
				return err
			}
			mc.Files[filepath.ToSlash(it.Dest)] = sha
			if c.ID == "vpm" {
				carrySettings(g)
			}
			return nil
		})
	case "tree":
		files, dest := c.under(it.Src), ci(g.Root, it.Dest)
		var size int64
		for _, f := range files {
			size += f.Size
		}
		x.addW("install the folder "+filepath.ToSlash(it.Dest), size, func() error {
			if len(files) == 0 {
				return fmt.Errorf("the release lists no files in %s", it.Src)
			}
			if err := os.RemoveAll(dest); err != nil {
				return err
			}
			// (by the list, not what is in the folder: an install that was stopped can leave half a file there)
			for _, f := range files {
				to := filepath.Join(dest, filepath.FromSlash(strings.TrimPrefix(f.Path, it.Src+"/")))
				sha, err := x.put(f.Path, to)
				if err != nil {
					return err
				}
				mc.Files[x.rel(to)] = sha
			}
			return nil
		})
	case "loader":
		x.add("install the loader of "+c.Title+" ("+it.LoaderKind+"_N.lvl, the first free number from 11)", func() error {
			name, err := freeSlot(g, it, nil)
			if err != nil {
				return err
			}
			dest := ci(g.lvl(), name)
			if err := copyFile(filepath.Join(x.p.src(it.SrcDir), name), dest); err != nil {
				return err
			}
			sha, _ := sha256File(dest)
			rel, _ := filepath.Rel(g.Root, dest)
			mc.Files[filepath.ToSlash(rel)] = sha
			mc.Loaders = append(mc.Loaders, name)
			return nil
		})
	case "patch":
		x.add("replace the mission.lvl of "+it.Addon+" (the original is kept in mod_backups)", func() error {
			path := missionPath(g, it.Addon)
			if path == "" {
				return fmt.Errorf("addon/%s is not installed", it.Addon)
			}
			sha, err := sha256File(path)
			if err != nil {
				return err
			}
			backup := filepath.Join(g.backups(), it.Addon+"_mission.lvl")
			switch {
			case sha == it.OriginalSha:
				if err := copyFile(path, backup); err != nil {
					return err
				}
			case it.isOurs(sha), recordedPatch(g, it.Addon) == sha:
				if bs, err := sha256File(backup); err != nil || bs != it.OriginalSha {
					return fmt.Errorf("addon/%s/mission.lvl is ours, but there is no copy of the original to patch: reinstall %s first", it.Addon, it.Addon)
				}
			default:
				return fmt.Errorf("addon/%s/mission.lvl is not the one this pack was made for (hash %s): it is not touched", it.Addon, sha[:12])
			}
			if err := copyFile(x.p.src(it.Src), path); err != nil {
				return err
			}
			mc.Patch = it.Addon
			rel, _ := filepath.Rel(g.Root, path)
			mc.Files[filepath.ToSlash(rel)] = it.PatchedSha
			return nil
		})
	}
}

// freeSlot is the loader file an item takes: the one that is ours already, or the first free number. Not one in `taken` (lower case).
func freeSlot(g Game, it Item, taken map[string]bool) (string, error) {
	for n := loaderMin; n <= loaderMax; n++ {
		name := fmt.Sprintf("%s_%d.lvl", it.LoaderKind, n)
		if taken[strings.ToLower(name)] {
			continue
		}
		f := ci(g.lvl(), name)
		if !exists(f) || (fileHas(f, loaderMaxSize, it.Marker...) && fileSize(f) <= loaderMaxSize) {
			return name, nil
		}
	}
	return "", fmt.Errorf("%s_%d to %s_%d are all taken by other mods", it.LoaderKind, loaderMin, it.LoaderKind, loaderMax)
}

// put places one file of the payload and says its hash.
func (x *run) put(src, dest string) (string, error) {
	from := x.p.src(src)
	if x.o.Move {
		if f, ok := x.p.files[src]; ok && f.Size == fileSize(from) { // (what unpacked it has checked it)
			if err := os.MkdirAll(filepath.Dir(dest), 0o755); err != nil {
				return "", err
			}
			if os.Rename(from, dest) == nil {
				x.advance(f.Size)
				return f.Sha, nil
			}
		}
	}
	return copyFileSum(from, dest, x.advance)
}

func fileSize(p string) int64 {
	st, err := os.Stat(p)
	if err != nil {
		return 0
	}
	return st.Size()
}

var setupLine = regexp.MustCompile(`^setup([1-3]|[1-3]_name|_slot)=`)

// carrySettings takes over the named map setups of the old menu mod, the first time.
func carrySettings(g Game) {
	dst, src := filepath.Join(g.Root, "Vanilla_Plus_Menus.cfg"), ci(g.Root, "Modern_Shell_UI.cfg")
	if exists(dst) || !exists(src) {
		return
	}
	f, err := os.Open(src)
	if err != nil {
		return
	}
	defer f.Close()
	var keep []string
	sc := bufio.NewScanner(f)
	for sc.Scan() {
		if l := strings.TrimRight(sc.Text(), "\r"); setupLine.MatchString(l) {
			keep = append(keep, l)
		}
	}
	if len(keep) > 0 {
		os.WriteFile(dst, []byte("# Vanilla Plus Menus settings\n"+strings.Join(keep, "\n")+"\n"), 0o644)
	}
}

// repair checks what the manifest says is installed and puts back what is wrong.
func (x *run) repair(chosen map[string]bool) error {
	if x.r.Manifest == nil {
		return fmt.Errorf("there is no %s: this pack has not installed anything here (use Reset and install to start clean)", manifestName)
	}
	bad := map[string]bool{}
	patched := map[string]string{} // files that a component of ours changed on purpose (BFX's mission.lvl): path -> hash it should have
	for _, mc := range x.r.Manifest.Components {
		if mc.Patch != "" {
			for rel, sha := range mc.Files {
				patched[rel] = sha
			}
		}
	}
	for id, mc := range x.r.Manifest.Components {
		if len(chosen) > 0 && !chosen[id] {
			continue
		}
		if x.p.Component(id) == nil {
			continue
		}
		for rel, want := range mc.Files {
			sha, err := sha256File(ci(x.g.Root, rel))
			if err != nil || (sha != want && sha != patched[rel]) {
				x.warn(fmt.Sprintf("%s: %s is %s", x.title(id), rel, map[bool]string{true: "missing", false: "changed"}[err != nil]))
				bad[id] = true
			}
		}
	}
	if len(bad) == 0 {
		return nil
	}
	x.addDependents(bad) // BFX put in again loses the patch on its file: BFX CIS Plus goes in again with it
	x.brought = map[string]bool{}
	for id := range bad {
		if pr := x.p.Component(id).Provides; pr != "" {
			x.brought[pr] = true
		}
	}
	for id := range bad {
		if miss := x.r.Missing(x.p.Component(id), x.brought, false); len(miss) > 0 {
			return fmt.Errorf("%s needs %s", x.title(id), strings.Join(miss, ", "))
		}
	}
	x.removals(bad, false, bad)
	x.installs(bad)
	x.add("write "+manifestName, func() error { return x.m.write(x.g) })
	return nil
}
