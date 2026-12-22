package build

import (
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"maps"
	"os"
	"path/filepath"
	"slices"
	"strconv"
	"strings"

	"bf2/internal/classes"
	"bf2/internal/haxe"
	"bf2/internal/luac"
	"bf2/internal/lvl"
)

func (j *job) scriptMod(m *scriptMod, check bool) error {
	files := map[string][]byte{} // the mod's own files, by name
	sides := map[string]*classes.Side{}
	side := func(file string) (*classes.Side, error) {
		if s := sides[slashes(file)]; s != nil {
			return s, nil
		}
		path, err := j.sideFile(file)
		if err != nil {
			return nil, err
		}
		s, err := classes.ReadSide(path)
		sides[slashes(file)] = s
		return s, err
	}
	for _, g := range m.guns {
		s, err := side(g.File)
		if err != nil {
			return fmt.Errorf("%s: %w", g.Name, err)
		}
		if files[g.Name+".lvl"], err = classes.GunFile(*g, m.id, s, j.texts, j.Log); err != nil {
			return err
		}
	}
	units := map[string]map[string]bool{} // the units in each side file of the mod's own
	for _, p := range m.packs {
		s, err := side(p.parents)
		if err != nil {
			return fmt.Errorf("%s: %w", p.file, err)
		}
		if files[p.file], units[p.file], err = j.sideFileOf(p, m.id, s); err != nil {
			return fmt.Errorf("%s: %w", p.file, err)
		}
	}
	for _, u := range m.units {
		s, err := side(u.file)
		if err != nil {
			return fmt.Errorf("%s: %w", u.unit, err)
		}
		if !s.Layers[lvl.FNV(u.unit)] {
			return fmt.Errorf("%s is no unit of %s", u.unit, u.file)
		}
	}
	if err := j.playWithOthers(m); err != nil {
		return err
	}
	patches, err := j.patchMissions(m, units, side)
	if err != nil {
		return err
	}
	for _, a := range m.announce {
		for _, f := range a.files {
			if units[f] == nil {
				return fmt.Errorf("announce %s: %s is not a file of this mod (mod.pack)", a.name, f)
			}
		}
	}
	if check {
		return nil
	}
	if err := j.script(m.id, m.title, "user_script", loaderVariable(m.id)); err != nil {
		return err
	}
	if b, _ := os.ReadFile(j.path("out", m.id+".lvl")); !strings.Contains(string(b), "BF2HX_describe") {
		return fmt.Errorf("%s.lvl does not hold the script", m.id)
	}
	for n, b := range files {
		if err := save(j.path("out", n), b); err != nil {
			return err
		}
	}
	for _, p := range patches {
		for n, b := range map[string][]byte{"mission.lvl": p.data, "original.sha256": []byte(sum(p.original)), "patched.sha256": []byte(sum(p.data))} {
			if err := save(j.path("out/patches", p.addon, n), b); err != nil {
				return err
			}
		}
	}
	return nil
}

func sum(b []byte) string {
	h := sha256.Sum256(b)
	return hex.EncodeToString(h[:])
}

// playWithOthers plays the same matches with the script alone, loaded twice, and with another mod that hooks the same functions (Last
// Stand) before and after it: one mod's hooks once threw away another's, and every change of BFX CIS Plus was gone.
func (j *job) playWithOthers(m *scriptMod) error {
	own := j.path("scripts", m.id+".lua")
	if err := save(own, []byte(j.code)); err != nil {
		return err
	}
	loads := [][]string{{own}, {own, own}}
	if other := j.Repo.Path("last_stand"); m.id != "last_stand" && exists(other) {
		code, err := haxe.Compile(other, j.path("neighbor"), j.Log)
		if err != nil {
			return fmt.Errorf("last_stand, for the test with two mods, does not compile: %w", err)
		}
		neighbor := j.path("neighbor.lua")
		if err := save(neighbor, []byte(code)); err != nil {
			return err
		}
		loads = append(loads, []string{own, neighbor}, []string{neighbor, own})
	}
	var do []func() error
	for _, scripts := range loads {
		do = append(do, func() error { return m.play(scripts) })
	}
	if err := all(do...); err != nil {
		return err
	}
	j.say("%d simulated matches, each in %d setups: each gun is read and given only where its units are", len(m.matches()), len(loads))
	return nil
}

// match is a match that reads one unit of a side file.
type match struct{ file, unit string }

// matches has one for every unit that the script changes, and one without any.
func (m *scriptMod) matches() []match {
	var out []match
	for _, g := range m.guns {
		for _, u := range g.Give {
			out = append(out, match{g.File, u.Unit})
		}
	}
	for _, u := range m.units {
		out = append(out, match{u.file, u.unit})
	}
	slices.SortFunc(out, func(a, b match) int {
		return slices.Compare([]string{a.file, a.unit}, []string{b.file, b.unit})
	})
	return append(slices.Compact(out), match{`SIDE\zzz_none.lvl`, "none"})
}

func (m match) is(file, unit string) bool {
	return slashes(file) == slashes(m.file) && strings.EqualFold(unit, m.unit)
}

// play runs the matches. The files of the guns that belong to a match have to be read after the sides and before the first unit class of a
// team, and the guns have to be given.
func (m *scriptMod) play(scripts []string) error {
	matches := m.matches()
	var reads []string
	for _, x := range matches {
		reads = append(reads, x.file+"|"+x.unit)
	}
	played, err := haxe.RunMatches(scripts, reads)
	if err != nil {
		return fmt.Errorf("the script stops in a simulated match: %w", err)
	}
	if len(played) != len(matches) {
		return errors.New("the simulated matches did not all run")
	}
	for i, x := range matches {
		if err := m.look(x, played[i]); err != nil {
			return fmt.Errorf("a match that reads %s of %s: %w", x.unit, x.file, err)
		}
	}
	return nil
}

func (m *scriptMod) look(x match, calls []haxe.Call) error {
	calls = slices.DeleteFunc(calls, func(c haxe.Call) bool { return c[0] == "print" })
	first := slices.IndexFunc(calls, func(c haxe.Call) bool { return c[0] == "AddUnitClass" })
	side := slices.IndexFunc(calls, func(c haxe.Call) bool { return c[0] == "ReadDataFile" && len(c) > 1 && c[1] == x.file })
	// (a pool of combos that is full crashes the game: research/battlefront-exe-soldiers.md)
	room := slices.ContainsFunc(calls, func(c haxe.Call) bool { return slices.Equal(c, haxe.Call{"SetMemoryPoolSize", "Combo::State", "650"}) })
	if len(m.packs) > 0 && !room {
		return errors.New("it has units of its own and makes no room for their combos: call roomForCombos()")
	}
	var got, want []string
	var sets [][]string
	inTime := true
	for i, c := range calls {
		switch {
		case c[0] == "SetClassProperty":
			sets = append(sets, c[1:])
		case c[0] == "ReadDataFile" && c[1] != "ingame.lvl" && c[1] != x.file:
			got = append(got, c[1])
			inTime = inTime && side < i && i < first
		}
	}
	var needed [][]string
	for _, g := range m.guns {
		for _, u := range g.Give {
			if x.is(g.File, u.Unit) {
				want = append(want, g.Name+".lvl")
				needed = append(needed, []string{x.unit, "WEAPONSECTION", strconv.Itoa(u.Slot)}, []string{x.unit, "WeaponName", g.Name})
			}
		}
	}
	for _, u := range m.units {
		if x.is(u.file, u.unit) {
			needed = append(needed, []string{x.unit, u.key, u.value})
		}
	}
	slices.Sort(got)
	slices.Sort(want)
	if want = slices.Compact(want); !slices.Equal(got, want) {
		return fmt.Errorf("it should read the gun files %q, it reads %q", want, got)
	}
	if !inTime {
		return errors.New("a gun file is read at the wrong time: it has to come after the side file and before the first unit class")
	}
	for _, n := range needed {
		if !slices.ContainsFunc(sets, func(s []string) bool { return slices.Equal(s, n) }) {
			return fmt.Errorf("missing SetClassProperty(%s)", strings.Join(n, ", "))
		}
	}
	if len(sets) != len(needed) {
		return fmt.Errorf("it sets %d properties, %d expected", len(sets), len(needed))
	}
	return nil
}

// patched is a mission.lvl of another addon with the mod's changes.
type patched struct {
	addon          string
	data, original []byte
}

// originalMission is what an addon's mission.lvl was before any mod patched it: the copy that the installer put away, or the file itself.
func (j *job) originalMission(addon string) ([]byte, error) {
	path := lvl.Find("addon/"+addon+"/data/_lvl_pc/mission.lvl", j.Game)
	if path == "" {
		return nil, fmt.Errorf("addon/%s is not installed: its missions are what this mod patches", addon)
	}
	if backup := filepath.Join(j.Game, "mod_backups", addon+"_mission.lvl"); exists(backup) {
		path = backup
	}
	return os.ReadFile(path)
}

// patchMissions changes the compiled scripts of other addons' missions as the mod says (ScriptMod.patchMission). It stops when a mission
// does not name what is swapped, when a class is swapped for one that is not there, or when a file of the mod is read where a class that it
// is made from may not be loaded. own has the units of the mod's files.
func (j *job) patchMissions(m *scriptMod, own map[string]map[string]bool, side func(string) (*classes.Side, error)) ([]patched, error) {
	byAddon := map[string][]missionPatch{}
	for _, p := range m.patches {
		byAddon[p.addon] = append(byAddon[p.addon], p)
	}
	var out []patched
	for _, addon := range slices.Sorted(maps.Keys(byAddon)) {
		original, err := j.originalMission(addon)
		if err != nil {
			return nil, err
		}
		wanted := map[string][]missionPatch{}
		for _, p := range byAddon[addon] {
			wanted[strings.ToLower(p.mission)] = append(wanted[strings.ToLower(p.mission)], p)
		}
		reads := map[string]map[string]bool{} // the classes that each mission reads from each side file
		seen := map[string]bool{}
		data, changed, err := lvl.EditScripts(original, func(name string, body []byte) ([]byte, error) {
			mission := strings.ToLower(name)
			todo := wanted[mission]
			if todo == nil {
				return nil, nil
			}
			if seen[mission] {
				return nil, fmt.Errorf("the mission %s is in %s twice", name, addon)
			}
			seen[mission] = true
			b, err := patchScript(body, todo, reads)
			if err != nil {
				return nil, fmt.Errorf("%s of %s: %w", name, addon, err)
			}
			return b, nil
		})
		if err != nil {
			return nil, err
		}
		for n := range wanted {
			if !seen[n] {
				return nil, fmt.Errorf("%s has no mission %s", addon, n)
			}
		}
		for _, p := range byAddon[addon] {
			s, err := side(p.file)
			if err == nil {
				err = m.checkPatch(p, s, own, reads[strings.ToLower(p.mission)+"|"+slashes(p.file)])
			}
			if err != nil {
				return nil, fmt.Errorf("patchMission %s: %w", p.mission, err)
			}
		}
		out = append(out, patched{addon, data, original})
		j.say("%s: patched %d missions of %s (%s)", m.id, len(changed), addon, strings.Join(changed, ", "))
	}
	return out, nil
}

// patchScript changes one mission, and notes what it reads from the side files.
func patchScript(body []byte, todo []missionPatch, reads map[string]map[string]bool) ([]byte, error) {
	f, err := luac.Parse(body)
	if err != nil {
		return nil, err
	}
	for _, p := range todo {
		names := map[string]string{}
		for _, s := range p.swap {
			names[s.old] = s.new
		}
		done := f.SwapNames(names)
		for _, s := range p.swap {
			if done[s.old] == 0 {
				return nil, fmt.Errorf("it does not name %s: nothing to swap", s.old)
			}
		}
		if len(p.read) > 0 {
			if err := f.ReadNames(p.file, p.read); err != nil {
				return nil, err
			}
		}
		for _, pack := range p.packs {
			if err := f.ReadAfter(p.file, pack); err != nil {
				return nil, err
			}
		}
		read := map[string]bool{}
		for _, fn := range f.All() {
			for _, c := range fn.Calls() {
				if !c.Reads(p.file) {
					continue
				}
				for _, n := range c.Texts()[1:] {
					read[strings.ToLower(n)] = true
				}
				if len(c.Args) == 1 { // (all of the file)
					read["*"] = true
				}
			}
			if fn.MaxStack > 128 {
				return nil, fmt.Errorf("it needs %d registers: the game's Lua has 128", fn.MaxStack)
			}
		}
		reads[strings.ToLower(p.mission)+"|"+slashes(p.file)] = read
	}
	return f.Dump(), nil
}

// checkPatch looks whether the classes that a changed mission names are there. read is what it reads of the side file.
func (m *scriptMod) checkPatch(p missionPatch, side *classes.Side, own map[string]map[string]bool, read map[string]bool) error {
	names := slices.Clone(p.read)
	for _, s := range p.swap {
		names = append(names, s.new)
	}
	for _, n := range names {
		ours := slices.ContainsFunc(p.packs, func(f string) bool { return own[f][strings.ToLower(n)] })
		if !ours && !side.Layers[lvl.FNV(n)] {
			return fmt.Errorf("%s is no unit of %s", n, p.file)
		}
	}
	for _, file := range p.packs {
		k := m.pack(file)
		if k == nil {
			return fmt.Errorf("%s is not a file of this mod (mod.pack)", file)
		}
		if len(k.classes) == 0 { // (only pictures: it needs nothing, and may be read after any file)
			continue
		}
		if slashes(k.parents) != slashes(p.file) {
			return fmt.Errorf("%s is made from %s, not %s", file, k.parents, p.file)
		}
		if read["*"] {
			continue
		}
		mine, needed := map[string]bool{}, map[string]bool{}
		for _, c := range k.classes {
			mine[strings.ToLower(c.name)] = true
			needed[strings.ToLower(c.parent)] = true
			for _, v := range c.values {
				if v.Key == "WeaponName" || v.Key == "OrdnanceName" {
					needed[strings.ToLower(v.Value)] = true
				}
			}
		}
		var gone []string
		for _, n := range slices.Sorted(maps.Keys(needed)) {
			if !mine[n] && !side.Carried(n, read) {
				gone = append(gone, n)
			}
		}
		if len(gone) > 0 {
			return fmt.Errorf("it reads %s where %s may not be loaded: it has to read a unit that has them first", file, strings.Join(gone, ", "))
		}
	}
	return nil
}
