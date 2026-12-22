package classes

import (
	"fmt"
	"io"
	"regexp"
	"strings"

	"bf2/internal/lvl"
)

// Gun is a gun that a ScriptMod asks for: a copy of a gun of the game, or of BFX, with a few values changed.
type Gun struct {
	Name, File, Parent, Label string
	Weapon, Ordnance          []Set // sorted by key
	Give                      []Give
}

// Give is a unit that gets the gun, and the place it has it in.
type Give struct {
	Unit string
	Slot int
}

const maxName = 31 // the game keeps 32 bytes of a name

var className = regexp.MustCompile(`^[A-Za-z0-9_]+$`)

// GunFile makes the file of a gun. It stops when the units that get the gun do not carry its parent, or when a name is taken. mod is the id
// that the name has to start with, side the file the parent is in.
func GunFile(g Gun, mod string, side *Side, game lvl.Texts, notes io.Writer) ([]byte, error) {
	fail := func(format string, a ...any) ([]byte, error) {
		return nil, fmt.Errorf(g.Name+": "+format, a...)
	}
	parent, lower, shotName := strings.ToLower(g.Parent), strings.ToLower(g.Name), g.Name+"_ord"
	all := side.Weapons
	if !className.MatchString(g.Name) || len(shotName) > maxName {
		return fail("a class name has letters, digits and _, at most %d (its ordnance gets _ord)", maxName-4)
	}
	if !strings.HasPrefix(g.Name, mod+"_") {
		return fail("the name does not start with the mod's name")
	}
	if all[lower] != nil || all[lower+"_ord"] != nil {
		return fail("the name is taken in %s, the game would skip it", g.File)
	}
	if all[parent] == nil || all[parent].Kind != "weapon" {
		return fail("its parent %s is no weapon of %s", g.Parent, g.File)
	}
	shot := strings.ToLower(Value("OrdnanceName", parent, all))
	if shot != "" && all[shot] == nil {
		return fail("the parent's ordnance %s is not in %s", shot, g.File)
	}
	if len(g.Give) == 0 {
		return fail("no unit gets this gun")
	}
	// the units have to carry the parent and its shot, or the game cannot make the copy
	for _, u := range g.Give {
		layer := lvl.FNV(u.Unit)
		if !side.Layers[layer] {
			return fail("%s is no unit of %s", u.Unit, g.File)
		}
		for _, c := range append(Chain(parent, all), Chain(shot, all)...) {
			if !c.Loose && !c.In[layer] {
				return fail("%s does not carry %s (needed for the copy of %s), the game would crash", u.Unit, strings.ToLower(c.Name), g.Parent)
			}
		}
	}
	var body []byte
	var values []Set
	for _, k := range []string{"GeometryName", "HighResGeometry"} { // (said again on a copy)
		if v := Value(k, parent, all); v != "" {
			values = append(values, Set{k, v})
		}
	}
	if len(g.Ordnance) > 0 { // a shot of its own, a copy of the parent's
		if shot == "" {
			return fail("the parent has no ordnance to change")
		}
		noteUnknown(notes, "ordnance", g.Name, g.Ordnance, all)
		body = Make("ordnance", shotName, shot, g.Ordnance)
		values = append(values, Set{"OrdnanceName", shotName})
	}
next:
	for _, w := range g.Weapon {
		for i := range values {
			if values[i].Key == w.Key {
				values[i].Value = w.Value
				continue next
			}
		}
		values = append(values, w)
	}
	noteUnknown(notes, "weapon", g.Name, g.Weapon, all)
	body = append(body, Make("weapon", g.Name, parent, values)...)
	var labels []byte
	if g.Label != "" {
		labels = Labels([]lvl.Text1{{Key: WeaponKey(g.Name), Text: g.Label}}, game)
	}
	return lvl.Make("ucfb", labels, body), nil
}

func noteUnknown(w io.Writer, kind, name string, values []Set, all map[string]*Class) {
	known := map[uint32]bool{}
	for _, c := range all {
		if c.Kind == kind {
			for _, p := range c.Props {
				known[p.Key] = true
			}
		}
	}
	for _, v := range values {
		if !known[lvl.FNV(v.Key)] {
			fmt.Fprintf(w, "== note: %s: no %s of the side file sets %s, check the spelling\n", name, kind, v.Key)
		}
	}
}
