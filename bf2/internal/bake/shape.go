package bake

import (
	"math"
	"slices"
)

// v3 is a place, a direction or a color.
type v3 [3]float64

func (a v3) add(b v3) v3      { return v3{a[0] + b[0], a[1] + b[1], a[2] + b[2]} }
func (a v3) sub(b v3) v3      { return v3{a[0] - b[0], a[1] - b[1], a[2] - b[2]} }
func (a v3) mul(k float64) v3 { return v3{a[0] * k, a[1] * k, a[2] * k} }
func (a v3) by(b v3) v3       { return v3{a[0] * b[0], a[1] * b[1], a[2] * b[2]} }
func (a v3) dot(b v3) float64 { return a[0]*b[0] + a[1]*b[1] + a[2]*b[2] }
func (a v3) cross(b v3) v3 {
	return v3{a[1]*b[2] - a[2]*b[1], a[2]*b[0] - a[0]*b[2], a[0]*b[1] - a[1]*b[0]}
}
func (a v3) len() float64 { return math.Sqrt(a.dot(a)) }
func (a v3) unit() v3     { return a.mul(1 / math.Max(a.len(), 1e-12)) }

func middle(p []v3) (c v3) {
	for _, q := range p {
		c = c.add(q)
	}
	return c.mul(1 / float64(len(p)))
}

func area(p []v3) float64 {
	var s v3
	for i := 1; i+1 < len(p); i++ {
		s = s.add(p[i].sub(p[0]).cross(p[i+1].sub(p[0])))
	}
	return s.len() / 2
}

// axes are the directions of a texture on a surface: along it, and up it.
func axes(n v3) (a, b v3) {
	if math.Abs(n[1]) > .75 {
		return v3{1, 0, 0}, v3{0, 0, 1}
	}
	a = v3{0, 1, 0}.cross(n).unit()
	return a, v3{0, 1, 0}
}

func half(p []v3, d v3, at float64) (out []v3) {
	for i, a := range p {
		b := p[(i+1)%len(p)]
		s, t := a.dot(d)-at, b.dot(d)-at
		if s >= -1e-9 {
			out = append(out, a)
		}
		if (s > 1e-9 && t < -1e-9) || (s < -1e-9 && t > 1e-9) {
			out = append(out, a.add(b.sub(a).mul(s/(s-t))))
		}
	}
	return
}

// slice cuts a flat piece along planes that are step apart.
func slice(p []v3, d v3, step float64) (out [][]v3) {
	lo, hi := math.Inf(1), math.Inf(-1)
	for _, q := range p {
		lo, hi = min(lo, q.dot(d)), max(hi, q.dot(d))
	}
	for k := math.Floor(lo/step + 1e-6); k*step < hi-1e-6; k++ {
		r := half(half(p, d, k*step), d.mul(-1), -(k+1)*step)
		if len(r) >= 3 && area(r) > 1e-5 {
			out = append(out, r)
		}
	}
	return
}

func cut(p []v3, n v3, step float64) [][]v3 {
	a, b := axes(n)
	pieces := [][]v3{p}
	for _, d := range []v3{a, b} {
		var next [][]v3
		for _, p := range pieces {
			next = append(next, slice(p, d, step)...)
		}
		pieces = next
	}
	return pieces
}

// cover finds the surfaces of different objects that lie in one plane, within 2 cm. Only one of them stays: the outer one, or else the larger. The others get it
// into their list of what is shown in their place. It gives how many that are.
func cover(tris []tri) int {
	type face struct {
		inst int
		n    [3]int
		d    int
	}
	faces := map[face][]int{}
	var order []face
	size := map[face]float64{}
	for i, t := range tris {
		if !t.baked {
			continue
		}
		f := face{t.inst, [3]int{int(math.Round(t.n[0] * 200)), int(math.Round(t.n[1] * 200)), int(math.Round(t.n[2] * 200))}, int(math.Round(t.n.dot(t.p[0]) * 200))}
		if faces[f] == nil {
			order = append(order, f)
		}
		faces[f] = append(faces[f], i)
		size[f] += area(t.p[:])
	}
	slices.SortStableFunc(order, func(a, b face) int {
		switch {
		case size[a] > size[b]:
			return -1
		case size[a] < size[b]:
			return 1
		}
		return 0
	})
	by := map[[3]int][]face{}
	hidden := 0
	for _, f := range order {
		t := tris[faces[f][0]]
		d := t.n.dot(t.p[0])
		found := false
		for _, g := range by[f.n] {
			q := tris[faces[g][0]]
			if g.inst == f.inst || math.Abs(d-t.n.dot(q.p[0])) > .021 || !touch(tris, faces[f], faces[g]) {
				continue
			}
			found = true
			lower, upper := f, g
			if d-t.n.dot(q.p[0]) > .003 { // (this one is further out)
				lower, upper = g, f
			}
			for _, i := range faces[lower] {
				tris[i].under = append(tris[i].under, faces[upper]...)
			}
		}
		if found {
			hidden++
		}
		by[f.n] = append(by[f.n], f)
	}
	return hidden
}

// touch: do surfaces of these two lists overlap?
func touch(tris []tri, a, b []int) bool {
	for _, i := range a {
		for _, j := range b {
			p := tris[i].p[:]
			q := tris[j]
			for k := range 3 {
				d := q.n.cross(q.p[(k+1)%3].sub(q.p[k]))
				if p = half(p, d, q.p[k].dot(d)); len(p) < 3 {
					break
				}
			}
			if len(p) >= 3 && area(p) > .01 {
				return true
			}
		}
	}
	return false
}
