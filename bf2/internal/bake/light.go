package bake

import (
	"math"
	"slices"
)

// node is a box around some triangles, or around two more boxes.
type node struct {
	lo, hi v3
	a, b   int32 // children, or the first triangle and the one after the last
	leaf   bool
	axis   int8 // that the children are sorted along
}

// world is every surface of a map, sorted into boxes in boxes.
type world struct {
	t []tri
	n []node
}

func sorted(all []tri) *world {
	w := &world{t: slices.Clone(all)}
	var make_ func(a, b int) int32
	make_ = func(a, b int) int32 {
		lo, hi := v3{1e9, 1e9, 1e9}, v3{-1e9, -1e9, -1e9}
		for _, t := range w.t[a:b] {
			for _, p := range t.p {
				for k := range 3 {
					lo[k], hi[k] = min(lo[k], p[k]), max(hi[k], p[k])
				}
			}
		}
		i := len(w.n)
		w.n = append(w.n, node{lo: lo, hi: hi, a: int32(a), b: int32(b), leaf: true})
		if b-a <= 4 {
			return int32(i)
		}
		s := hi.sub(lo)
		k := 0
		if s[1] > s[0] {
			k = 1
		}
		if s[2] > s[k] {
			k = 2
		}
		slices.SortFunc(w.t[a:b], func(x, y tri) int {
			d := x.p[0][k] + x.p[1][k] + x.p[2][k] - y.p[0][k] - y.p[1][k] - y.p[2][k]
			if d < 0 {
				return -1
			} else if d > 0 {
				return 1
			}
			return 0
		})
		m := (a + b) / 2
		l := make_(a, m)
		r := make_(m, b)
		w.n[i].a, w.n[i].b, w.n[i].leaf, w.n[i].axis = l, r, false, int8(k)
		return int32(i)
	}
	make_(0, len(all))
	return w
}

// ray finds the nearest surface: how far, and whether it is seen from behind.
func (w *world) ray(o, d v3, far float64, seed uint32) (float64, bool, bool) {
	inv := v3{1 / d[0], 1 / d[1], 1 / d[2]}
	best, back, hit := far, false, false
	var stack [64]int32
	n := 1
	for n > 0 {
		n--
		e := &w.n[stack[n]]
		t0, t1 := 0., best
		for k := range 3 {
			a, b := (e.lo[k]-o[k])*inv[k], (e.hi[k]-o[k])*inv[k]
			if a > b {
				a, b = b, a
			}
			if a > t0 {
				t0 = a
			}
			if b < t1 {
				t1 = b
			}
		}
		if t0 > t1+1e-9 {
			continue
		}
		if !e.leaf {
			if d[e.axis] > 0 { // (the nearer one first)
				stack[n], stack[n+1] = e.b, e.a
			} else {
				stack[n], stack[n+1] = e.a, e.b
			}
			n += 2
			continue
		}
		for i := e.a; i < e.b; i++ {
			t := &w.t[i]
			den := d.dot(t.n)
			if math.Abs(den) < 1e-9 {
				continue
			}
			s := t.p[0].sub(o).dot(t.n) / den
			if s < 1e-4 || s >= best {
				continue
			}
			q := o.add(d.mul(s))
			in := true
			for k := range 3 {
				if t.p[(k+1)%3].sub(t.p[k]).cross(q.sub(t.p[k])).dot(t.n) < -1e-9 {
					in = false
					break
				}
			}
			if !in {
				continue
			}
			if t.thin && (uint32(i)*2654435761^seed*40503+uint32(int32(q[0]*7)*73856093)^uint32(int32(q[2]*7)*19349663))>>16&3 == 0 {
				continue
			}
			best, back, hit = s, den > 0 && !t.thin, true
		}
	}
	return best, back, hit
}

var around = func() (r []v3) { // even directions of a half ball around +y, more of them where light counts more
	const n = 96
	for i := range n {
		u := (float64(i) + .5) / n
		a := float64(i) * math.Pi * (3 - math.Sqrt(5))
		s := math.Sqrt(u)
		r = append(r, v3{s * math.Cos(a), math.Sqrt(1 - u), s * math.Sin(a)})
	}
	return
}()

// frame gives two directions across n.
func frame(n v3) (a, b v3) {
	a = v3{1, 0, 0}
	if math.Abs(n[0]) > .9 {
		a = v3{0, 0, 1}
	}
	a = a.cross(n).unit()
	return a, n.cross(a)
}

// inside: is this place, on the outside of a surface, in another block?
func (w *world) inside(p, n v3) bool {
	a, b := frame(n)
	backs := 0
	for i := 0; i < 12; i++ {
		h := around[i*8]
		d := a.mul(h[0]).add(n.mul(h[1])).add(b.mul(h[2]))
		if _, back, hit := w.ray(p, d, 2000, 0); hit && back {
			backs++
		} else if i-backs == 2 { // (the third that does not: it is not)
			return false
		}
	}
	return true
}

// light is the light at a point of a surface: the average of four places around it, without those inside other blocks.
func (l *Look) light(w *world, p, n v3) v3 {
	a, b := frame(n)
	var sum v3
	got := 0
	for _, o := range [][2]float64{{.12, .12}, {-.12, .12}, {-.12, -.12}, {.12, -.12}} {
		if at := p.add(a.mul(o[0])).add(b.mul(o[1])).add(n.mul(.04)); !w.inside(at, n) {
			got++
			sum = sum.add(l.spot(w, at, n, a, b))
		}
	}
	if got == 0 {
		return l.Horizon.mul(.15)
	}
	return sum.mul(1 / float64(got))
}

// spot is the light at one place: from the sky and what is around, from the sun with a soft shadow, and from the lamps.
func (l *Look) spot(w *world, p, n, a, b v3) (c v3) {
	co, si := math.Cos(.4), math.Sin(.4) // (not along the walls)
	k := 1. / 32
	for i := 0; i < 32; i++ {
		h := around[i*3+1]
		x, y := h[0]*co-h[2]*si, h[0]*si+h[2]*co
		d := a.mul(x).add(n.mul(h[1])).add(b.mul(y))
		far, _, hit := w.ray(p, d, 400, uint32(i))
		up := max(d[1], 0)
		sky := l.Horizon.mul(1 - up).add(l.Sky.mul(up))
		if d[1] < 0 {
			sky = l.Ground
		}
		if hit { // light that comes off what is there: little nearby, more from further away
			sky = l.Ground.mul(.35 + .65*math.Min(1, far/40))
		}
		c = c.add(sky.mul(k))
	}
	s := l.Sun.To.unit().mul(-1)
	if f := n.dot(s); f > 0 {
		open := 0.
		sa, sb := frame(s)
		for i := range 6 {
			d := s.add(sa.mul(.015 * math.Cos(float64(i)*2.4))).add(sb.mul(.015 * math.Sin(float64(i)*2.4))).unit()
			if _, _, hit := w.ray(p, d, 2500, uint32(i)); !hit {
				open += 1. / 6
			}
		}
		c = c.add(l.Sun.Color.mul(f * open))
	}
	for _, q := range l.lamps {
		d := q.sub(p)
		far := d.len()
		if far > l.Lamps.Reach {
			continue
		}
		d = d.mul(1 / far)
		f := n.dot(d)*.8 + .2
		if f <= 0 {
			continue
		}
		if _, _, hit := w.ray(p, d, far-.5, 0); hit {
			continue
		}
		e := 1 - far/l.Lamps.Reach
		c = c.add(l.Lamps.Color.mul(f * e * e))
	}
	return
}
