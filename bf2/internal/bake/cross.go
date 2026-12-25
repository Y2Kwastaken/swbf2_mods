package bake

import (
	"cmp"
	"fmt"
	"math"
	"slices"
	"strings"

	"bf2/internal/lvl"
)

// Cross is a place where one surface cuts through another at a small angle: part of the lower one shows through, as when a stair is set a little too low.
type Cross struct {
	A, B int // objects, in the order of the world
	At   v3
	Area float64 // of the overlap, in square meters
	Deep float64 // how far it goes through, in meters
}

// crossings are the surfaces of different baked objects that face the same way within 8 degrees and pass through each other by more than 3 mm. What lies in one
// plane is cover's work, not a crossing.
func crossings(tris []tri) (out []Cross) {
	const cell = 4.
	grid := map[[3]int][]int{}
	for i, t := range tris {
		if !t.baked {
			continue
		}
		var lo, hi [3]int
		for a := range 3 {
			lo[a] = int(math.Floor(min(t.p[0][a], t.p[1][a], t.p[2][a]) / cell))
			hi[a] = int(math.Floor(max(t.p[0][a], t.p[1][a], t.p[2][a]) / cell))
		}
		for x := lo[0]; x <= hi[0]; x++ {
			for y := lo[1]; y <= hi[1]; y++ {
				for z := lo[2]; z <= hi[2]; z++ {
					grid[[3]int{x, y, z}] = append(grid[[3]int{x, y, z}], i)
				}
			}
		}
	}
	seen := map[[2]int]bool{}
	worst := map[[2]int]Cross{}
	for _, list := range grid {
		for k, i := range list {
			for _, j := range list[k+1:] {
				a, b := tris[i], tris[j]
				if a.inst == b.inst || a.n.dot(b.n) < .99 || seen[[2]int{i, j}] {
					continue
				}
				seen[[2]int{i, j}] = true
				p := a.p[:]
				for s := range 3 { // (the part of a that is straight above or below b)
					d := b.n.cross(b.p[(s+1)%3].sub(b.p[s]))
					if p = half(p, d, b.p[s].dot(d)); len(p) < 3 {
						break
					}
				}
				if len(p) < 3 || area(p) < .02 {
					continue
				}
				lo, hi := math.Inf(1), math.Inf(-1)
				for _, q := range p {
					d := q.sub(b.p[0]).dot(b.n)
					lo, hi = min(lo, d), max(hi, d)
				}
				if lo > -.003 || hi < .003 {
					continue
				}
				key := [2]int{min(a.inst, b.inst), max(a.inst, b.inst)}
				c := worst[key]
				c.A, c.B = key[0], key[1]
				if c.Area += area(p); min(-lo, hi) > c.Deep {
					c.Deep, c.At = min(-lo, hi), middle(p)
				}
				worst[key] = c
			}
		}
	}
	for _, c := range worst {
		out = append(out, c)
	}
	slices.SortFunc(out, func(a, b Cross) int {
		return cmp.Or(-cmp.Compare(a.Deep, b.Deep), cmp.Compare(a.A, b.A), cmp.Compare(a.B, b.B))
	})
	return out
}

// walked is an error if a floor or stair cuts through another one by a centimeter or more where that can be seen, which is where they look different.
func (l *Look) walked(world []byte, tris []tri) error {
	var names []string
	for _, p := range kids(world) {
		if p.Tag == "inst" {
			names = append(names, name(lvl.Get(p.Body, "INFO"), "NAME"))
		}
	}
	names = append(names, "the terrain")
	fine := map[string]bool{}
	for _, n := range l.Fine {
		fine[strings.ToLower(n)] = true
	}
	var tops []tri
	looks := map[int]string{}
	for _, t := range tris {
		p := l.Textures[t.tex]
		if t.n[1] < .9 || p.Far || fine[names[t.inst-1]] {
			continue
		}
		tops = append(tops, t)
		looks[t.inst] = cmp.Or(p.Floor, p.Wall, t.tex)
	}
	var bad []string
	for _, c := range crossings(tops) {
		if c.Deep >= .01 && looks[c.A] != looks[c.B] {
			bad = append(bad, fmt.Sprintf("%s and %s at %s", names[c.A-1], names[c.B-1], c))
		}
	}
	if len(bad) > 0 {
		return fmt.Errorf("one floor shows through another: Move one of them, or look at the place (lab map) and put it into Fine\n%s", strings.Join(bad, "\n"))
	}
	return nil
}

func (c Cross) String() string {
	return fmt.Sprintf("%.1f, %.1f, %.1f: %.1f cm through, over %.1f square meters", c.At[0], c.At[1], c.At[2], 100*c.Deep, c.Area)
}
