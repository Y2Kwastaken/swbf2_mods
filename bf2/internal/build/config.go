package build

import (
	"fmt"
	"regexp"
	"slices"
	"strconv"
	"strings"

	"bf2/internal/assets"
	"bf2/internal/classes"
	"bf2/internal/haxe"
	"bf2/internal/lvl"
)

// config is what a project says it is: one of the three.
type config struct {
	addon  *addon
	script *scriptMod
	menus  *menuMod
}

// addon is a folder in GameData/addon: maps, or more eras and modes for the maps of others.
type addon struct {
	id       string
	needs    []string // other addons
	maps     []*gameMap
	texts    []lvl.Text1
	copyFrom []string // folders with files of other mods
	vehicles map[assets.Vehicle]string
	moved    map[string]map[string]assets.Place // new places for objects, by the path of the map and the object's name
	baked    map[string]string                  // the settings file for the look of a copied map, by its path
	later    []string                           // texts that the missions read themselves
	script   string                             // the name of its script
	menu     bool                               // it has a menuFile
}

type gameMap struct {
	id, name, about string // no name: another addon's map, or the game's
	color           []string
	eras            []eraName
	missions        []mission
	namesFrom       string // the core.lvl with its name ("": the game has it, or it is ours)
}

// eraName is what the menu calls an era on a map.
type eraName struct{ era, name, icon string }

type mission struct {
	era, mode string
	needs     []string // addons that only this mission reads, sorted
}

func (m *gameMap) mission(x mission) string { return m.id + x.era + "_" + x.mode }

func (a *addon) missions() (out []string) {
	for _, m := range a.maps {
		for _, x := range m.missions {
			out = append(out, m.mission(x))
		}
	}
	return out
}

// scriptMod is a script that runs in every match, with the files it reads.
type scriptMod struct {
	id, title string
	guns      []*classes.Gun
	units     []unitSet
	patches   []missionPatch
	announce  []announcement
	packs     []*pack
}

// unitSet is a value that the script sets on a unit of a side file.
type unitSet struct{ file, unit, key, value string }

// missionPatch is a change to a mission of another addon.
type missionPatch struct {
	addon, mission, file string
	swap                 []swap
	read, packs          []string
}

type swap struct{ old, new string }

// announcement is a name under which other mods find files of this one.
type announcement struct {
	name  string
	files []string
}

// pack is a side file of the mod's own.
type pack struct {
	file, parents string // parents: the side file that has the classes they are made from
	classes       []*packClass
}

type packClass struct {
	kind, name, parent, label string
	values                    []classes.Set
}

type menuMod struct{ id, title, variable string }

var (
	scriptID = regexp.MustCompile(`^[A-Za-z0-9_]+$`)
	menuID   = regexp.MustCompile(`^[a-z0-9_]+$`)
	mapID    = regexp.MustCompile(`^\w{3,4}$`)
)

func or(a, b string) string {
	if a == "" {
		return b
	}
	return a
}

// loaderVariable is the variable that a mod's loaders remember their slot in.
func loaderVariable(id string) string { return id + "_LoaderSlot" }

// describe asks the compiled project what it is.
func describe(scripts, script string) (*config, error) {
	rows, err := haxe.Describe(scripts, script)
	if err != nil {
		return nil, fmt.Errorf("the project cannot be set up: %w", err)
	}
	c, a := &config{}, &addon{vehicles: map[assets.Vehicle]string{}, baked: map[string]string{}, moved: map[string]map[string]assets.Place{}}
	texts := map[string]string{}
	for _, row := range rows {
		v := append(row[1:len(row):len(row)], "", "", "", "", "", "")
		if err := c.row(a, texts, row[0], v); err != nil {
			return nil, err
		}
	}
	for k, t := range texts {
		a.texts = append(a.texts, lvl.Text1{Key: k, Text: t})
	}
	slices.SortFunc(a.texts, func(x, y lvl.Text1) int { return strings.Compare(x.Key, y.Key) })
	switch {
	case c.menus != nil:
		if !menuID.MatchString(c.menus.id) {
			return nil, fmt.Errorf("MenuMod id %q: use lower case letters, digits and _ only", c.menus.id)
		}
	case c.script != nil:
		if !scriptID.MatchString(c.script.id) {
			return nil, fmt.Errorf("ScriptMod id %q: use letters, digits and _ only", c.script.id)
		}
		for _, g := range c.script.guns { // (Lua gives them in another order every time)
			byKey := func(x, y classes.Set) int { return strings.Compare(x.Key, y.Key) }
			slices.SortFunc(g.Weapon, byKey)
			slices.SortFunc(g.Ordnance, byKey)
		}
	default:
		c.addon = a
		a.script = strings.ToLower(a.id) + "_missions"
		return c, a.check()
	}
	return c, nil
}

// row takes in one line of the description: see bf2lib's Addon, ScriptMod and MenuMod, which write them.
func (c *config) row(a *addon, texts map[string]string, kind string, v []string) error {
	s := c.script
	if s == nil && slices.Contains([]string{"gun", "set", "patch", "announce", "pack", "class", "cset", "unitset", "give"}, kind) {
		return fmt.Errorf("%s without a ScriptMod", kind)
	}
	if len(a.maps) == 0 && (kind == "color" || kind == "era" || kind == "mission") {
		return fmt.Errorf("%s without a map", kind)
	}
	switch kind {
	case "scriptmod":
		c.script = &scriptMod{id: v[0], title: or(v[1], v[0])}
	case "menumod":
		c.menus = &menuMod{id: v[0], title: or(v[1], v[0]), variable: or(v[3], loaderVariable(v[0]))}
	case "gun":
		if s.gun(v[0]) != nil {
			return fmt.Errorf("the gun %s is made twice", v[0])
		}
		s.guns = append(s.guns, &classes.Gun{Name: v[0], File: v[1], Parent: v[2], Label: v[3]})
	case "set":
		g := s.gun(v[0])
		values := &g.Weapon
		if v[1] == "ordnance" {
			values = &g.Ordnance
		}
		for i := range *values {
			if (*values)[i].Key == v[2] {
				(*values)[i].Value = v[3]
				return nil
			}
		}
		*values = append(*values, classes.Set{Key: v[2], Value: v[3]})
	case "give":
		slot, err := strconv.Atoi(v[2])
		if err != nil {
			return err
		}
		g := s.gun(v[0])
		g.Give = append(g.Give, classes.Give{Unit: v[1], Slot: slot})
	case "patch":
		p := missionPatch{addon: v[0], mission: v[1], file: v[2], read: strings.Fields(v[4]), packs: strings.Fields(v[5])}
		for _, x := range strings.Fields(v[3]) {
			old, new, _ := strings.Cut(x, ">")
			p.swap = append(p.swap, swap{old, new})
		}
		s.patches = append(s.patches, p)
	case "announce":
		s.announce = append(s.announce, announcement{v[0], strings.Fields(v[1])})
	case "pack":
		s.packs = append(s.packs, &pack{file: v[0], parents: v[1]})
	case "class":
		p := s.pack(v[0])
		p.classes = append(p.classes, &packClass{kind: v[1], name: v[2], parent: v[3], label: v[4]})
	case "cset":
		for _, x := range s.pack(v[0]).classes {
			if x.name == v[1] {
				x.values = append(x.values, classes.Set{Key: v[2], Value: v[3]})
				break
			}
		}
	case "unitset":
		s.units = append(s.units, unitSet{v[0], v[1], v[2], v[3]})
	case "addon":
		a.id = v[0]
	case "need":
		a.needs = append(a.needs, v[0])
	case "map":
		a.maps = append(a.maps, &gameMap{id: v[0], name: v[1], about: v[2]})
	case "color":
		a.maps[len(a.maps)-1].color = v[:3]
	case "era":
		m := a.maps[len(a.maps)-1]
		m.eras = append(m.eras, eraName{v[0], v[1], v[2]})
	case "mission":
		m := a.maps[len(a.maps)-1]
		needs := strings.Fields(v[2])
		slices.Sort(needs)
		m.missions = append(m.missions, mission{v[0], v[1], slices.Compact(needs)})
	case "text":
		texts[v[0]] = v[1]
	case "copy":
		a.copyFrom = append(a.copyFrom, v[0])
	case "replace":
		a.vehicles[assets.Vehicle{Side: v[0], Name: strings.ToLower(v[1])}] = v[2]
	case "move":
		var to assets.Place
		if _, err := fmt.Sscan(v[2], &to[0], &to[1], &to[2]); err != nil {
			return fmt.Errorf("the new place of %s: %w", v[1], err)
		}
		if a.moved[slashes(v[0])] == nil {
			a.moved[slashes(v[0])] = map[string]assets.Place{}
		}
		a.moved[slashes(v[0])][strings.ToLower(v[1])] = to
	case "bake":
		a.baked[slashes(v[0])] = v[1]
	case "later":
		a.later = append(a.later, v[0])
	}
	return nil
}

func slashes(path string) string { return strings.ToLower(strings.ReplaceAll(path, "\\", "/")) }

func (s *scriptMod) gun(name string) *classes.Gun {
	for _, g := range s.guns {
		if g.Name == name {
			return g
		}
	}
	return nil
}

func (s *scriptMod) pack(file string) *pack {
	for _, p := range s.packs {
		if p.file == file {
			return p
		}
	}
	return nil
}

// check finds the mistakes that the compiler cannot see.
func (a *addon) check() error {
	if !scriptID.MatchString(a.id) {
		return fmt.Errorf("addon folder %q: use letters and digits only", a.id)
	}
	if len(a.maps) == 0 {
		return fmt.Errorf("%s has no maps", a.id)
	}
	seen := map[string]bool{}
	for _, m := range a.maps {
		if !mapID.MatchString(m.id) {
			return fmt.Errorf("map id %q: use 3 or 4 letters or digits", m.id)
		}
		if len(m.missions) == 0 && m.color == nil {
			return fmt.Errorf("map %s has no missions", m.id)
		}
		for _, x := range m.missions {
			n := m.mission(x)
			if seen[strings.ToLower(n)] {
				return fmt.Errorf("mission %s is added twice", n)
			}
			seen[strings.ToLower(n)] = true
		}
		if m.name != "" && len(m.missions) > 0 && len(m.parts()[0].needs) > 0 && len(m.parts()) > 1 {
			return fmt.Errorf("map %s: every mission needs another addon; put it in needs of the Addon", m.id)
		}
	}
	return nil
}

// part is the missions of a map that need the same addons.
type part struct {
	needs    []string
	missions []mission
}

// parts are a map's missions by the addons they need, those without needs first.
func (m *gameMap) parts() (out []part) {
	if len(m.missions) == 0 {
		return []part{{}}
	}
	sorted := slices.Clone(m.missions)
	slices.SortStableFunc(sorted, func(a, b mission) int { return slices.Compare(a.needs, b.needs) })
	for _, x := range sorted {
		if n := len(out); n == 0 || !slices.Equal(out[n-1].needs, x.needs) {
			out = append(out, part{needs: x.needs})
		}
		out[len(out)-1].missions = append(out[len(out)-1].missions, x)
	}
	return out
}
