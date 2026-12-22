// Package assets copies files of another mod into an addon, with only what the addon's missions read.
//
//   - Layers (modes of a map, vehicles of a side) that no mission names are left out.
//   - Textures hold the same picture up to three times: compressed, and again in larger formats for graphics cards from before 2000 that
//     cannot read that. Only the first stays, as in many textures of the game itself.
//   - Vehicle spots of a map can name other vehicles than in the original (Addon.replaceVehicle).
//   - The sun of a map can be made a directional light (Addon.directionalSun).
//   - Textures that every layer of a file repeats are stored once.
package assets

import (
	"bytes"
	"errors"
	"fmt"
	"math"
	"sort"
	"strings"

	"bf2/internal/lvl"
)

// Vehicle is a vehicle spot's side ("Rep") and vehicle, in lower case.
type Vehicle struct{ Side, Name string }

// Changes says what to change in a copied file.
type Changes struct {
	Layers   []string           // only these layers; nil: every layer
	Vehicles map[Vehicle]string // other vehicles for a map's spots
	Sun      []float32          // the rotation (w, x, y, z) of a directional sun
}

func compressed(format string) bool { return format == "DXT1" || format == "DXT3" || format == "DXT5" }

// Texture is the body of a tex_ chunk without the copies after the first compressed one, under another name if one is given.
func Texture(body []byte, name string) ([]byte, error) {
	parts, err := lvl.Chunks(body)
	if err != nil {
		return nil, err
	}
	var formats []string
	for _, p := range parts {
		if p.Tag == "FMT_" {
			info := lvl.Get(p.Body, "INFO")
			if len(info) < 4 {
				return nil, errors.New("a texture without a format")
			}
			formats = append(formats, string(info[:4]))
		}
	}
	keep := len(formats)
	for i, f := range formats {
		if compressed(f) {
			keep = i + 1
			break
		}
	}
	var out []byte
	n := 0
	for _, p := range parts {
		b := p.Body
		switch p.Tag {
		case "NAME":
			if name != "" {
				b = lvl.Z(name)
			}
		case "INFO":
			b = append(lvl.Num(uint32(keep)), strings.Join(formats[:keep], "")...)
			b = append(b, p.Body[4+4*len(formats):]...)
		case "FMT_":
			if n++; n > keep {
				continue
			}
		}
		out = append(out, lvl.Make(p.Tag, b)...)
	}
	return out, nil
}

// world is the body of a wrld chunk where vehicle spots name other vehicles.
func world(body []byte, vehicles map[Vehicle]string) ([]byte, error) {
	spots := map[uint32]string{}
	for v := range vehicles {
		for _, a := range []string{"ATK", "DEF"} {
			spots[lvl.FNV("Class"+v.Side+a)] = v.Side
		}
	}
	parts, err := lvl.Chunks(body)
	if err != nil {
		return nil, err
	}
	var out []byte
	for _, p := range parts {
		b := p.Body
		if p.Tag == "inst" {
			props, err := lvl.Chunks(b)
			if err != nil {
				return nil, err
			}
			b = nil
			for _, q := range props {
				v := q.Body
				if q.Tag == "PROP" {
					if side, ok := spots[lvl.U32(v, 0)]; ok {
						if other := vehicles[Vehicle{side, strings.ToLower(lvl.Text(v[4:]))}]; other != "" {
							v = append(bytes.Clone(v[:4]), lvl.Z(other)...)
						}
					}
				}
				b = append(b, lvl.Make(q.Tag, v)...)
			}
		}
		out = append(out, lvl.Make(p.Tag, b)...)
	}
	return out, nil
}

// A value in a lght chunk is: the number of the property, how many, the floats (or texts), then the size of a table of texts, and the table.

func valueText(p []byte) string {
	at := 9 + 4*int(p[4])
	if at > len(p) {
		return ""
	}
	return strings.ToLower(lvl.Text(p[at:]))
}

func setFloats(p []byte, floats []float32) []byte {
	out := bytes.Clone(p[:5])
	for _, f := range floats {
		out = append(out, lvl.Num(math.Float32bits(f))...)
	}
	return append(out, p[5+4*len(floats):]...)
}

// directional is the body of a lght chunk where the global lights are directional ones, turned to a rotation, and how many changed.
func directional(body []byte, rotation []float32) ([]byte, int, error) {
	parts, err := lvl.Chunks(body)
	if err != nil {
		return nil, 0, err
	}
	global := map[string]bool{}
	for i, p := range parts {
		if i == 0 || p.Tag != "SCOP" || lvl.U32(parts[i-1].Body, 0) != lvl.FNV("GlobalLights") {
			continue
		}
		for _, v := range lvl.Whole(p.Body) {
			if k := lvl.U32(v.Body, 0); (k == lvl.FNV("Light1") || k == lvl.FNV("Light2")) && valueText(v.Body) != "" {
				global[valueText(v.Body)] = true
			}
		}
	}
	var out []byte
	changed := 0
	for i, p := range parts {
		b := p.Body
		if i > 0 && p.Tag == "SCOP" && global[valueText(parts[i-1].Body)] {
			inside, err := lvl.Chunks(b)
			if err != nil {
				return nil, 0, err
			}
			kind, turn := -1, -1
			for n, v := range inside {
				switch k := lvl.U32(v.Body, 0); {
				case k == lvl.FNV("Type") && kind < 0:
					kind = n
				case k == lvl.FNV("Rotation") && turn < 0:
					turn = n
				}
			}
			if kind >= 0 && turn >= 0 && math.Float32frombits(lvl.U32(inside[kind].Body, 5)) != 1 {
				inside[kind].Body = setFloats(inside[kind].Body, []float32{1})
				inside[turn].Body = setFloats(inside[turn].Body, rotation)
				b = nil
				for _, v := range inside {
					b = append(b, lvl.Make(v.Tag, v.Body)...)
				}
				changed++
			}
		}
		out = append(out, lvl.Make(p.Tag, b)...)
	}
	return out, changed, nil
}

func (c Changes) chunk(p lvl.Chunk) ([]byte, error) {
	b, err := p.Body, error(nil)
	switch {
	case p.Tag == "tex_":
		b, err = Texture(b, "")
	case p.Tag == "wrld" && len(c.Vehicles) > 0:
		b, err = world(b, c.Vehicles)
	}
	return lvl.Make(p.Tag, b), err
}

type layer struct {
	at    int // its place among the chunks that are in no layer
	name  uint32
	parts [][]byte
}

// Trim is a file with these changes. source is its name, for the errors.
func Trim(source string, file []byte, c Changes) ([]byte, error) {
	fail := func(err error) ([]byte, error) { return nil, fmt.Errorf("%s: %w", source, err) }
	top, err := lvl.File(file)
	if err != nil {
		return fail(err)
	}
	wanted := map[uint32]string{}
	for _, l := range c.Layers {
		wanted[lvl.FNV(l)] = l
	}
	var base [][]byte
	var layers []layer
	turned := 0
	for _, p := range top {
		if p.Tag != "lvl_" {
			if p.Tag == "lght" && c.Sun != nil {
				b, n, err := directional(p.Body, c.Sun)
				if err != nil {
					return fail(err)
				}
				p.Body, turned = b, turned+n
			}
			b, err := c.chunk(p)
			if err != nil {
				return fail(err)
			}
			base = append(base, b)
			continue
		}
		name, inside := p.Layer()
		if c.Layers != nil && wanted[name] == "" {
			continue
		}
		l := layer{at: len(base), name: name}
		kids, err := lvl.Chunks(inside)
		if err != nil {
			return fail(err)
		}
		for _, k := range kids {
			b, err := c.chunk(k)
			if err != nil {
				return fail(err)
			}
			l.parts = append(l.parts, b)
		}
		layers = append(layers, l)
	}
	if c.Sun != nil && turned == 0 {
		return fail(errors.New("no global light to make directional"))
	}
	for _, l := range layers {
		delete(wanted, l.name)
	}
	if len(wanted) > 0 {
		var missing []string
		for _, n := range wanted {
			missing = append(missing, n)
		}
		sort.Strings(missing)
		return fail(errors.New("no " + strings.Join(missing, ", ")))
	}
	out := shareTextures(layers)
	var file2 []byte
	for i := 0; i <= len(base); i++ {
		for _, l := range layers {
			if l.at == i {
				for _, s := range out { // (before the first layer)
					file2 = append(file2, s...)
				}
				out = nil
				file2 = append(file2, lvl.MakeLayer(l.name, bytes.Join(l.parts, nil))...)
			}
		}
		if i < len(base) {
			file2 = append(file2, base[i]...)
		}
	}
	return lvl.Make("ucfb", file2), nil
}

// shareTextures takes the textures that every layer has out of the layers, and gives them back. (Only textures: they need nothing else to
// be there first.)
func shareTextures(layers []layer) (shared [][]byte) {
	if len(layers) < 2 {
		return nil
	}
	count := map[string]int{}
	for _, l := range layers {
		seen := map[string]bool{}
		for _, p := range l.parts {
			if string(p[:4]) == "tex_" && !seen[string(p)] {
				seen[string(p)] = true
				count[string(p)]++
			}
		}
	}
	done := map[string]bool{}
	for i := range layers {
		var rest [][]byte
		for _, p := range layers[i].parts {
			if string(p[:4]) != "tex_" || count[string(p)] != len(layers) {
				rest = append(rest, p)
			} else if !done[string(p)] {
				done[string(p)] = true
				shared = append(shared, p)
			}
		}
		layers[i].parts = rest
	}
	return shared
}

// LoadingScreen is the one picture of a file, under the name that the loading screen shows.
func LoadingScreen(source string, file []byte) ([]byte, error) {
	top, err := lvl.File(file)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", source, err)
	}
	var found []byte
	lvl.Walk(top, func(c lvl.Chunk) {
		if c.Tag == "tex_" && found == nil && err == nil {
			found, err = Texture(c.Body, "loadscreen")
		}
	})
	if err != nil || found == nil {
		return nil, fmt.Errorf("no picture in %s (%v)", source, err)
	}
	return lvl.Make("ucfb", lvl.Make("tex_", found)), nil
}
