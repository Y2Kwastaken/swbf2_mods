// Package assets copies files of another mod into an addon, with only what the addon's missions read.
//
//   - Layers (modes of a map, vehicles of a side) that no mission names are left out.
//   - Textures hold the same picture up to three times: compressed, and again in larger formats for graphics cards from before 2000 that
//     cannot read that. Only the first stays, as in many textures of the game itself.
//   - Vehicle spots of a map can name other vehicles than in the original (Addon.replaceVehicle).
//   - Objects of a map can stand in another place (Addon.moveObject).
//   - Terrain without a detail texture gets the game's plain one by name, or the ground can turn black (see terrain).
//   - Spots for plants of a layer that the map does not define are cleared, or the game crashes there after another map (see terrain).
//   - Textures that every layer of a file repeats are stored once.
package assets

import (
	"bytes"
	"encoding/binary"
	"errors"
	"fmt"
	"math"
	"slices"
	"sort"
	"strings"

	"bf2/internal/lvl"
)

// Vehicle is a vehicle spot's side ("Rep") and vehicle, in lower case.
type Vehicle struct{ Side, Name string }

// Place is where an object stands: x, y, z. The way it faces stays.
type Place [3]float32

// Changes says what to change in a copied file.
type Changes struct {
	Layers   []string           // only these layers; nil: every layer
	Vehicles map[Vehicle]string // other vehicles for a map's spots
	Moved    map[string]Place   // other places for a map's objects, by their names in lower case

	found  map[string]bool // the objects of Moved that the file has
	plants byte            // the layers of plants that the file defines, a bit for each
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

// moved is the INFO of an object (its class, name and matrix) in its new place, if it has one.
func moved(info []byte, places map[string]Place, found map[string]bool) ([]byte, error) {
	parts, err := lvl.Chunks(info)
	if err != nil {
		return nil, err
	}
	var out []byte
	var to *Place
	for _, p := range parts {
		b := p.Body
		if p.Tag == "NAME" {
			name := strings.ToLower(lvl.Text(b))
			if place, ok := places[name]; ok {
				to, found[name] = &place, true
			}
		}
		if p.Tag == "XFRM" && to != nil && len(b) == 48 {
			b = bytes.Clone(b)
			for i, v := range to {
				binary.LittleEndian.PutUint32(b[36+4*i:], math.Float32bits(v))
			}
		}
		out = append(out, lvl.Make(p.Tag, b)...)
	}
	return out, nil
}

// world is the body of a wrld chunk where vehicle spots name other vehicles, and objects stand in other places.
func world(body []byte, vehicles map[Vehicle]string, places map[string]Place, found map[string]bool) ([]byte, error) {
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
				if q.Tag == "INFO" && len(places) > 0 {
					if v, err = moved(v, places, found); err != nil {
						return nil, err
					}
				}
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

// plainDetail is the detail texture that the game itself falls back on. It is in core.lvl, so it is there in every match.
const plainDetail = "null_detailmap"

// terrain is the body of a tern chunk that names a detail texture. When a map names none, the game takes its plain one by the address it
// noted while it loaded the last map with terrain, and that map's memory is gone by then: the first such map of a session looks right, and
// later ones have pure black ground. A name is looked up again for every map.
//
// It also marks no spots for layers of plants that the map does not have. The game keeps one pointer for each of the four layers and does not
// clear it between maps (62bd10 in the program): such a spot draws a model of an earlier map, whose memory is gone too, and the game crashes
// (Galidraan after Nal Hutta).
func terrain(body []byte, plants byte) ([]byte, error) {
	parts, err := lvl.Chunks(body)
	if err != nil {
		return nil, err
	}
	var out []byte
	for _, p := range parts {
		b := p.Body
		if p.Tag == "DTLX" && lvl.Text(b) == "" {
			b = lvl.Z(plainDetail)
		}
		if p.Tag == "FOLG" && len(b) > 4 { // the size, then four bits a spot
			b = bytes.Clone(b)
			for i := range b[4:] {
				b[4+i] &= plants | plants<<4
			}
		}
		out = append(out, lvl.Make(p.Tag, b)...)
	}
	return out, nil
}

// plantLayers has a bit for each layer of plants that these chunks define.
func plantLayers(chunks []lvl.Chunk) (bits byte, err error) {
	for _, p := range chunks {
		if p.Tag != "prp_" {
			continue
		}
		parts, err := lvl.Chunks(p.Body)
		if err != nil {
			return 0, err
		}
		for _, q := range parts { // DATA: the name's number, how many values, the values
			if q.Tag == "DATA" && len(q.Body) >= 9 && lvl.U32(q.Body, 0) == lvl.FNV("Layer") {
				if n := math.Float32frombits(lvl.U32(q.Body, 5)); n >= 0 && n < 4 {
					bits |= 1 << int(n)
				}
			}
		}
	}
	return bits, nil
}

func (c Changes) chunk(p lvl.Chunk) ([]byte, error) {
	b, err := p.Body, error(nil)
	switch {
	case p.Tag == "tex_":
		b, err = Texture(b, "")
	case p.Tag == "wrld" && len(c.Vehicles)+len(c.Moved) > 0:
		b, err = world(b, c.Vehicles, c.Moved, c.found)
	case p.Tag == "tern":
		b, err = terrain(b, c.plants)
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
	c.found = map[string]bool{}
	wanted := map[uint32]string{}
	for _, l := range c.Layers {
		wanted[lvl.FNV(l)] = l
	}
	loaded := slices.Clone(top)
	for _, p := range top {
		if p.Tag == "lvl_" {
			if name, inside := p.Layer(); c.Layers == nil || wanted[name] != "" {
				kids, err := lvl.Chunks(inside)
				if err != nil {
					return fail(err)
				}
				loaded = append(loaded, kids...)
			}
		}
	}
	if c.plants, err = plantLayers(loaded); err != nil {
		return fail(err)
	}
	var base [][]byte
	var layers []layer
	for _, p := range top {
		if p.Tag != "lvl_" {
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
	for _, l := range layers {
		delete(wanted, l.name)
	}
	var missing []string
	for _, n := range wanted {
		missing = append(missing, n)
	}
	for n := range c.Moved {
		if !c.found[n] {
			missing = append(missing, "object "+n)
		}
	}
	if len(missing) > 0 {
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
