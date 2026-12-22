// Package names writes bf2_haxe/lib's lists of names: the units, heroes, vehicles and weapons in each side file of the installed game, so the
// editor can complete them and a typo does not compile.
package names

import (
	"bytes"
	"errors"
	"fmt"
	"io"
	"maps"
	"os"
	"path/filepath"
	"regexp"
	"slices"
	"strings"

	"bf2/internal/classes"
	"bf2/internal/lvl"
)

// Usage lists the commands.
const Usage = `
  names write                           write bf2_haxe/lib's lists of units and weapons from the installed game
  names check                           confirm that the functions in Game.hx and Events.hx exist in the game
  names posts <Name> <map.lvl> <layer>  an enum of a map's command posts, to put in a mission
`

// Run does `bf2 names <args>`.
func Run(args []string, lib, game string, out io.Writer) error {
	switch {
	case len(args) == 1 && args[0] == "write":
		return write(lib, game, out)
	case len(args) == 1 && args[0] == "check":
		return check(lib, game, out)
	case len(args) == 4 && args[0] == "posts":
		return posts(args[1], args[2], args[3], out)
	}
	return errors.New("names what?\n" + Usage)
}

var (
	ident   = regexp.MustCompile(`^[A-Za-z_]\w*$`)
	word    = regexp.MustCompile(`[A-Za-z]\w{3,60}`)
	notWord = regexp.MustCompile(`\W`)
	unit    = regexp.MustCompile(`^\w{3}_(inf|hero|fly|hover|walk|tread|bldg)_`)
	post    = regexp.MustCompile(`(?i)controlzone|command_?post`)
)

// side is what a side file has.
type side struct {
	units   []string
	parts   map[string]string // layers that are no unit themselves (BFX's repaints are only textures), with what they are
	weapons map[string]string // the first spelling of each, by its lower case
	from    map[string]string // what each unit is made from
	unknown int               // layers whose name nobody knows
}

func readSide(path string, known map[uint32]string) (*side, error) {
	top, err := lvl.ReadFile(path)
	if err != nil {
		return nil, err
	}
	type layer struct {
		name   string
		inside []string
		tags   map[string]bool
	}
	s := &side{parts: map[string]string{}, weapons: map[string]string{}, from: map[string]string{}}
	layers, made := map[uint32]*layer{}, map[string]bool{}
	lvl.Walk(top, func(c lvl.Chunk) {
		if c.Tag == "entc" {
			if u := classes.Read(c); u.Parent != "" && s.from[strings.ToLower(u.Name)] == "" {
				s.from[strings.ToLower(u.Name)] = u.Parent
			}
		}
		if c.Tag != "lvl_" {
			return
		}
		number, body := c.Layer()
		l := &layer{name: known[number], tags: map[string]bool{}}
		for _, k := range lvl.Whole(body) {
			l.tags[k.Tag] = true
			switch k.Tag {
			case "wpnc":
				if n := classes.Read(k).Name; s.weapons[strings.ToLower(n)] == "" {
					s.weapons[strings.ToLower(n)] = n
				}
			case "entc":
				n := strings.ToLower(classes.Read(k).Name)
				l.inside, made[n] = append(l.inside, n), true
			}
		}
		if i := slices.IndexFunc(l.inside, func(n string) bool { return lvl.FNV(n) == number }); i >= 0 {
			l.name = l.inside[i]
		}
		layers[number] = l
	})
	for _, l := range layers {
		name := strings.ToLower(l.name)
		switch {
		case !ident.MatchString(name):
			s.unknown++
		case made[name]:
			s.units = append(s.units, name)
		case len(l.inside) > 0:
			units := slices.DeleteFunc(slices.Sorted(slices.Values(l.inside)), func(n string) bool { return !unit.MatchString(n) || strings.Contains(n, "default") })
			s.parts[name] = "a pack with " + strings.Join(units, ", ")
		case len(l.tags) == 1 && l.tags["tex_"]:
			s.parts[name] = "repaint, only textures"
		default:
			s.parts[name] = "only a model"
		}
	}
	slices.Sort(s.units)
	return s, nil
}

// shown is a name as a comment for the editor.
func shown(texts *lvl.Table, more *lvl.Table, key string) string {
	k := lvl.FNV(key)
	t := texts
	if more.Has(k) {
		t = more
	}
	return strings.ReplaceAll(strings.TrimSpace(t.Get(k)), "*/", "")
}

func comment(s string) string {
	if s == "" {
		return ""
	}
	return "\t/** " + s + " **/\n"
}

// library is one of the libraries: the stock game's, or BFX's.
type library struct {
	name, prefix, folder string // folder: under side/
	stock, own           *lvl.Table
}

type sideFile struct{ name, units, parts, weapons, path string }

func write(lib, game string, out io.Writer) error {
	data := lvl.Find("data/_lvl_pc", game)
	bfx := lvl.Find("addon/BFX/data/_lvl_pc", game)
	known := map[uint32]string{}
	for _, d := range []string{data, bfx} {
		b, _ := os.ReadFile(lvl.Find("mission.lvl", d))
		for _, w := range word.FindAll(b, -1) {
			known[lvl.FNV(string(w))] = string(w)
		}
	}
	english := func(folder string) *lvl.Table {
		t, err := lvl.ReadTexts(lvl.Find("core.lvl", folder))
		if err != nil {
			return nil
		}
		return t.In("english")
	}
	stock := english(data)
	for _, l := range []library{{"bf2lib", "", "", stock, nil}, {"bfxlib", "Bfx", "BFX", stock, english(bfx)}} {
		d := lvl.Find("side", data)
		if l.folder != "" {
			if d = lvl.Find("side/"+l.folder, data); d == "" {
				fmt.Fprintln(out, "== BFX is not installed, its lists stay as they are")
				continue
			}
		}
		if err := l.write(filepath.Join(lib, l.name, "names"), d, known, out); err != nil {
			return err
		}
	}
	return nil
}

const written = "// Written by `bf2 names write`\n"

func (l library) write(folder, sides string, known map[uint32]string, out io.Writer) error {
	list, err := os.ReadDir(sides)
	if err != nil {
		return err
	}
	files, found := map[string]string{}, []sideFile{}
	read := map[string]*side{}
	from := map[string]string{} // (over all files: a unit can be made from one of another file)
	for _, e := range list {
		if e.IsDir() || !strings.EqualFold(filepath.Ext(e.Name()), ".lvl") {
			continue
		}
		s, err := readSide(filepath.Join(sides, e.Name()), known)
		if err != nil {
			return err
		}
		read[e.Name()] = s
		for u, p := range s.from {
			if from[u] == "" {
				from[u] = p
			}
		}
	}
	for _, file := range slices.Sorted(maps.Keys(read)) {
		s := read[file]
		if len(s.units)+len(s.parts)+len(s.weapons) == 0 {
			continue
		}
		name := strings.ToLower(strings.TrimSuffix(file, filepath.Ext(file)))
		class := l.prefix + strings.ToUpper(name[:1]) + name[1:]
		if class[0] >= '0' && class[0] <= '9' {
			class = "Side" + class
		}
		path := strings.Join(slices.DeleteFunc([]string{"SIDE", l.folder, name + ".lvl"}, func(p string) bool { return p == "" }), `\`)
		add := func(class, what, body string) {
			files[class] = fmt.Sprintf("package %s.names;\n\nimport bf2lib.Types;\n\n%s/** %s %s **/\nenum abstract %s(String) to String {\n%s}\n", l.name, written, what, path, class, body)
		}
		f := sideFile{name, "NoUnits", "NoParts", "NoWeapons", strings.ReplaceAll(path, `\`, `\\`)}
		if name[0] >= '0' && name[0] <= '9' {
			f.name = "clones" + name
		}
		named := 0
		if len(s.units) > 0 {
			var b strings.Builder
			for _, u := range s.units {
				text := l.unitName(u, from)
				if text != "" {
					named++
				}
				fmt.Fprintf(&b, "%s\tvar %s;\n", comment(text), u)
			}
			b.WriteString("\n\t@:to inline function toUnitClass():UnitClass return UnitClass.named(this);\n\n\t@:to inline function toProperty():PropertyValue return this;\n")
			f.units = class
			add(f.units, "Units in", b.String())
		}
		if len(s.parts) > 0 {
			var b strings.Builder
			for _, p := range slices.Sorted(maps.Keys(s.parts)) {
				fmt.Fprintf(&b, "%s\tvar %s;\n", comment(s.parts[p]), p)
			}
			f.parts = class + "Parts"
			add(f.parts, "Not units themselves, only for `load`:", b.String())
		}
		if len(s.weapons) > 0 {
			f.weapons = class + "Weapons"
			add(f.weapons, "Weapons in", l.weapons(s.weapons))
		}
		found = append(found, f)
		fmt.Fprintf(out, "%-10s %3d units, %d with an in-game name; %d parts, %d weapons", class, len(s.units), named, len(s.parts), len(s.weapons))
		if s.unknown > 0 {
			fmt.Fprintf(out, "; %d unknown", s.unknown)
		}
		fmt.Fprintln(out)
	}
	var b strings.Builder
	fmt.Fprintf(&b, "package %s.names;\n\nimport bf2lib.Types;\n\n%s/** Side files: `%sSides.rep.load([rep_hero_yoda])` **/\nclass %sSides {\n", l.name, written, l.prefix, l.prefix)
	for _, f := range found {
		fmt.Fprintf(&b, "\tpublic static inline final %s = new SideFile<%s, %s, %s>(\"%s\");\n", f.name, f.units, f.parts, f.weapons, f.path)
	}
	files[l.prefix+"Sides"] = b.String() + "}\n"

	// (all of it is known now: the old lists can go)
	old, err := filepath.Glob(filepath.Join(folder, "*.hx"))
	if err != nil {
		return err
	}
	for _, f := range old {
		if err := os.Remove(f); err != nil {
			return err
		}
	}
	for class, text := range files {
		if err := os.WriteFile(filepath.Join(folder, class+".hx"), []byte(text), 0o644); err != nil {
			return err
		}
	}
	return nil
}

// unitName is a unit's name in the game. A reskin has none of its own: its parent's is used.
func (l library) unitName(unit string, from map[string]string) string {
	seen := map[string]bool{}
	for n := unit; n != "" && !seen[n]; n = from[n] {
		seen[n] = true
		if s := shown(l.stock, l.own, classes.UnitKey(n)); s != "" {
			return s
		}
	}
	return ""
}

// weapons are the lines of a list of weapons: a valid name for each class, with its real name as the value (some have a - in them).
func (l library) weapons(weapons map[string]string) string {
	var b strings.Builder
	used := map[string]bool{}
	for _, low := range slices.Sorted(maps.Keys(weapons)) {
		name := weapons[low]
		n := notWord.ReplaceAllString(name, "_")
		if n[0] >= '0' && n[0] <= '9' {
			n = "w" + n
		}
		for used[strings.ToLower(n)] {
			n += "_"
		}
		used[strings.ToLower(n)] = true
		fmt.Fprintf(&b, "%s\tvar %s = \"%s\";\n", comment(shown(l.stock, l.own, classes.WeaponKey(name))), n, name)
	}
	return b.String()
}

func posts(name, file, layer string, out io.Writer) error {
	top, err := lvl.ReadFile(file)
	if err != nil {
		return err
	}
	found := map[string]bool{}
	lvl.Walk(top, func(c lvl.Chunk) {
		if c.Tag != "wrld" || !strings.EqualFold(lvl.Text(lvl.Get(c.Body, "NAME")), layer) {
			return
		}
		for _, o := range lvl.Whole(c.Body) {
			if o.Tag != "inst" {
				continue
			}
			if info := lvl.Get(o.Body, "INFO"); post.MatchString(lvl.Text(lvl.Get(info, "TYPE"))) {
				found[lvl.Text(lvl.Get(info, "NAME"))] = true
			}
		}
	})
	if len(found) == 0 {
		return fmt.Errorf("%s has no command posts in a layer %s", file, layer)
	}
	fmt.Fprintf(out, "/** Command posts of %s, layer %s **/\nenum abstract %s(String) to String {\n", filepath.Base(file), layer, name)
	for _, p := range slices.Sorted(maps.Keys(found)) {
		fmt.Fprintf(out, "\tvar %s = \"%s\";\n", notWord.ReplaceAllString(p, "_"), p)
	}
	fmt.Fprintln(out, "}")
	return nil
}

var function = regexp.MustCompile(`static function (\w+)`)

func check(lib, game string, out io.Writer) error {
	exe, err := os.ReadFile(filepath.Join(game, "BattlefrontII.exe"))
	if err != nil {
		return err
	}
	there := func(name string) bool {
		find := append([]byte(name), 0)
		for at := 0; ; at++ {
			i := bytes.Index(exe[at:], find)
			if i < 0 {
				return false
			}
			if at += i; at == 0 || notWord.Match(exe[at-1:at]) {
				return true
			}
		}
	}
	event := func(name string) bool { // the game puts these together from "On%s%s" and the event's name
		for _, start := range []string{"On", "Release"} {
			if rest, ok := strings.CutPrefix(name, start); ok {
				short := rest
				for _, end := range []string{"Name", "Team", "Class"} {
					short = strings.TrimSuffix(short, end)
				}
				return there(rest) || there(short)
			}
		}
		return false
	}
	n := 0
	var missing []string
	for _, f := range []string{"Game.hx", "Events.hx"} {
		b, err := os.ReadFile(filepath.Join(lib, "bf2lib", f))
		if err != nil {
			return err
		}
		for _, m := range function.FindAllSubmatch(b, -1) {
			if name := string(m[1]); !there(name) && !event(name) {
				missing = append(missing, name)
			}
			n++
		}
	}
	fmt.Fprintf(out, "%d functions, %d not found\n", n, len(missing))
	if len(missing) > 0 {
		return errors.New("not in the game: " + strings.Join(missing, ", "))
	}
	return nil
}
