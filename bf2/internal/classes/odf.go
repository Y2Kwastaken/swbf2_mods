package classes

import (
	"fmt"
	"regexp"
	"strings"

	"bf2/internal/lvl"
)

// Classes as text, like the Mod Tools' .odf files: what it is, what it is made from, and its values in order.
//
//	[WeaponClass]
//	ClassParent = "com_weap_sword_b"
//
//	[Properties]
//	GeometryName = "com_weap_inf_darksaber"
//
// The name is the file's. (Not made with the Mod Tools' OdfMunge: that wants every model and texture named in it to be there.)

var sections = map[string]string{"gameobjectclass": "unit", "weaponclass": "weapon", "ordnanceclass": "ordnance", "explosionclass": "explosion"}

var (
	odfSection = regexp.MustCompile(`^\[(\w+)\]$`)
	odfValue   = regexp.MustCompile(`^(\w+)\s*=\s*(?:"([^"]*)"|(.*?))$`)
)

// ODF is the text of a class. names are the names of properties by their number; skip is the numbers that need none.
func (c *Class) ODF(names map[uint32]string, skip []uint32) (string, error) {
	section := map[string]string{"unit": "GameObjectClass", "weapon": "WeaponClass", "ordnance": "OrdnanceClass", "explosion": "ExplosionClass"}[c.Kind]
	var b strings.Builder
	fmt.Fprintf(&b, "[%s]\nClassParent = \"%s\"\n\n[Properties]\n", section, c.Parent)
next:
	for _, p := range c.Props {
		for _, s := range skip {
			if s == p.Key {
				continue next
			}
		}
		if names[p.Key] == "" {
			return "", fmt.Errorf("%s: no name is known for property %08x (%q)", c.Name, p.Key, p.Value)
		}
		fmt.Fprintf(&b, "%s = \"%s\"\n", names[p.Key], p.Value)
	}
	return b.String(), nil
}

// ReadODF reads such a text.
func ReadODF(name, text string) (*Class, error) {
	c := &Class{Name: name, In: map[uint32]bool{}}
	for i, l := range strings.Split(strings.ReplaceAll(text, "\r", ""), "\n") {
		l = strings.TrimSpace(l)
		if l == "" || strings.HasPrefix(l, "//") {
			continue
		}
		if s := odfSection.FindStringSubmatch(l); s != nil {
			if k := sections[strings.ToLower(s[1])]; k != "" {
				c.Kind = k
			} else if !strings.EqualFold(s[1], "Properties") && !strings.EqualFold(s[1], "InstanceProperties") {
				return nil, fmt.Errorf("%s.odf:%d: no such section: %s", name, i+1, l)
			}
			continue
		}
		v := odfValue.FindStringSubmatch(l)
		if v == nil {
			return nil, fmt.Errorf("%s.odf:%d: not `Name = \"value\"`: %s", name, i+1, l)
		}
		value := v[2] + strings.TrimSpace(v[3])
		if strings.EqualFold(v[1], "ClassParent") || strings.EqualFold(v[1], "ClassLabel") {
			c.Parent = strings.ToLower(value)
			continue
		}
		c.Props = append(c.Props, Prop{lvl.FNV(v[1]), value})
	}
	if c.Kind == "" || c.Parent == "" {
		return nil, fmt.Errorf("%s.odf: it needs a section such as [WeaponClass] with a ClassParent", name)
	}
	return c, nil
}

// Chunk is the class as the game reads it.
func (c *Class) Chunk() []byte {
	body := append(lvl.Make("BASE", lvl.Z(c.Parent)), lvl.Make("TYPE", lvl.Z(c.Name))...)
	for _, p := range c.Props {
		body = append(body, lvl.Make("PROP", lvl.Num(p.Key), lvl.Z(p.Value))...)
	}
	return lvl.Make(tag(c.Kind), body)
}
