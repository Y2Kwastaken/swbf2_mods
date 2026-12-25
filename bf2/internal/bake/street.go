package bake

import (
	"bytes"
	"fmt"
	"math"

	"bf2/internal/lvl"
)

// street is the texture name that surfaces of the terrain have here.
const street = "*terrain*"

// terrain takes the terrain around Pieces.Zone as surfaces, without its holes, and gives the map's terrain back with nothing to see there. It is still what bullets
// and feet meet. Its own points are too far apart for the light of signs and lamps.
func (l *Look) terrain(b []byte, inst int) (out []byte, tris []tri, err error) {
	var holes [][][4]float64 // the inside of one is where all of these are below zero: x, y, z and a number
	for _, c := range kids(lvl.Get(b, "CUTS")) {
		if c.Tag != "CUTR" {
			continue
		}
		var h [][4]float64
		for p := lvl.Get(c.Body, "PLNS"); len(p) >= 16; p = p[16:] {
			h = append(h, [4]float64{fl(p, 0), fl(p, 4), fl(p, 8), fl(p, 12)})
		}
		if len(h) > 0 {
			holes = append(holes, h)
		}
	}
	add := func(p []v3) {
		for k := 1; k+1 < len(p); k++ {
			if n := p[k].sub(p[0]).cross(p[k+1].sub(p[0])); n.len() > 1e-4 {
				if n[1] < 0 {
					tris = append(tris, tri{p: [3]v3{p[0], p[k+1], p[k]}, n: n.mul(-1).unit(), inst: inst, tex: street, baked: true})
				} else {
					tris = append(tris, tri{p: [3]v3{p[0], p[k], p[k+1]}, n: n.unit(), inst: inst, tex: street, baked: true})
				}
			}
		}
	}
	z := l.Pieces.Zone
	info := lvl.Get(b, "INFO")
	if len(info) < 22 {
		return nil, nil, fmt.Errorf("the terrain is cut off")
	}
	wide := fl(info, 0) * float64(info[18])          // meters of a patch
	across := int(info[16]) | int(info[17])<<8       // cells of the whole terrain
	across /= int(info[18])                          // and patches
	corner := -wide * float64(across) / 2            // of the first one
	patch := func(b []byte, i int) ([]byte, error) { // its points count from its corner; the patches go along x first
		var points []v3
		from := v3{corner + wide*float64(i%across), 0, corner + wide*float64(i/across)}
		for _, c := range kids(b) {
			if c.Tag == "VBUF" && lvl.U32(c.Body, 8)&0xf000 == 0 {
				n, size := int(lvl.U32(c.Body, 0)), int(lvl.U32(c.Body, 4))
				if len(c.Body) < 12+n*size {
					return nil, fmt.Errorf("the terrain is cut off")
				}
				for i := range n {
					o := 12 + i*size
					points = append(points, from.add(v3{fl(c.Body, o), fl(c.Body, o+4), fl(c.Body, o+8)}))
				}
				break
			}
		}
		lo, hi := v3{1e9, 1e9, 1e9}, v3{-1e9, -1e9, -1e9}
		for _, p := range points {
			for k := range 3 {
				lo[k], hi[k] = min(lo[k], p[k]), max(hi[k], p[k])
			}
		}
		if len(points) == 0 || hi[0] <= z[0] || lo[0] >= z[2] || hi[2] <= z[1] || lo[2] >= z[3] {
			return b, nil
		}
		left := [][]v3{{{lo[0], lo[1], lo[2]}, {lo[0], lo[1], hi[2]}, {hi[0], lo[1], hi[2]}, {hi[0], lo[1], lo[2]}}}
		for _, h := range holes {
			var next [][]v3
			for _, p := range left {
				var outside [][]v3
				for _, s := range h {
					n := v3{s[0], s[1], s[2]}
					if r := half(p, n, -s[3]); len(r) >= 3 && area(r) > 2e-4 {
						outside = append(outside, r)
					}
					if p = half(p, n.mul(-1), s[3]); len(p) < 3 || area(p) < 2e-4 {
						p = nil
						break
					}
				}
				next = append(next, outside...)
			}
			left = next
		}
		for _, p := range left {
			add(p)
		}
		var r []byte
		for _, c := range kids(b) {
			if c.Tag == "VBUF" { // (all in one place, as in empty)
				c.Body = bytes.Clone(c.Body)
				size, wide := int(lvl.U32(c.Body, 4)), 12
				if lvl.U32(c.Body, 8)&0xf000 != 0 {
					wide = 6
				}
				for o := 12 + size; o+size <= len(c.Body); o += size {
					copy(c.Body[o:o+wide], c.Body[12:12+wide])
				}
			}
			r = append(r, lvl.Make(c.Tag, c.Body)...)
		}
		return r, nil
	}
	if lo, hi := fl(info, 8), fl(info, 12); hi-lo > .02 {
		return nil, nil, fmt.Errorf("Street is for flat terrain, and this one goes from %.1f to %.1f", lo, hi)
	}
	for _, c := range kids(b) {
		switch c.Tag {
		case "PCHS":
			var all []byte
			i := 0
			for _, p := range kids(c.Body) {
				if p.Tag == "PTCH" {
					if p.Body, err = patch(p.Body, i); err != nil {
						return nil, nil, err
					}
					i++
				}
				all = append(all, lvl.Make(p.Tag, p.Body)...)
			}
			c.Body = all
		case "LUMI": // how bright soldiers and vehicles are above it
			c.Body = bytes.Repeat([]byte{byte(math.Round(255 * max(0, min(1, l.Street.Units))))}, len(c.Body))
		}
		out = append(out, lvl.Make(c.Tag, c.Body)...)
	}
	return out, tris, nil
}
