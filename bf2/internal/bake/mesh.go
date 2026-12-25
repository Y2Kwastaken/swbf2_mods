package bake

import (
	"encoding/binary"
	"fmt"
	"math"
	"runtime"
	"slices"
	"sort"
	"strings"
	"sync"

	"bf2/internal/lvl"
)

func fl(b []byte, at int) float64 { return float64(math.Float32frombits(lvl.U32(b, at))) }

func floats(v ...float64) (b []byte) {
	for _, x := range v {
		b = append(b, lvl.Num(math.Float32bits(float32(x)))...)
	}
	return b
}

func nums(v ...uint32) (b []byte) {
	for _, x := range v {
		b = append(b, lvl.Num(x)...)
	}
	return b
}

// meshes are the models of the pieces, by area and texture, with a class for each, and the objects that show them.
func (l *Look) meshes(polys []poly) (models, objects []byte) {
	type mesh struct {
		v   []byte
		ix  []uint16
		n   int
		at  map[string]uint16
		lo  v3
		hi  v3
		tex string
	}
	areas := map[group]map[string][]*mesh{}
	var order []group
	steps := map[group]float64{}
	for _, p := range polys {
		c := middle(p.p)
		g := p.area()
		if areas[g] == nil {
			areas[g] = map[string][]*mesh{}
			order = append(order, g)
			steps[g] = p.step
		}
		ms := areas[g][p.tex]
		if len(ms) == 0 || ms[len(ms)-1].n > 60000 || len(ms[len(ms)-1].ix) > 90000 {
			ms = append(ms, &mesh{at: map[string]uint16{}, lo: v3{1e9, 1e9, 1e9}, hi: v3{-1e9, -1e9, -1e9}, tex: p.tex})
			areas[g][p.tex] = ms
		}
		m := ms[len(ms)-1]
		a, b := axes(p.n)
		lies := func(q v3) (float64, float64) { return q.dot(a) / p.size[0], -q.dot(b) / p.size[1] }
		if p.uv != nil {
			lies = p.uv.of
		}
		u0, w0 := lies(c)
		u0, w0 = math.Floor(u0), math.Floor(w0)
		var ix []uint16
		for i, q := range p.p {
			col := p.light[i]
			v := floats(q[0], q[1], q[2], p.n[0], p.n[1], p.n[2])
			v = append(v, dim(col[2]), dim(col[1]), dim(col[0]), 255)
			x, y := lies(q)
			v = append(v, floats(x-u0, y-w0)...)
			k, ok := m.at[string(v)]
			if !ok {
				k = uint16(m.n)
				m.at[string(v)] = k
				m.v = append(m.v, v...)
				m.n++
				for a := range 3 {
					m.lo[a], m.hi[a] = min(m.lo[a], q[a]), max(m.hi[a], q[a])
				}
			}
			ix = append(ix, k)
		}
		for k := 1; k+1 < len(ix); k++ {
			m.ix = append(m.ix, ix[0], ix[k], ix[k+1])
		}
	}
	sort.Slice(order, func(i, j int) bool { return fmt.Sprint(order[i]) < fmt.Sprint(order[j]) })
	for gi, g := range order {
		name := fmt.Sprintf("baked_%02d", gi)
		var names []string
		for t := range areas[g] {
			names = append(names, t)
		}
		sort.Strings(names)
		var segs [][]byte
		lo, hi, verts := v3{1e9, 1e9, 1e9}, v3{-1e9, -1e9, -1e9}, 0
		for _, t := range names {
			for _, m := range areas[g][t] {
				for a := range 3 {
					lo[a], hi[a] = min(lo[a], m.lo[a]), max(hi[a], m.hi[a])
				}
			}
		}
		step := steps[g]
		mid := grid(lo.add(hi).mul(.5), step)
		half := v3{most, most, most}.mul(step)
		for _, t := range names {
			for _, m := range areas[g][t] {
				for i := range m.n { // (counted from the middle of the area, where the object stands)
					copy(m.v[36*i:], floats(fl(m.v, 36*i)-mid[0], fl(m.v, 36*i+4)-mid[1], fl(m.v, 36*i+8)-mid[2]))
				}
				a, b := m.lo.sub(mid), m.hi.sub(mid)
				strip := strips(m.ix)
				ib := nums(uint32(len(strip)))
				for _, x := range strip {
					ib = binary.LittleEndian.AppendUint16(ib, x)
				}
				segs = append(segs, lvl.Make("segm", lvl.Make("INFO", nums(5, uint32(m.n), uint32(len(strip)-2))),
					lvl.Make("MTRL", []byte{1, 2, 0, 0, 255, 255, 255, 255, 0, 0, 0, 255, 50, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0}),
					lvl.Make("RTYP", lvl.Z("Normal")), lvl.Make("TNAM", nums(0), lvl.Z(m.tex)), lvl.Make("TNAM", nums(1), lvl.Z("")), lvl.Make("TNAM", nums(2), lvl.Z("")), lvl.Make("TNAM", nums(3), lvl.Z("")),
					lvl.Make("BBOX", floats(a[0], a[1], a[2], b[0], b[1], b[2])), lvl.Make("IBUF", ib),
					lvl.Make("VBUF", nums(uint32(m.n), 20, 0xd322), packed(m.v, half[0])), lvl.Make("VBUF", nums(uint32(m.n), 36, 0x322), m.v), lvl.Make("BNAM", lvl.Z("bake"))))
				verts += m.n
			}
		}
		a, b := lo.sub(mid), hi.sub(mid)
		box := floats(a[0], a[1], a[2], b[0], b[1], b[2])
		wide := floats(-half[0], -half[1], -half[2], half[0], half[1], half[2]) // (what the packed points count from)
		r := b.len()
		models = append(models, slices.Concat(
			lvl.Make("skel", lvl.Make("INFO", lvl.Z(name), nums(1)), lvl.Make("NAME", lvl.Z("bake")), lvl.Make("PRNT", []byte{0}), lvl.Make("XFRM", floats(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0))),
			lvl.Make("modl", append([][]byte{lvl.Make("NAME", lvl.Z(name)), lvl.Make("VRTX", nums(0)), lvl.Make("NODE", lvl.Z("bake")), lvl.Make("INFO", nums(0, 0, uint32(len(segs)), 0), wide, box, nums(1, uint32(min(verts, 60))))}, append(segs, lvl.Make("SPHR", floats(0, 0, 0, r)))...)...),
			lvl.Make("gmod", lvl.Make("NAME", lvl.Z(name)), lvl.Make("INFO", nums(0), floats(1), nums(0)), lvl.Make("LOD0", lvl.Z(name), nums(60)), lvl.Make("LOWD", lvl.Z(name), nums(60))),
			lvl.Make("entc", lvl.Make("BASE", lvl.Z("prop")), lvl.Make("TYPE", lvl.Z(name)), lvl.Make("PROP", nums(lvl.FNV("GeometryName")), lvl.Z(name))))...)
		objects = append(objects, object(name, name+"_1", [9]float64{1, 0, 0, 0, 1, 0, 0, 0, 1}, mid)...)
	}
	return models, objects
}

// strips turns triangles into one strip, joined by triangles without area. Fans of four points take the fewest numbers.
func strips(ix []uint16) (r []uint16) {
	for i := 0; i+2 < len(ix); {
		one := []uint16{ix[i], ix[i+1], ix[i+2]}
		n := 3
		if i+5 < len(ix) && ix[i+3] == ix[i] && ix[i+4] == ix[i+2] { // a b c, a c d: b c a d
			one = []uint16{ix[i+1], ix[i+2], ix[i], ix[i+5]}
			n = 6
		}
		i += n
		if len(r) > 0 {
			r = append(r, r[len(r)-1], one[0])
			if len(r)%2 == 1 {
				r = append(r, one[0])
			}
		}
		r = append(r, one...)
	}
	return
}

// packed is the smaller copy of the points: places as parts of the model's box, which reaches this far from its middle.
func packed(v []byte, half float64) (r []byte) {
	for i := 0; i < len(v); i += 36 {
		for k := range 3 {
			f := fl(v, i+4*k) / half
			r = binary.LittleEndian.AppendUint16(r, uint16(int16(math.Round(max(-1, min(1, f))*most))))
		}
		r = append(r, 0, 0)
		for k := 2; k >= 0; k-- {
			r = append(r, byte(math.Round((fl(v, i+12+4*k)*.5+.5)*255)))
		}
		r = append(r, 0)
		r = append(r, v[i+24:i+28]...)
		for k := range 2 {
			r = binary.LittleEndian.AppendUint16(r, uint16(int16(math.Round(fl(v, i+28+4*k)*2048))))
		}
	}
	return
}

// empty keeps a model as it is, but with all its points in one place: there is nothing to see, and what counts them still fits. Parts that are left as they were stay.
func empty(b []byte, leaves func(tex string, thin bool) bool) []byte {
	var out []byte
	for _, c := range kids(b) {
		if c.Tag == "shdw" {
			continue
		}
		if c.Tag == "INFO" {
			c.Body = append(slices.Clone(c.Body[:len(c.Body)-4]), nums(3)...)
		}
		if c.Tag == "segm" && !leaves(look(c.Body)) {
			var s []byte
			for _, q := range kids(c.Body) {
				if q.Tag == "VBUF" {
					q.Body = slices.Clone(q.Body)
					sz, wide := int(lvl.U32(q.Body, 4)), 12
					if lvl.U32(q.Body, 8)&0xf000 != 0 {
						wide = 6
					}
					for i := 12 + sz; i < len(q.Body); i += sz {
						copy(q.Body[i:i+wide], q.Body[12:12+wide])
					}
				}
				s = append(s, lvl.Make(q.Tag, q.Body)...)
			}
			c.Body = s
		}
		out = append(out, lvl.Make(c.Tag, c.Body)...)
	}
	return out
}

// dim is a part of full light as a byte.
func dim(v float64) byte { return byte(max(0, min(255, math.Round(v*255)))) }

// each does n things, several at once.
func each(n int, f func(int)) {
	var all sync.WaitGroup
	parts := runtime.NumCPU()
	for w := range parts {
		all.Add(1)
		go func() {
			defer all.Done()
			for i := w; i < n; i += parts {
				f(i)
			}
		}()
	}
	all.Wait()
}

// look is the texture of a part of a model, and whether one can see through it.
func look(segm []byte) (tex string, thin bool) {
	for _, q := range kids(segm) {
		switch {
		case q.Tag == "TNAM" && lvl.U32(q.Body, 0) == 0:
			tex = strings.ToLower(lvl.Text(q.Body[4:]))
		case q.Tag == "MTRL":
			thin = q.Body[0]&4 != 0 || q.Body[2] != 0
		}
	}
	return tex, thin
}
