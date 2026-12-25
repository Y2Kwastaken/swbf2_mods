package bake

import (
	"bytes"
	"fmt"
	"maps"
	"math"
	"slices"
	"strings"

	"bf2/internal/lvl"
)

// change is a terrain (the body of its chunk) with these changes.
func (t Terrain) change(b []byte) (out []byte, err error) {
	unused := maps.Clone(t.Textures)
	for _, c := range kids(b) {
		switch {
		case c.Tag == "DTLX" && t.Detail != "":
			c.Body = lvl.Z(t.Detail)
		case c.Tag == "LTEX" && len(t.Textures) > 0:
			var names []byte
			for _, n := range bytes.Split(bytes.TrimSuffix(c.Body, []byte{0}), []byte{0}) {
				name := string(n)
				if other := t.Textures[strings.ToLower(name)]; other != "" {
					delete(unused, strings.ToLower(name))
					name = other
				}
				names = append(names, lvl.Z(name)...)
			}
			c.Body = names
		case c.Tag == "LUMI" && t.Least > 0: // how bright soldiers and vehicles are above it
			c.Body = bytes.Clone(c.Body)
			for i, v := range c.Body {
				c.Body[i] = t.lift(float64(v))
			}
		case c.Tag == "PCHS" && (t.Least > 0 || t.Gray > 0):
			var all []byte
			for _, p := range kids(c.Body) {
				if p.Tag == "PTCH" {
					if p.Body, err = t.points(p.Body); err != nil {
						return nil, err
					}
				}
				all = append(all, lvl.Make(p.Tag, p.Body)...)
			}
			c.Body = all
		}
		out = append(out, lvl.Make(c.Tag, c.Body)...)
	}
	if len(unused) > 0 {
		return nil, fmt.Errorf("the terrain has no texture %s", strings.Join(slices.Sorted(maps.Keys(unused)), ", "))
	}
	return out, nil
}

func (t Terrain) lift(v float64) byte { return byte(math.Round(255*t.Least + v*(1-t.Least))) }

// points changes the light of a patch. It has its points twice, in full and packed. Both have a color (0x100): three bytes and a last one, which is something else.
func (t Terrain) points(b []byte) (out []byte, err error) {
	for _, c := range kids(b) {
		if c.Tag == "VBUF" && len(c.Body) >= 12 && lvl.U32(c.Body, 8)&0x100 != 0 {
			n, size, flags := int(lvl.U32(c.Body, 0)), int(lvl.U32(c.Body, 4)), lvl.U32(c.Body, 8)
			at := map[uint32]int{0x122: 24, 0x5122: 12}[flags]
			if at == 0 || at+4 > size || len(c.Body) < 12+n*size {
				return nil, fmt.Errorf("points of the terrain in a form that is not known: %#x, %d bytes", flags, size)
			}
			c.Body = bytes.Clone(c.Body)
			for i := range n {
				p := c.Body[12+i*size+at:][:3]
				middle := (float64(p[0]) + float64(p[1]) + float64(p[2])) / 3
				for k, v := range p {
					p[k] = t.lift(float64(v) + (middle-float64(v))*t.Gray)
				}
			}
		}
		out = append(out, lvl.Make(c.Tag, c.Body)...)
	}
	return out, nil
}

// swap gives textures the picture of another one (Look.Swap).
func (l *Look) swap(top []lvl.Chunk) error {
	bodies := map[string][]byte{}
	for _, c := range top {
		if c.Tag == "tex_" {
			bodies[name(c.Body, "NAME")] = c.Body
		}
	}
	for from, to := range l.Swap {
		found := false
		for i, c := range top {
			if c.Tag != "tex_" || name(c.Body, "NAME") != strings.ToLower(from) {
				continue
			}
			found = true
			var b []byte
			for _, p := range kids(bodies[strings.ToLower(to)]) {
				if p.Tag == "NAME" {
					p.Body = lvl.Get(c.Body, "NAME")
				}
				b = append(b, lvl.Make(p.Tag, p.Body)...)
			}
			top[i].Body = b
		}
		if !found {
			return fmt.Errorf("the map has no texture %s to swap", from)
		}
	}
	return nil
}

// haze changes the color of the fog in a sky (the body of its chunk).
func (l *Look) haze(b []byte) (out []byte) {
	if l.Fog == (v3{}) {
		return b
	}
	for _, p := range kids(b) {
		switch {
		case p.Tag == "SCOP":
			p.Body = l.haze(p.Body)
		case p.Tag == "DATA" && lvl.U32(p.Body, 0) == lvl.FNV("FogColor") && p.Body[4] >= 3:
			p.Body = slices.Concat(p.Body[:5], floats(l.Fog[:]...), p.Body[17:])
		}
		out = append(out, lvl.Make(p.Tag, p.Body)...)
	}
	return out
}
