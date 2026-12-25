package bake

import (
	"fmt"
	"image"
	"math"
	"slices"
	"strings"
	"sync"

	"bf2/internal/lvl"
)

type tri struct {
	p     [3]v3
	n     v3
	inst  int
	tex   string
	thin  bool // leaves: light comes through
	baked bool
	uv    *uvs
	under []int // triangles of other objects in the same plane that are shown in its place
}

// surfaces are the triangles of every object of the map, and the models that the baked ones have.
func (l *Look) surfaces(top []lvl.Chunk) (tris []tri, hollow map[string]bool, err error) {
	type part struct {
		tex  string
		v    []v3
		uv   [][2]float64
		ix   []uint16
		thin bool
	}
	models, geometry := map[string][]part{}, map[string]string{}
	for _, c := range top {
		switch c.Tag {
		case "modl":
			n := name(c.Body, "NAME")
			if models[n] != nil {
				continue
			}
			for _, s := range kids(c.Body) {
				if s.Tag != "segm" {
					continue
				}
				var g part
				for _, q := range kids(s.Body) {
					switch {
					case q.Tag == "TNAM" && lvl.U32(q.Body, 0) == 0:
						g.tex = strings.ToLower(lvl.Text(q.Body[4:]))
					case q.Tag == "MTRL":
						g.thin = q.Body[0]&4 != 0 || q.Body[2] != 0
					case q.Tag == "IBUF":
						for i := range int(lvl.U32(q.Body, 0)) {
							g.ix = append(g.ix, uint16(q.Body[4+2*i])|uint16(q.Body[5+2*i])<<8)
						}
					case q.Tag == "VBUF" && g.v == nil && lvl.U32(q.Body, 8)&0xf000 == 0: // (not the packed copy)
						for i := range int(lvl.U32(q.Body, 0)) {
							o := 12 + i*int(lvl.U32(q.Body, 4))
							g.v = append(g.v, v3{fl(q.Body, o), fl(q.Body, o+4), fl(q.Body, o+8)})
							if size := int(lvl.U32(q.Body, 4)); lvl.U32(q.Body, 8)&0x200 != 0 { // (the last thing in a point)
								g.uv = append(g.uv, [2]float64{fl(q.Body, o+size-8), fl(q.Body, o+size-4)})
							}
						}
					}
				}
				for _, i := range g.ix {
					if int(i) >= len(g.v) && len(g.v) > 0 {
						return nil, nil, fmt.Errorf("the model %s has a point %d of %d", n, i, len(g.v))
					}
				}
				if len(g.v) > 0 {
					models[n] = append(models[n], g)
				}
			}
		case "entc":
			for _, p := range kids(c.Body) {
				if p.Tag == "PROP" && lvl.U32(p.Body, 0) == lvl.FNV("GeometryName") {
					geometry[name(c.Body, "TYPE")] = strings.ToLower(lvl.Text(p.Body[4:]))
				}
			}
		}
	}
	hollow = map[string]bool{}
	inst := 0
	for _, c := range top {
		if c.Tag != "wrld" {
			continue
		}
		for _, p := range kids(c.Body) {
			if p.Tag != "inst" {
				continue
			}
			inst++
			info := lvl.Get(p.Body, "INFO")
			kind, x := name(info, "TYPE"), lvl.Get(info, "XFRM")
			m := geometry[kind]
			if m == "" {
				m = kind
			}
			baked := slices.ContainsFunc(l.Bake, func(s string) bool { return strings.HasPrefix(kind, s) })
			if baked {
				hollow[m] = true
			}
			for _, g := range models[m] {
				w := make([]v3, len(g.v))
				for k, v := range g.v {
					for a := range 3 {
						w[k][a] = fl(x, 36+4*a)
						for r := range 3 {
							w[k][a] += v[r] * fl(x, 12*r+4*a)
						}
					}
				}
				for k := 0; k+2 < len(g.ix); k++ { // a strip: every second triangle is the other way around
					a, b, d := g.ix[k], g.ix[k+1], g.ix[k+2]
					if k%2 == 1 {
						a, b = b, a
					}
					n := w[b].sub(w[a]).cross(w[d].sub(w[a]))
					if n.len() < 1e-4 {
						continue
					}
					t := tri{p: [3]v3{w[a], w[b], w[d]}, n: n.unit(), inst: inst, tex: g.tex, thin: g.thin, baked: baked && !l.leaves(g.tex, g.thin)}
					if len(g.uv) == len(g.v) {
						t.uv = mapping(t.p, [3][2]float64{g.uv[a], g.uv[b], g.uv[d]})
					}
					tris = append(tris, t)
				}
			}
		}
	}
	return tris, hollow, nil
}

// poly is a flat piece of a surface, with the light at each corner.
type poly struct {
	p      []v3
	light  []v3
	n      v3
	tex    string
	size   [2]float64 // of the texture
	uv     *uvs       // how it lies, if as in the map
	self   float64    // how bright it is by itself
	far    bool
	least  float64 // it is not cut smaller than this
	step   float64 // of the grid that its points are on
	joined bool    // it has corners along its sides
	ground bool    // of the terrain: it always stays, for soldiers get under a ramp that the check for the inside of a block takes for one
}

// inner: does this side of a triangle lie between it and another one of the same object?
func inner(tris []tri, list []int, o, side int) bool {
	a, b := tris[o].p[side], tris[o].p[(side+1)%3]
	for _, i := range list {
		if i == o || tris[i].inst != tris[o].inst || tris[i].n.dot(tris[o].n) < .999 {
			continue
		}
		both := 0
		for _, p := range tris[i].p {
			if p.sub(a).len() < .002 || p.sub(b).len() < .002 {
				both++
			}
		}
		if both == 2 {
			return true
		}
	}
	return false
}

// group is an area of the map: its pieces are one model.
type group struct {
	x, z int
	far  bool
}

func (p *poly) area() group {
	c, wide := middle(p.p), 64.
	if p.far {
		wide = 400
	}
	return group{int(math.Floor(c[0] / wide)), int(math.Floor(c[2] / wide)), p.far}
}

// The game reads the points of a model as 65,535 steps across a box. With boxes of one size, on one grid, the areas fit together exactly.
const most = 32767

// weld puts all points on that grid, and those within 6 mm of each other in one place. It keeps the size of a step in each piece.
func weld(polys []poly) {
	type box struct{ lo, hi v3 }
	boxes := map[group]box{}
	for i := range polys {
		g := polys[i].area()
		b, ok := boxes[g]
		if !ok {
			b = box{v3{1e9, 1e9, 1e9}, v3{-1e9, -1e9, -1e9}}
		}
		for _, q := range polys[i].p {
			for k := range 3 {
				b.lo[k], b.hi[k] = min(b.lo[k], q[k]), max(b.hi[k], q[k])
			}
		}
		boxes[g] = b
	}
	step := map[bool]float64{false: 1. / 512, true: 1. / 512}
	for g, b := range boxes {
		s := b.hi.sub(b.lo)
		for max(s[0], s[1], s[2])/2+.1 > most*step[g.far] {
			step[g.far] *= 2
		}
	}
	type cell [3]int32
	in := func(q v3) (c cell) {
		for k := range 3 {
			c[k] = int32(math.Floor(q[k] * 100))
		}
		return c
	}
	type point struct{ was, is v3 }
	first := map[cell][]point{}
	// (scenery first: its grid is coarser, and a point on that one is on the finer one too)
	order := make([]*poly, 0, len(polys))
	for _, far := range []bool{true, false} {
		for i := range polys {
			if polys[i].far == far {
				order = append(order, &polys[i])
			}
		}
	}
	for _, p := range order {
		p.step = step[p.far]
		var out []v3
		for _, q := range p.p {
			c, found := in(q), false
		near:
			for x := int32(-1); x <= 1; x++ {
				for y := int32(-1); y <= 1; y++ {
					for z := int32(-1); z <= 1; z++ {
						for _, o := range first[cell{c[0] + x, c[1] + y, c[2] + z}] {
							if o.was.sub(q).len() < .006 {
								q, found = o.is, true
								break near
							}
						}
					}
				}
			}
			if !found {
				to := grid(q, p.step)
				first[c] = append(first[c], point{q, to})
				q = to
			}
			if len(out) == 0 || out[len(out)-1] != q {
				out = append(out, q)
			}
		}
		for len(out) > 1 && out[0] == out[len(out)-1] {
			out = out[:len(out)-1]
		}
		p.p = out
	}
}

func grid(q v3, step float64) v3 {
	for k := range 3 {
		q[k] = math.Round(q[k]/step) * step
	}
	return q
}

// key is a point on a surface: 5 mm apart is the same.
type key struct {
	p [3]int32
	n [3]int8
}

func at(p, n v3) (k key) {
	for a := range 3 {
		k.p[a], k.n[a] = int32(math.Round(p[a]*200)), int8(math.Round(n[a]*100))
	}
	return k
}
func (k key) place() v3 { return v3{float64(k.p[0]), float64(k.p[1]), float64(k.p[2])}.mul(1. / 200) }
func (k key) up() v3    { return v3{float64(k.n[0]), float64(k.n[1]), float64(k.n[2])}.unit() }

// pieces cuts the baked surfaces: around what is shown in their place, and along a grid that is finer where the light changes. What is inside of blocks is left out.
func (l *Look) pieces(tris []tri, pictures map[string]*image.NRGBA) []poly {
	scene := sorted(tris)
	var polys []poly
	for _, t := range tris {
		if !t.baked {
			continue
		}
		u, ok := l.Textures[t.tex]
		if !ok {
			u = Paint{Wall: t.tex, Size: [2]float64{8, 8}}
		}
		name := u.Wall
		if math.Abs(t.n[1]) > .75 && u.Floor != "" {
			name = u.Floor
			if u.FloorSize[0] > 0 {
				u.Size = u.FloorSize
			}
		}
		var uv *uvs
		self := 0.
		if u.Keep && t.uv != nil {
			uv = t.uv
			if name == "" {
				name = t.tex
			}
			if img := pictures[t.tex]; img != nil {
				c := shows(img, uv, t.p[:])
				self = min(1, max(c[0], c[1], c[2])*3)
			}
		} else if name == "" {
			name = t.tex
		}
		if u.Size[0] <= 0 {
			u.Size = [2]float64{8, 8}
		}
		least := l.Pieces.Else
		lo, hi := v3{1e9, 1e9, 1e9}, v3{-1e9, -1e9, -1e9}
		for _, q := range t.p {
			for k := range 3 {
				lo[k], hi[k] = min(lo[k], q[k]), max(hi[k], q[k])
			}
		}
		if z := l.Pieces.Zone; hi[0] > z[0] && lo[0] < z[2] && hi[2] > z[1] && lo[2] < z[3] {
			least = l.Pieces.Near
		}
		if u.Far {
			least = l.Pieces.Far
		}
		left := [][]v3{t.p[:]}
		for _, o := range t.under {
			q := tris[o]
			// a little of what lies lower stays below the edge of what is above it, or one can look between the two into nothing
			under := [3]float64{}
			if q.n.dot(q.p[0].sub(t.p[0])) > .003 {
				for k := range 3 {
					if !inner(tris, t.under, o, k) {
						under[k] = .05
					}
				}
			}
			var next [][]v3
			for _, p := range left {
				var outside [][]v3
				for k := range 3 {
					d := q.n.cross(q.p[(k+1)%3].sub(q.p[k])).unit()
					e := q.p[k].dot(d) + under[k]
					if r := half(p, d.mul(-1), -e); len(r) >= 3 && area(r) > 2e-4 {
						outside = append(outside, r)
					}
					if p = half(p, d, e); len(p) < 3 || area(p) < 2e-4 {
						p = nil
						break
					}
				}
				next = append(next, outside...)
			}
			left = next
		}
		for _, r := range left {
			step := least * 8
			for uv != nil && step > least && slices.ContainsFunc(cut(r, t.n, step), func(p []v3) bool { return uv.wide(p) > 14 }) {
				step /= 2 // (the game has room for 16 repeats)
			}
			for _, q := range cut(r, t.n, step) {
				polys = append(polys, poly{p: q, n: t.n, tex: name, far: u.Far, size: u.Size, uv: uv, self: self, least: least, ground: t.tex == street})
			}
		}
	}
	var known sync.Map
	shine := func(p, n v3) v3 {
		k := at(p, n)
		if c, ok := known.Load(k); ok {
			return c.(v3)
		}
		c := l.light(scene, k.place(), k.up()).add(l.glow(scene, k.place(), k.up())) // (the same whichever of two close points comes first)
		known.Store(k, c)
		return c
	}
	parts := make([][]poly, len(polys))
	each(len(polys), func(i int) {
		var refine func(p poly, step float64)
		refine = func(p poly, step float64) {
			c := middle(p.p)
			seen, blind := 0, 0
			for _, q := range append([]v3{c}, p.p...) {
				in := c.sub(q) // (1 cm from the corner: of the side of a slab only the top few centimeters may show)
				if scene.inside(q.add(in.mul(min(.08, .01/max(in.len(), .01)))).add(p.n.mul(.03)), p.n) {
					blind++
				} else {
					seen++
				}
			}
			if seen == 0 && step < 6 {
				if p.ground {
					parts[i] = append(parts[i], p)
				}
				return
			}
			split := false
			if step > p.least*1.01 {
				split = blind > 0
				if !split && p.self < 1 {
					lo, hi := shine(c, p.n), shine(c, p.n)
					for _, q := range p.p {
						x := shine(q, p.n)
						for k := range 3 {
							lo[k], hi[k] = min(lo[k], x[k]), max(hi[k], x[k])
						}
					}
					d := hi.sub(lo)
					split = max(d[0], d[1], d[2]) > l.Pieces.Change
				}
			}
			if !split {
				if seen > 0 || p.ground {
					parts[i] = append(parts[i], p)
				}
				return
			}
			for _, q := range cut(p.p, p.n, step/2) {
				refine(poly{p: q, n: p.n, tex: p.tex, far: p.far, size: p.size, uv: p.uv, self: p.self, least: p.least, ground: p.ground}, step/2)
			}
		}
		refine(polys[i], polys[i].least*8)
	})
	polys = slices.Concat(parts...)
	weld(polys)
	polys = slices.DeleteFunc(polys, func(p poly) bool { return len(p.p) < 3 })
	// a corner of a small piece on the side of a large one: the large one gets that corner too, or the seam sparkles
	type cell [3]int32
	in := func(p v3) cell {
		return cell{int32(math.Floor(p[0] / 2)), int32(math.Floor(p[1] / 2)), int32(math.Floor(p[2] / 2))}
	}
	corners, had := map[cell][]v3{}, map[key]bool{}
	for _, p := range polys {
		for _, q := range p.p {
			if k := (key{p: at(q, p.n).p}); !had[k] {
				had[k] = true
				corners[in(q)] = append(corners[in(q)], q)
			}
		}
	}
	each(len(polys), func(i int) {
		var out []v3
		p := polys[i].p
		for k, a := range p {
			out = append(out, a)
			b := p[(k+1)%len(p)]
			d := b.sub(a)
			far := d.len()
			if far < .02 {
				continue
			}
			d = d.mul(1 / far)
			type corner struct {
				t float64
				q v3
			}
			var on []corner
			was := map[cell]bool{}
			for s := 0.; s < far+1; s += .9 {
				c := in(a.add(d.mul(min(s, far))))
				for x := int32(-1); x <= 1; x++ {
					for y := int32(-1); y <= 1; y++ {
						for z := int32(-1); z <= 1; z++ {
							e := cell{c[0] + x, c[1] + y, c[2] + z}
							if was[e] {
								continue
							}
							was[e] = true
							for _, q := range corners[e] {
								t := q.sub(a).dot(d)
								if t > .01 && t < far-.01 && q.sub(a.add(d.mul(t))).len() < .008 {
									on = append(on, corner{t, q})
								}
							}
						}
					}
				}
			}
			slices.SortFunc(on, func(x, y corner) int { return int(math.Copysign(1, x.t-y.t)) })
			last := 0.
			for _, o := range on {
				if o.t-last > .01 {
					out = append(out, o.q)
					last = o.t
				}
			}
		}
		polys[i].p = out
		polys[i].joined = len(out) > len(p)
	})
	each(len(polys), func(i int) {
		p := &polys[i]
		if p.joined { // (as a fan around its middle)
			p.p = append(append([]v3{middle(p.p)}, p.p...), p.p[0])
		}
		for _, q := range p.p {
			c := shine(q, p.n)
			for k := range 3 {
				c[k] = max(c[k], p.self)
			}
			p.light = append(p.light, c)
		}
	})
	return polys
}

// leaves: do surfaces with this texture stay as they are?
func (l *Look) leaves(tex string, thin bool) bool { return thin && l.Clear || l.Textures[tex].Leave }
