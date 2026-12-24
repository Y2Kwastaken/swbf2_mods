package build

import (
	"bytes"
	"fmt"
	"maps"
	"os"
	"path/filepath"
	"regexp"
	"runtime"
	"slices"
	"strings"
	"sync"

	"bf2/internal/classes"
	"bf2/internal/haxe"
	"bf2/internal/lvl"
)

// tryout runs an addon's missions in the simulated game and looks up the files and layers that they read.
type tryout struct {
	*job
	a   *addon
	own ownFiles
	bad []string

	layers  map[string]map[uint32]bool
	content map[string][]byte
	sides   map[string]*sideOrder
	units   map[string]map[string]bool
}

// what has to be in the map: command posts, regions, objects
var inMap = []string{"CommandPost", "OnEnterRegion", "SetProperty", "KillObject", "DisableBarriers", "AddDeathRegion"}

// the addon's files that are made here
var ownMade = []string{"core.lvl", "mission.lvl", "stock_names.lvl"}

func (t *tryout) fail(format string, a ...any) {
	if s := fmt.Sprintf(format, a...); !slices.Contains(t.bad, s) {
		t.bad = append(t.bad, s)
	}
}

type outcome struct {
	calls []haxe.Call
	err   error
}

func (j *job) tryOut(a *addon) (ownFiles, error) {
	t := &tryout{job: j, a: a, own: ownFiles{}, layers: map[string]map[uint32]bool{}, content: map[string][]byte{},
		sides: map[string]*sideOrder{}, units: map[string]map[string]bool{}}
	const seeds = 3 // each with BFX CIS Plus (bfxlib.CisPlus) and without it
	missions := a.missions()
	runs := make([][2 * seeds]outcome, len(missions))
	var wg sync.WaitGroup
	slot := make(chan struct{}, runtime.NumCPU())
	for i, n := range missions {
		for k := range runs[i] {
			wg.Add(1)
			go func() {
				defer wg.Done()
				slot <- struct{}{}
				defer func() { <-slot }()
				calls, err := haxe.RunMission(j.path("scripts"), n, k%seeds+1, k >= seeds)
				runs[i][k] = outcome{calls, err}
			}()
		}
	}
	wg.Wait()
	i := 0
	for _, m := range a.maps {
		for _, x := range m.missions {
			if err := t.mission(missions[i], append(slices.Clone(a.needs), x.needs...), runs[i][:]); err != nil {
				return nil, err
			}
			i++
		}
	}
	if len(t.bad) > 0 {
		return nil, fmt.Errorf("%w:\n!! %s", errMissions, strings.Join(t.bad, "\n!! "))
	}
	return t.own, nil
}

func (t *tryout) mission(name string, needs []string, runs []outcome) error {
	var used map[string]bool
	for _, r := range runs {
		if r.err != nil {
			t.fail("%s stops with: %s", name, r.err)
			return nil
		}
		var err error
		if used, err = t.run(name, needs, r.calls); err != nil {
			return err
		}
	}
	t.say("%s runs: %d calls to the game, %d unit classes", name, len(runs[len(runs)-1].calls), len(used))
	return nil
}

// read is a side file that a mission reads, and the names it gives.
type read struct {
	file  string
	names []string
}

var otherAddon = regexp.MustCompile(`^\.\.\\\.\.\\addon\\([^\\]+)`)

// run looks at the calls of one run, and gives the unit classes it uses.
func (t *tryout) run(name string, needs []string, calls []haxe.Call) (map[string]bool, error) {
	loaded, used := map[string]bool{}, map[string]bool{}
	teams, points := map[string][]string{}, map[string]string{}
	var world, sides []read
	for _, c := range calls {
		f, args := c[0], c[1:]
		switch {
		case f == "AddUnitClass" || f == "SetHeroClass":
			used[strings.ToLower(args[1])] = true
			if f == "AddUnitClass" {
				teams[args[0]] = append(teams[args[0]], strings.ToLower(args[1]))
			}
		case f == "SetProperty" && strings.HasPrefix(strings.ToLower(args[1]), "class"):
			used[strings.ToLower(args[2])] = true
		}
		if slices.Contains(inMap, f) && len(world) > 0 {
			there := false
			for _, w := range world {
				has, err := t.has(w, args[0])
				if err != nil {
					return nil, err
				}
				there = there || has
			}
			if !there {
				t.fail("%s: the map has no %s", name, args[0])
			}
		}
		if f != "ReadDataFile" && f != "OpenAudioStream" {
			continue
		}
		path, bank, _ := strings.Cut(args[0], ";")
		names := args[1:]
		if f == "ReadDataFile" {
			for _, n := range names {
				loaded[strings.ToLower(n)] = true
			}
		}
		low := strings.ToLower(path)
		own := strings.HasPrefix(low, "dc:")
		if own && slices.Contains(ownMade, low[3:]) {
			continue
		}
		if m := otherAddon.FindStringSubmatch(path); m != nil && !slices.ContainsFunc(needs, func(n string) bool { return strings.EqualFold(n, m[1]) }) {
			t.fail(`%s: reads files of addon %s, add it to "needs" of your Addon`, name, m[1])
		}
		if low == "bfx_cis_plus_bx.lvl" { // BFX CIS Plus's own file (bfxlib.CisPlus): its droids are made from three of BFX's
			var gone []string
			for _, u := range []string{"cis_inf_rifleman", "cis_inf_magnaguard"} {
				if !loaded[u] {
					gone = append(gone, u)
				}
			}
			if !loaded["cis_inf_sniper"] && !loaded["cis_inf_nem_sniper"] {
				gone = append(gone, "a sniper")
			}
			if len(gone) > 0 {
				t.fail("%s: BFX CIS Plus's file is read before %s are loaded", name, strings.Join(gone, ", "))
			}
			loaded["cis_inf_bx_commando"], loaded["cis_inf_bx_captain"] = true, true
			continue
		}
		sound := bank != "" || own && strings.HasPrefix(low, "dc:sound") // (a small one of the addon's own has no banks)
		var file string
		if own {
			file = lvl.Find(path[3:], t.a.copyFrom...)
		} else {
			file = lvl.Find(path, filepath.Join(t.Game, "data", "_lvl_pc"))
		}
		if file == "" {
			t.fail("%s: there is no file %s", name, path)
			continue
		}
		if own {
			t.copies(file, path[3:], names, sound || f != "ReadDataFile")
		}
		if f == "ReadDataFile" {
			side := strings.Contains(low, "side")
			if !side && (len(names) > 0 || own) && !sound && !strings.Contains(low, "load") {
				world = append(world, read{file, names})
			}
			if side && bank == "" {
				sides = append(sides, read{file, names})
			}
			if side && (len(names) > 0 || own) {
				u, err := t.unitsIn(read{file, names})
				if err != nil {
					return nil, err
				}
				maps.Copy(loaded, u)
				if own {
					if err := unlockPoints(file, points); err != nil {
						return nil, err
					}
				}
			}
		} else {
			names = nil
		}
		if bank != "" {
			names = append([]string{bank}, names...)
		}
		have := t.layers[file]
		if have == nil {
			var err error
			if have, err = layerNames(file); err != nil {
				return nil, err
			}
			t.layers[file] = have
		}
		for _, n := range names { // (most Dark Times sky files lack the layer their own missions name)
			if !have[lvl.FNV(n)] && !strings.Contains(low, "sky") {
				t.fail("%s: no %s in %s", name, n, path)
			}
		}
	}
	for _, team := range slices.Sorted(maps.Keys(teams)) {
		if !slices.ContainsFunc(teams[team], func(u string) bool { return points[u] == "" || points[u] == "0" }) {
			t.fail("%s: every class of team %s asks for points first (PointsToUnlock), so a player cannot start", name, team)
		}
	}
	early, err := t.tooEarly(sides)
	if err != nil {
		return nil, err
	}
	for _, e := range early {
		t.fail("%s: %s is loaded before %s, which it is made from", name, e.name, e.from)
	}
	for _, u := range slices.Sorted(maps.Keys(used)) {
		if !loaded[u] {
			t.fail("%s: %s is used but not loaded", name, u)
		}
	}
	return used, nil
}

// unlockPoints notes how many points the units in a file ask for before a player can pick them.
func unlockPoints(file string, points map[string]string) error {
	top, err := lvl.ReadFile(file)
	if err != nil {
		return err
	}
	lvl.Walk(top, func(c lvl.Chunk) {
		if c.Tag != "entc" {
			return
		}
		k := classes.Read(c)
		for _, p := range k.Props {
			if p.Key == lvl.FNV("PointsToUnlock") {
				points[strings.ToLower(k.Name)] = p.Value
			}
		}
	})
	return nil
}

// copies notes a file that has to go into the addon, and what of it.
func (t *tryout) copies(file, path string, names []string, sound bool) {
	f := t.own[file]
	if f == nil {
		f = &ownFile{path: path, layers: map[string]bool{}}
		t.own[file] = f
	}
	f.sound = f.sound || sound
	f.every = f.every || len(names) == 0
	for _, n := range names {
		f.layers[strings.ToLower(n)] = true
	}
}

func (r read) key() string { return r.file + "|" + strings.Join(r.names, "|") }

func lower(b []byte) []byte { // (bytes.ToLower would take the numbers in a file for letters)
	out := make([]byte, len(b))
	for i, c := range b {
		if c >= 'A' && c <= 'Z' {
			c += 'a' - 'A'
		}
		out[i] = c
	}
	return out
}

// has says whether a name is in a map: in the file's base or in the layers that the mission names, not in other modes' layers.
func (t *tryout) has(w read, name string) (bool, error) {
	b, ok := t.content[w.key()]
	if !ok {
		file, err := os.ReadFile(w.file)
		if err != nil {
			return false, err
		}
		if len(w.names) > 0 {
			top, err := lvl.File(file)
			if err != nil {
				return false, fmt.Errorf("%s: %w", w.file, err)
			}
			file = nil
			for _, c := range top {
				if c.Tag != "lvl_" || w.wants(c) {
					file = append(file, c.Body...)
				}
			}
		}
		b = lower(file)
		t.content[w.key()] = b
	}
	find := append(lower([]byte(name)), 0)
	for at := 0; ; at++ {
		i := bytes.Index(b[at:], find)
		if i < 0 {
			return false, nil
		}
		at += i
		if at == 0 || !wordByte(b[at-1]) {
			return true, nil
		}
	}
}

func wordByte(c byte) bool { return c == '_' || c >= '0' && c <= '9' || c >= 'a' && c <= 'z' }

// wants says whether the read names this layer.
func (r read) wants(c lvl.Chunk) bool {
	n, _ := c.Layer()
	return slices.ContainsFunc(r.names, func(s string) bool { return lvl.FNV(s) == n })
}

func (t *tryout) unitsIn(r read) (map[string]bool, error) {
	if u := t.units[r.key()]; u != nil {
		return u, nil
	}
	top, err := lvl.ReadFile(r.file)
	if err != nil {
		return nil, err
	}
	out := map[string]bool{} // (a layer can hold units with other names than its own)
	for _, c := range top {
		if c.Tag == "lvl_" && (len(r.names) == 0 || r.wants(c)) {
			_, inside := c.Layer()
			maps.Copy(out, classNames(lvl.Whole(inside)))
		}
	}
	if len(r.names) == 0 {
		maps.Copy(out, classNames(top))
	}
	t.units[r.key()] = out
	return out, nil
}

// madeFrom is a class and the one it is made from.
type madeFrom struct{ name, from string }

// sideOrder is the classes of a side file in the order the game reads them: outside of layers, and by layer.
type sideOrder struct {
	base   []madeFrom
	order  []uint32
	layers map[uint32][]madeFrom
}

func (t *tryout) side(file string) (*sideOrder, error) {
	if s := t.sides[file]; s != nil {
		return s, nil
	}
	top, err := lvl.ReadFile(file)
	if err != nil {
		return nil, err
	}
	look := func(chunks []lvl.Chunk) (out []madeFrom) {
		for _, c := range chunks {
			switch c.Tag {
			case "entc", "wpnc", "ordc", "expc":
				k := classes.Read(c)
				out = append(out, madeFrom{strings.ToLower(k.Name), k.Parent})
			}
		}
		return out
	}
	s := &sideOrder{base: look(top), layers: map[uint32][]madeFrom{}}
	for _, c := range top {
		if c.Tag == "lvl_" {
			n, inside := c.Layer()
			if _, ok := s.layers[n]; !ok {
				s.order = append(s.order, n)
			}
			s.layers[n] = append(s.layers[n], look(lvl.Whole(inside))...)
		}
	}
	t.sides[file] = s
	return s, nil
}

// tooEarly are the classes that are read before the class they are made from.
func (t *tryout) tooEarly(reads []read) (out []madeFrom, err error) {
	var order []madeFrom
	for _, r := range reads {
		s, err := t.side(r.file)
		if err != nil {
			return nil, err
		}
		order = append(order, s.base...)
		wanted := s.order
		if len(r.names) > 0 {
			wanted = nil
			for _, n := range r.names {
				wanted = append(wanted, lvl.FNV(n))
			}
		}
		for _, n := range wanted {
			order = append(order, s.layers[n]...)
		}
	}
	everything, seen := map[string]bool{}, map[string]bool{}
	for _, c := range order {
		everything[c.name] = true
	}
	for _, c := range order {
		if everything[c.from] && !seen[c.from] && c.from != c.name {
			out = append(out, c)
		}
		seen[c.name] = true
	}
	return out, nil
}
