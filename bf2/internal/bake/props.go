package bake

import (
	"bytes"
	"fmt"
	"image"
	"image/draw"
	_ "image/png"
	"maps"
	"math"
	"os"
	"path/filepath"
	"slices"
	"strings"

	"bf2/internal/lvl"
)

// textures are the game's textures that the look names and the map does not have.
func (l *Look) textures(top []lvl.Chunk, game string) (out []lvl.Chunk, err error) {
	need := map[string]bool{}
	for _, n := range slices.Concat(l.Add, slices.Collect(maps.Values(l.Swap)), []string{l.Terrain.Detail}, slices.Collect(maps.Values(l.Terrain.Textures))) {
		if n != "" {
			need[strings.ToLower(n)] = true
		}
	}
	for _, p := range l.Textures {
		for _, n := range []string{p.Wall, p.Floor, l.Street.Wall} {
			if n != "" {
				need[strings.ToLower(n)] = true
			}
		}
	}
	for _, c := range top {
		if c.Tag == "tex_" {
			delete(need, name(c.Body, "NAME"))
		}
	}
	for _, f := range l.From {
		file, err := lvl.ReadFile(filepath.Join(game, filepath.FromSlash(f)))
		if err != nil {
			return nil, err
		}
		lvl.Walk(file, func(c lvl.Chunk) {
			if n := name(c.Body, "NAME"); c.Tag == "tex_" && need[n] {
				delete(need, n)
				out = append(out, c)
			}
		})
	}
	if len(need) > 0 {
		return nil, fmt.Errorf("no texture %s in %s", strings.Join(slices.Sorted(maps.Keys(need)), ", "), strings.Join(l.From, ", "))
	}
	return out, nil
}

// props are the classes to borrow, with their models, collision, effects and textures, in the order that the game's file has them.
func (l *Look) props(game, folder string) (out []lvl.Chunk, err error) {
	if len(l.Props.Classes) == 0 {
		return nil, nil
	}
	file, err := lvl.ReadFile(filepath.Join(game, filepath.FromSlash(l.Props.From)))
	if err != nil {
		return nil, err
	}
	classes, textures, effects := map[string]bool{}, map[string]bool{}, map[uint32]bool{}
	for _, c := range l.Props.Classes {
		classes[strings.ToLower(c)] = true
	}
	missing := maps.Clone(classes)
	for _, c := range file {
		switch {
		case c.Tag == "entc" && classes[name(c.Body, "TYPE")]:
			delete(missing, name(c.Body, "TYPE"))
			for _, p := range kids(c.Body) {
				if p.Tag != "PROP" {
					continue
				}
				switch v := lvl.Text(p.Body[4:]); lvl.U32(p.Body, 0) {
				case lvl.FNV("AttachEffect"):
					effects[lvl.FNV(v)] = true
				case lvl.FNV("ClothTexture"), lvl.FNV("Texture"), lvl.FNV("ClothingTexture"):
					textures[strings.ToLower(v)] = true
				}
			}
		case c.Tag == "modl" && classes[name(c.Body, "NAME")]:
			for _, s := range kids(c.Body) {
				if s.Tag == "segm" {
					for _, t := range kids(s.Body) {
						if t.Tag == "TNAM" {
							textures[strings.ToLower(lvl.Text(t.Body[4:]))] = true
						}
					}
				}
			}
		}
	}
	if len(missing) > 0 {
		return nil, fmt.Errorf("no %s in %s", strings.Join(slices.Sorted(maps.Keys(missing)), ", "), l.Props.From)
	}
	for n := range l.Props.Pictures {
		textures[strings.ToLower(n)] = true
	}
	var known [][]byte // the names of the textures in the file, to find those of an effect
	for _, c := range file {
		if c.Tag == "tex_" {
			known = append(known, lvl.Z(lvl.Text(lvl.Get(c.Body, "NAME"))))
		}
	}
	effect := func(c lvl.Chunk) bool {
		n := lvl.Get(c.Body, "NAME")
		return c.Tag == "fx__" && (len(n) >= 4 && effects[lvl.U32(n, 0)] || effects[lvl.FNV(lvl.Text(n))])
	}
	for _, c := range file {
		if effect(c) {
			for _, n := range known {
				if bytes.Contains(bytes.ToLower(c.Body), bytes.ToLower(n)) {
					textures[strings.ToLower(lvl.Text(n))] = true
				}
			}
		}
	}
	var skeleton lvl.Chunk
	for _, c := range file {
		n := name(c.Body, "NAME")
		ok := false
		switch c.Tag {
		case "skel":
			skeleton = c
		case "tex_":
			ok = textures[n]
			if p := l.Props.Pictures[n]; ok && p != "" {
				if c.Body, err = picture(n, filepath.Join(folder, p)); err != nil {
					return nil, err
				}
			}
		case "modl":
			if ok = classes[n]; ok {
				out = append(out, skeleton) // (a model's skeleton is the one before it)
				if c.Body, err = l.apart(c.Body); err != nil {
					return nil, err
				}
			}
		case "gmod", "coll":
			ok = classes[n]
		case "prim":
			ok = classes[name(c.Body, "INFO")]
		case "fx__":
			ok = effect(c)
		case "entc":
			if ok = classes[name(c.Body, "TYPE")]; ok {
				c.Body = without(c.Body, "SoundProperty") // (the sound banks of the place it is from are not there)
			}
		}
		if ok {
			out = append(out, c)
		}
	}
	return out, nil
}

// instead is a map without what these chunks bring under the same names.
func instead(top, with []lvl.Chunk) (out []lvl.Chunk) {
	id := func(c lvl.Chunk) string { return c.Tag + " " + name(c.Body, "NAME") + " " + name(c.Body, "TYPE") }
	theirs := map[string]bool{}
	for _, c := range with {
		if c.Tag != "skel" && c.Tag != "prim" { // (both belong to a model, by its name)
			theirs[id(c)] = true
		}
	}
	for i, c := range top {
		switch {
		case theirs[id(c)]:
		case c.Tag == "skel" && i+1 < len(top) && top[i+1].Tag == "modl" && theirs[id(top[i+1])]:
		case c.Tag == "prim" && theirs["modl "+name(c.Body, "INFO")+" "]:
		default:
			out = append(out, c)
		}
	}
	return out
}

// apart moves the surfaces of a model with a texture in Props.Apart.
func (l *Look) apart(model []byte) (out []byte, err error) {
	if len(l.Props.Apart) == 0 {
		return model, nil
	}
	info := lvl.Get(model, "INFO")
	for _, s := range kids(model) {
		far := 0.
		if s.Tag == "segm" {
			for _, q := range kids(s.Body) {
				if q.Tag == "TNAM" && lvl.U32(q.Body, 0) == 0 {
					far = l.Props.Apart[strings.ToLower(lvl.Text(q.Body[4:]))]
				}
			}
		}
		if far != 0 {
			var body []byte
			for _, q := range kids(s.Body) {
				if q.Tag == "VBUF" {
					if q.Body, err = moved(q.Body, info, far); err != nil {
						return nil, fmt.Errorf("%s: %w", name(model, "NAME"), err)
					}
				}
				body = append(body, lvl.Make(q.Tag, q.Body)...)
			}
			s.Body = body
		}
		out = append(out, lvl.Make(s.Tag, s.Body)...)
	}
	return out, nil
}

// moved are the points of a VBUF chunk, moved the way they face. info is the INFO of their model, with the box that packed points count from.
func moved(b, info []byte, far float64) ([]byte, error) {
	b = bytes.Clone(b)
	n, size, kind := int(lvl.U32(b, 0)), int(lvl.U32(b, 4)), lvl.U32(b, 8)
	for i := range n {
		p := b[12+i*size:]
		switch {
		case kind&0xf000 == 0 && kind&0x20 != 0:
			for k := range 3 {
				copy(p[4*k:], floats(fl(p, 4*k)+far*fl(p, 12+4*k)))
			}
		case kind&0xf000 != 0 && kind&0x20 != 0:
			for k := range 3 {
				lo, hi := fl(info, 16+4*k), fl(info, 28+4*k)
				at := float64(int16(uint16(p[2*k])|uint16(p[2*k+1])<<8))/most*(hi-lo)/2 + (lo+hi)/2 + far*(float64(p[8+2-k])/255*2-1)
				if at < lo-.01 || at > hi+.01 {
					return nil, fmt.Errorf("moved by %.2f m, a point is outside of its box", far)
				}
				v := uint16(int16(math.Round(max(-1, min(1, (at-(lo+hi)/2)/max((hi-lo)/2, 1e-9))) * most)))
				p[2*k], p[2*k+1] = byte(v), byte(v>>8)
			}
		default:
			return nil, fmt.Errorf("points of an unknown kind, %x", kind)
		}
	}
	return b, nil
}

// without is a class without one of its properties.
func without(class []byte, property string) (out []byte) {
	for _, p := range kids(class) {
		if p.Tag != "PROP" || lvl.U32(p.Body, 0) != lvl.FNV(property) {
			out = append(out, lvl.Make(p.Tag, p.Body)...)
		}
	}
	return out
}

// picture is the body of a tex_ chunk with a picture, uncompressed, and its smaller copies. The sides are powers of two.
func picture(name, path string) ([]byte, error) {
	f, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer f.Close()
	img, _, err := image.Decode(f)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", path, err)
	}
	w, h := img.Bounds().Dx(), img.Bounds().Dy()
	if w != h || w&(w-1) != 0 {
		return nil, fmt.Errorf("%s: %d x %d, but it has to be a square of a power of two", path, w, h)
	}
	rgba := image.NewNRGBA(image.Rect(0, 0, w, h))
	draw.Draw(rgba, rgba.Rect, img, img.Bounds().Min, draw.Src)
	level := rgba.Pix
	for i := 0; i < len(level); i += 4 {
		level[i], level[i+2] = level[i+2], level[i]
	}
	const argb = 21
	var levels []byte
	n := 0
	for s := w; ; s /= 2 {
		levels = append(levels, lvl.Make("LVL_", lvl.Make("INFO", nums(uint32(n), uint32(len(level)))), lvl.Make("BODY", level))...)
		n++
		if s == 1 {
			break
		}
		var next []byte
		for y := 0; y < s; y += 2 {
			for x := 0; x < s; x += 2 {
				for k := range 4 {
					at := (y*s+x)*4 + k
					next = append(next, byte((int(level[at])+int(level[at+4])+int(level[at+4*s])+int(level[at+4*s+4]))/4))
				}
			}
		}
		level = next
	}
	size := []byte{byte(w), byte(w >> 8), byte(h), byte(h >> 8), 1, 0, byte(n), byte(n >> 8)}
	return slices.Concat(lvl.Make("NAME", lvl.Z(name)), lvl.Make("INFO", nums(1, argb)),
		lvl.Make("FMT_", lvl.Make("INFO", nums(argb), size, nums(1)), lvl.Make("FACE", levels))), nil
}

// furnish takes objects out of a world, moves some and puts others in.
func (l *Look) furnish(world []byte) (out []byte, err error) {
	missing := map[string]v3{}
	for n, by := range l.Move {
		missing[strings.ToLower(n)] = by
	}
	for _, p := range kids(world) {
		if p.Tag == "inst" {
			info := lvl.Get(p.Body, "INFO")
			kind, x := name(info, "TYPE"), lvl.Get(info, "XFRM")
			if slices.ContainsFunc(l.Remove, func(r Remove) bool {
				return math.Hypot(fl(x, 36)-r.At[0], fl(x, 44)-r.At[1]) < r.Reach &&
					slices.ContainsFunc(r.Classes, func(w string) bool { return strings.Contains(kind, w) })
			}) {
				continue
			}
			if by, ok := missing[name(info, "NAME")]; ok {
				delete(missing, name(info, "NAME"))
				p.Body = bytes.Clone(p.Body)
				x := lvl.Get(lvl.Get(p.Body, "INFO"), "XFRM") // (a part of it, not a copy)
				copy(x[36:], floats(fl(x, 36)+by[0], fl(x, 40)+by[1], fl(x, 44)+by[2]))
			}
		}
		out = append(out, lvl.Make(p.Tag, p.Body)...)
	}
	if len(missing) > 0 {
		return nil, fmt.Errorf("Move: the map has no %s", strings.Join(slices.Sorted(maps.Keys(missing)), ", "))
	}
	var objects []byte
	for i, p := range l.Place {
		s, c := math.Sincos(p.Turn * math.Pi / 180)
		objects = append(objects, object(p.Class, fmt.Sprintf("placed_%02d", i+1), [9]float64{c, 0, -s, 0, 1, 0, s, 0, c}, p.At)...)
	}
	return withObjects(out, objects), nil
}

func object(class, name string, turn [9]float64, at v3) []byte {
	return lvl.Make("inst", lvl.Make("INFO", lvl.Make("TYPE", lvl.Z(class)), lvl.Make("NAME", lvl.Z(name)), lvl.Make("XFRM", floats(turn[:]...), floats(at[:]...))))
}

// relight sets the light that everything has which is not baked: soldiers, vehicles, trees. The map's own lights stay, but not its sun.
func (l *Look) relight(b []byte) (out []byte) {
	data := func(property string, v ...float64) []byte {
		return lvl.Make("DATA", nums(lvl.FNV(property)), []byte{byte(len(v))}, floats(v...), nums(0))
	}
	const sun = "baked_sun" // (a name that no map has: most have a "sun", which stays without use)
	d := l.Sun.To.unit()    // the turn from straight along z to it
	w := 1 + d[2]
	n := math.Sqrt(w*w + d[1]*d[1] + d[0]*d[0])
	light := slices.Concat(
		lvl.Make("DATA", nums(lvl.FNV("Light")), []byte{2}, nums(8, 0x4f222c66, uint32(len(sun)+1)), lvl.Z(sun)),
		lvl.Make("SCOP", data("Rotation", w/n, -d[1]/n, d[0]/n, 0), data("Position", 0, 80, 0), data("Type", 1), data("Color", l.Units.Sun[:]...), data("CastShadow"),
			data("Static"), data("CastSpecular", 1), data("PS2BlendMode", 0), data("TileUV", 1, 1), data("OffsetUV", 0, 0)))
	for _, p := range kids(b) {
		if p.Tag == "DATA" && lvl.U32(p.Body, 0) == lvl.FNV("GlobalLights") {
			out = append(out, light...)
		}
		if p.Tag == "SCOP" {
			var s []byte
			for _, q := range kids(p.Body) {
				switch lvl.U32(q.Body, 0) {
				case lvl.FNV("Light1"):
					q.Body = slices.Concat(nums(lvl.FNV("Light1")), []byte{1}, nums(4, uint32(len(sun)+1)), lvl.Z(sun))
				case lvl.FNV("Top"):
					s = append(s, data("Top", l.Units.Above[:]...)...)
					continue
				case lvl.FNV("Bottom"):
					s = append(s, data("Bottom", l.Units.Below[:]...)...)
					continue
				}
				s = append(s, lvl.Make(q.Tag, q.Body)...)
			}
			p.Body = s
		}
		out = append(out, lvl.Make(p.Tag, p.Body)...)
	}
	return out
}
