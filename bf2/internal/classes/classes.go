// Package classes reads and writes the classes of side files: units (entc), weapons (wpnc), ordnance (ordc) and explosions (expc).
//
// How the game reads a weapon (BattlefrontII.exe, 0x67a240):
//   - BASE names the parent, which has to be loaded already, and TYPE the new class, which is a copy of it.
//   - A name that exists already is skipped: the first class loaded under a name stays.
//   - A weapon finds its ordnance and the text of its name while it loads, so both come first in the file.
//   - The copy keeps what the parent had found, but not its models: a weapon says GeometryName and HighResGeometry again (the picture
//     in the HUD is missing otherwise).
package classes

import (
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"strings"

	"bf2/internal/lvl"
)

// The kinds of class, by the tag of their chunk.
var kinds = map[string]string{"entc": "unit", "wpnc": "weapon", "ordc": "ordnance", "expc": "explosion"}

func tag(kind string) string {
	for t, k := range kinds {
		if k == kind {
			return t
		}
	}
	panic("no class of kind " + kind)
}

// Prop is a value that a class says: the number of the property's name, and its text.
type Prop struct {
	Key   uint32
	Value string
}

// Class is a class of a side file.
type Class struct {
	Kind, Name string
	Parent     string // in lower case
	Props      []Prop
	In         map[uint32]bool // the layers that have it
	Loose      bool            // it is outside of all layers (too)
}

// Side is what a side file has. Names are in lower case; the first class of a name counts, as in the game.
type Side struct {
	Path    string
	Units   map[string]*Class
	Weapons map[string]*Class // and ordnance and explosions
	Layers  map[uint32]bool
}

// ReadSide reads a side file.
func ReadSide(path string) (*Side, error) {
	top, err := lvl.ReadFile(path)
	if err != nil {
		return nil, err
	}
	s := &Side{Path: path, Units: map[string]*Class{}, Weapons: map[string]*Class{}, Layers: map[uint32]bool{}}
	var look func(chunks []lvl.Chunk, layer *uint32) error
	look = func(chunks []lvl.Chunk, layer *uint32) error {
		for _, c := range chunks {
			if c.Tag == "lvl_" {
				name, inside := c.Layer()
				s.Layers[name] = true
				kids, err := lvl.Chunks(inside)
				if err == nil {
					err = look(kids, &name)
				}
				if err != nil {
					return err
				}
				continue
			}
			kind := kinds[c.Tag]
			if kind == "" {
				continue
			}
			class := Read(c)
			all := s.Weapons
			if kind == "unit" {
				all = s.Units
			}
			key := strings.ToLower(class.Name)
			if all[key] == nil {
				all[key] = class
			}
			if layer == nil {
				all[key].Loose = true
			} else {
				all[key].In[*layer] = true
			}
		}
		return nil
	}
	if err := look(top, nil); err != nil {
		return nil, fmt.Errorf("%s: %w", path, err)
	}
	return s, nil
}

// Read is the class in a chunk.
func Read(c lvl.Chunk) *Class {
	class := &Class{Kind: kinds[c.Tag], In: map[uint32]bool{}}
	for _, k := range lvl.Whole(c.Body) {
		switch k.Tag {
		case "TYPE":
			class.Name = lvl.Text(k.Body)
		case "BASE":
			class.Parent = strings.ToLower(lvl.Text(k.Body))
		case "PROP":
			class.Props = append(class.Props, Prop{lvl.U32(k.Body, 0), lvl.Text(k.Body[4:])})
		}
	}
	return class
}

// Chain is a class and what it is made from, in order.
func Chain(name string, all map[string]*Class) (out []*Class) {
	seen := map[string]bool{}
	for all[name] != nil && !seen[name] {
		seen[name] = true
		out = append(out, all[name])
		name = all[name].Parent
	}
	return out
}

// Value is what a class says for a property, or its nearest parent that does ("" when nobody does).
func Value(key, name string, all map[string]*Class) string {
	k := lvl.FNV(key)
	for _, c := range Chain(name, all) {
		for i := len(c.Props) - 1; i >= 0; i-- {
			if c.Props[i].Key == k {
				return c.Props[i].Value
			}
		}
	}
	return ""
}

// Set is a value to give a class.
type Set struct{ Key, Value string }

// Make is the chunk of a new class: its parent, its name, and the values that differ, in order. (A key can come twice: NEXTCHARGE,
// WEAPONSECTION.)
func Make(kind, name, parent string, values []Set) []byte {
	body := append(lvl.Make("BASE", lvl.Z(parent)), lvl.Make("TYPE", lvl.Z(name))...)
	for _, v := range values {
		body = append(body, lvl.Make("PROP", lvl.Num(lvl.FNV(v.Key)), lvl.Z(v.Value))...)
	}
	return lvl.Make(tag(kind), body)
}

// WeaponKey is the text key that the game looks up for a weapon's name: "weapons." and the class name with its first two underscores as
// dots (rep_weap_inf_rifle is weapons.rep.weap.inf_rifle; BattlefrontII.exe 0x67a3ba).
func WeaponKey(name string) string { return "weapons." + strings.Replace(name, "_", ".", 2) }

// UnitKey is the text key of a unit's name: cis_inf_officer is entity.cis.inf_officer.
func UnitKey(name string) string { return "entity." + strings.Replace(name, "_", ".", 1) }

// Labels is chunks that give the game these texts, in every language it has. (Text that is read later only adds keys.)
func Labels(texts []lvl.Text1, game lvl.Texts) (out []byte) {
	if len(texts) == 0 {
		return nil
	}
	var entries [][]byte
	for _, t := range texts {
		entries = append(entries, lvl.Entry(t.Key, t.Text))
	}
	for _, l := range game {
		out = append(out, lvl.Locl(l.Language, entries)...)
	}
	return out
}

var odfLine = regexp.MustCompile(`(?m)^\s*(\w+)\s*=`)

// PropertyNames is the names behind the numbers of properties, from the Mod Tools' ODF files.
func PropertyNames(modtools string) map[uint32]string {
	names := map[uint32]string{}
	filepath.WalkDir(filepath.Join(modtools, "assets"), func(p string, d os.DirEntry, err error) error {
		if err == nil && !d.IsDir() && strings.EqualFold(filepath.Ext(p), ".odf") {
			b, _ := os.ReadFile(p)
			for _, m := range odfLine.FindAllSubmatch(b, -1) {
				names[lvl.FNV(string(m[1]))] = string(m[1])
			}
		}
		return nil
	})
	return names
}

// Show writes a class of a side file with its parents and their values.
func (s *Side) Show(name string, names map[uint32]string) (string, error) {
	name = strings.ToLower(name)
	all := s.Units
	if all[name] == nil {
		all = s.Weapons
	}
	if all[name] == nil {
		return "", fmt.Errorf("no unit, weapon, ordnance or explosion class %s in %s", name, s.Path)
	}
	var b strings.Builder
	for _, c := range Chain(name, all) {
		from := c.Parent
		if from == "" {
			from = "-"
		}
		fmt.Fprintf(&b, "%s %s  (made from %s)\n", c.Kind, strings.ToLower(c.Name), from)
		for _, p := range c.Props {
			n := names[p.Key]
			if n == "" {
				n = fmt.Sprintf("%08x", p.Key)
			}
			fmt.Fprintf(&b, "    %-28s %s\n", n, p.Value)
		}
	}
	return b.String(), nil
}

// Carried says whether a class of this file is there once these layers are read. (It is for a class that the file does not have at all:
// something else brings that one.)
func (s *Side) Carried(name string, layers map[string]bool) bool {
	found := false
	for _, c := range []*Class{s.Units[name], s.Weapons[name]} {
		if c == nil {
			continue
		}
		found = true
		if c.Loose { // (it comes with every layer)
			return true
		}
		for l := range layers {
			if c.In[lvl.FNV(l)] {
				return true
			}
		}
	}
	return !found
}
