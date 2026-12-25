package main

import (
	"cmp"
	"fmt"
	"math"
	"slices"
	"strconv"
	"strings"
)

type spot struct{ x, y, z float64 }

func (a spot) flat(b spot) float64 { return math.Hypot(a.x-b.x, a.z-b.z) }
func (a spot) String() string      { return fmt.Sprintf("%.1f,%.1f,%.1f", a.x, a.y, a.z) }

// ground is what dll/walk.c found out: the places that a soldier can stand on, and what came of every try to go from one to the next.
type ground struct {
	size    float64
	places  []spot
	kinds   []int // of each place
	walks   [][]int
	jumps   [][]int
	back    [][]int  // from where each place is reached, in one step or jump
	blocked [][]spot // where each place's blocked steps ended
	falls   []spot   // where somebody stepped off and never landed
	deaths  []spot
	nodes   []node // of the bots' paths
	arcs    []arc
	tried   []bool // all that is around it is known
	full    bool   // it stopped at the limit
	whole   bool   // it came to the end
}

type node struct {
	spot
	radius float64
}

type arc struct{ a, b, types, flags int }

const (
	found = iota
	spawned
	post
	outside = 8 // (added to the others)
)

// The flags of an arc between two of the bots' nodes, and the kind of unit in its types.
const (
	oneWay  = 1
	jumped  = 2
	jetted  = 4
	soldier = 1
)

func parseGround(text string, most int) *ground {
	g := &ground{size: 1}
	rim := map[int]bool{}
	for _, line := range strings.Split(text, "\n") {
		f := strings.Split(strings.TrimRight(line, "\r"), "\t")
		n := make([]float64, len(f))
		for i := range f {
			n[i], _ = strconv.ParseFloat(f[i], 64)
		}
		whole := func(i int) int { return int(n[i]) }
		switch {
		case f[0] == "C" && len(f) == 6:
			g.places = append(g.places, spot{n[2], n[3], n[4]})
			g.kinds = append(g.kinds, whole(5))
			g.walks, g.jumps, g.blocked, g.tried = append(g.walks, nil), append(g.jumps, nil), append(g.blocked, nil), append(g.tried, false)
		case f[0] == "K" && len(f) == 3 && whole(1) < len(g.kinds):
			g.kinds[whole(1)] = whole(2)
		case f[0] == "N" && len(f) == 6:
			g.nodes = append(g.nodes, node{spot{n[2], n[3], n[4]}, n[5]})
		case f[0] == "A" && len(f) == 5:
			g.arcs = append(g.arcs, arc{whole(1), whole(2), whole(3), whole(4)})
		case f[0] == "S" && len(f) == 2:
			g.size = n[1]
		case f[0] == "X":
			g.whole = true
		case f[0] == "E" && len(f) == 8 && whole(1) < len(g.places) && whole(2) < len(g.places):
			from, to, at := whole(1), whole(2), spot{n[4], n[5], n[6]}
			if to < 0 && (f[3] == "w" || f[3] == "j") {
				rim[from] = true // (there was no more room for the place it leads to)
			}
			g.tried[from] = !rim[from]
			switch {
			case f[3] == "b":
				g.blocked[from] = append(g.blocked[from], at)
			case f[3] == "f":
				g.falls = append(g.falls, g.places[from])
			case f[3] == "d":
				g.deaths = append(g.deaths, at)
			case to < 0:
			case f[3] == "w":
				g.walks[from] = append(g.walks[from], to)
			case f[3] == "j":
				g.jumps[from] = append(g.jumps[from], to)
			}
		}
	}
	g.full = len(g.places) >= most
	g.back = make([][]int, len(g.places))
	for i := range g.places {
		for _, to := range g.next(i, true) {
			g.back[to] = append(g.back[to], i)
		}
	}
	return g
}

// next is where one gets from a place, on foot and with jumps.
func (g *ground) next(i int, jump bool) []int {
	if !jump {
		return g.walks[i]
	}
	return append(slices.Clip(g.walks[i]), g.jumps[i]...)
}

// reach marks what one gets to from these places; back turns every step round.
func (g *ground) reach(from []int, back bool) []bool {
	seen := make([]bool, len(g.places))
	steps := func(i int) []int { return g.next(i, true) }
	if back {
		steps = func(i int) []int { return g.back[i] }
	}
	todo := slices.Clone(from)
	for _, i := range todo {
		seen[i] = true
	}
	for len(todo) > 0 {
		i := todo[len(todo)-1]
		todo = todo[:len(todo)-1]
		for _, to := range steps(i) {
			if !seen[to] {
				seen[to] = true
				todo = append(todo, to)
			}
		}
	}
	return seen
}

// main is the ground that the match is played on: places from each of which one gets to all others, and of these the one with the most spawns, posts and ground.
func (g *ground) main() []bool {
	of := make([]int, len(g.places)) // the part that each place is in, from 1
	order := g.finished()
	parts := 0
	for _, i := range slices.Backward(order) {
		if of[i] != 0 {
			continue
		}
		parts++
		of[i] = parts
		for todo := []int{i}; len(todo) > 0; {
			at := todo[len(todo)-1]
			todo = todo[:len(todo)-1]
			for _, n := range g.back[at] {
				if of[n] == 0 {
					of[n] = parts
					todo = append(todo, n)
				}
			}
		}
	}
	size, from := make([]int, parts+1), make([]int, parts+1)
	for _, p := range of {
		size[p]++
	}
	for i, k := range g.kinds {
		if k != spawned && k != post {
			continue
		}
		hit := map[int]bool{of[i]: true} // (nobody may ever come back to exactly the place where somebody spawned)
		for _, n := range g.next(i, true) {
			hit[of[n]] = true
		}
		for p := range hit {
			from[p]++
		}
	}
	best := 0
	for p := 1; p <= parts; p++ {
		if from[p]*size[p] > from[best]*size[best] {
			best = p
		}
	}
	main := make([]bool, len(g.places))
	for i, p := range of {
		main[i] = best > 0 && p == best
	}
	return main
}

// finished lists the places in the order in which a walk through all of them is done with them.
func (g *ground) finished() (order []int) {
	next := make([]int, len(g.places)) // the way to try next
	seen := make([]bool, len(g.places))
	for i := range g.places {
		if seen[i] {
			continue
		}
		seen[i] = true
		for path := []int{i}; len(path) > 0; {
			at := path[len(path)-1]
			if next[at] == len(g.walks[at])+len(g.jumps[at]) {
				order = append(order, at)
				path = path[:len(path)-1]
				continue
			}
			var to int
			if n := next[at]; n < len(g.walks[at]) {
				to = g.walks[at][n]
			} else {
				to = g.jumps[at][n-len(g.walks[at])]
			}
			next[at]++
			if !seen[to] {
				seen[to] = true
				path = append(path, to)
			}
		}
	}
	return order
}

// way is how far it is on foot from one place to another, up to a limit.
func (g *ground) way(from, to int, limit float64) float64 {
	far := map[int]float64{from: 0}
	todo := []int{from} // (steps are nearly equally long, so this is close enough to the shortest way)
	for len(todo) > 0 {
		i := todo[0]
		todo = todo[1:]
		if i == to {
			return far[i]
		}
		if far[i] > limit {
			continue
		}
		for _, n := range g.walks[i] {
			if _, ok := far[n]; !ok {
				far[n] = far[i] + g.places[i].flat(g.places[n])
				todo = append(todo, n)
			}
		}
	}
	return math.Inf(1)
}

// together puts places in groups that lie next to each other, the largest first.
func (g *ground) together(all []int) (groups [][]int) {
	at := map[[2]int][]int{}
	key := func(p spot) [2]int { return [2]int{int(math.Floor(p.x / g.size)), int(math.Floor(p.z / g.size))} }
	in := map[int]bool{}
	for _, i := range all {
		if !in[i] {
			in[i] = true
			at[key(g.places[i])] = append(at[key(g.places[i])], i)
		}
	}
	for _, i := range all {
		if !in[i] {
			continue
		}
		in[i] = false
		group := []int{i}
		for k := 0; k < len(group); k++ {
			c := key(g.places[group[k]])
			for dx := -1; dx <= 1; dx++ {
				for dz := -1; dz <= 1; dz++ {
					for _, n := range at[[2]int{c[0] + dx, c[1] + dz}] {
						if in[n] && math.Abs(g.places[n].y-g.places[group[k]].y) < 1.5 {
							in[n] = false
							group = append(group, n)
						}
					}
				}
			}
		}
		groups = append(groups, group)
	}
	slices.SortStableFunc(groups, func(a, b []int) int { return len(b) - len(a) })
	return groups
}

// fault is something about the ground that a player would trip over.
type fault struct {
	kind   string
	at     spot
	detail string
	weight float64 // the largest first
}

const (
	faultSpawn = "nobody gets out"
	faultPost  = "nobody gets there"
	faultFall  = "falls forever"
	faultTrap  = "no way back out"
	faultPath  = "bots cannot walk their path"
	faultStep  = "only with a jump"
)

func (g *ground) faults() (all []fault) {
	add := func(kind string, at spot, weight float64, format string, a ...any) {
		all = append(all, fault{kind, at, fmt.Sprintf(format, a...), weight})
	}
	main := g.main()
	var starts, cut []int
	for i := range g.places {
		if main[i] {
			starts = append(starts, i)
		}
	}
	reached, out := g.reach(starts, false), g.reach(starts, true)
	for i, k := range g.kinds {
		if (k == spawned || k == post) && !main[i] {
			cut = append(cut, i)
		}
	}
	// (where the test did not come to the end, a place is only cut off when all around it was tried)
	knows := func(i int) bool {
		if !g.full && g.whole {
			return true
		}
		for j, in := range g.reach([]int{i}, false) {
			if in && !g.tried[j] {
				return false
			}
		}
		return true
	}
	for _, group := range g.together(cut) {
		if !knows(group[0]) {
			continue
		}
		at := g.places[group[0]]
		switch {
		case slices.ContainsFunc(group, func(i int) bool { return g.kinds[i] == spawned && !out[i] }):
			add(faultSpawn, at, 100, "a soldier spawns there, and that place is cut off from where the others play")
		case !reached[group[0]] && len(g.places) > 0 && !g.near(at, starts, 5):
			add(faultPost, at, 90, "a command post, cut off from where the others play")
		}
	}

	// off the edge of the world
	var falls []int
	for _, p := range g.falls {
		if i := g.nearest(p, 0.1); i >= 0 && reached[i] {
			falls = append(falls, i)
		}
	}
	for _, group := range g.together(falls) {
		add(faultFall, g.places[group[0]], 50+float64(len(group)), "stepping off there, along %d places", len(group))
	}

	// in, and not out again
	var traps []int
	for i := range g.places {
		if reached[i] && !main[i] && g.kinds[i] < outside {
			traps = append(traps, i)
		}
	}
	dies := map[int]bool{}
	for _, p := range g.deaths {
		if i := g.nearest(p, 3); i >= 0 {
			dies[i] = true
		}
	}
	for _, group := range g.together(traps) {
		if slices.ContainsFunc(group, func(i int) bool { return dies[i] }) || !knows(group[0]) {
			continue // (one dies there: a pit)
		}
		if float64(len(group))*g.size*g.size < 4 {
			continue // (a gap behind a wall)
		}
		low := g.places[group[0]]
		for _, i := range group {
			if g.places[i].y < low.y {
				low = g.places[i]
			}
		}
		var ways []spot // in from the main ground
		for _, i := range group {
			for _, from := range g.back[i] {
				if main[from] {
					ways = append(ways, g.places[from])
				}
			}
		}
		text := fmt.Sprintf("one gets in, but not back: %.0f square meters", float64(len(group))*g.size*g.size)
		if len(ways) > 0 {
			slices.SortFunc(ways, func(a, b spot) int { return cmp.Compare(a.y, b.y) })
			text += fmt.Sprintf(", at %d places such as %s", len(ways), ways[0])
		}
		add(faultTrap, low, float64(len(group)), "%s", text)
	}

	// the bots' paths
	for _, a := range g.arcs {
		if a.types&soldier == 0 || a.flags&(jumped|jetted) != 0 || a.a >= len(g.nodes) || a.b >= len(g.nodes) {
			continue
		}
		ways := [][2]int{{a.a, a.b}, {a.b, a.a}}
		if a.flags&oneWay != 0 {
			ways = ways[:1]
		}
		for _, w := range ways {
			if at, ok := g.along(g.nodes[w[0]], g.nodes[w[1]]); !ok {
				add(faultPath, at, 30, "from %s to %s they get stuck here", g.nodes[w[0]].spot, g.nodes[w[1]].spot)
			}
		}
	}

	// a step that is a little too high
	var steps []int
	saves := map[int]float64{}
	for i := range g.places {
		if !main[i] {
			continue
		}
		for _, to := range g.jumps[i] {
			up := g.places[to].y - g.places[i].y
			if !main[to] || up < 0.1 || up > 0.45 {
				continue
			}
			if round := g.way(i, to, 15); round > 15 {
				steps = append(steps, i)
				saves[i] = up
			}
		}
	}
	for _, group := range g.together(steps) {
		up := 0.0
		for _, i := range group {
			up = max(up, saves[i])
		}
		add(faultStep, g.places[group[0]], float64(len(group))/10, "%d places; it is %.0f cm up, and on foot one has to go round", len(group), up*100)
	}
	slices.SortStableFunc(all, func(a, b fault) int { return int(math.Copysign(1, b.weight-a.weight)) })
	return all
}

func (g *ground) nearest(p spot, within float64) int {
	best := -1
	for i, q := range g.places {
		if d := math.Hypot(p.flat(q), p.y-q.y); d <= within {
			best, within = i, d
		}
	}
	return best
}

func (g *ground) near(p spot, some []int, within float64) bool {
	return slices.ContainsFunc(some, func(i int) bool { return p.flat(g.places[i]) < within && math.Abs(p.y-g.places[i].y) < 2 })
}

// along is whether one can walk from a node to the next inside of the path between them, and if not, the closest that one gets.
func (g *ground) along(a, b node) (spot, bool) {
	dx, dz := b.x-a.x, b.z-a.z
	long := math.Hypot(dx, dz)
	inside := func(p spot) bool {
		t := 0.0
		if long > 0 {
			t = min(1, max(0, ((p.x-a.x)*dx+(p.z-a.z)*dz)/(long*long)))
		}
		return p.flat(spot{a.x + t*dx, 0, a.z + t*dz}) < (1-t)*a.radius+t*b.radius+1.5*g.size
	}
	// (a node's own height is often off by some meters: the floor that is closest to it counts)
	ends := func(n node) map[int]bool {
		in, level := map[int]bool{}, math.Inf(1)
		for _, p := range g.places {
			if p.flat(n.spot) < max(n.radius, g.size) && math.Abs(p.y-n.y) < math.Abs(level) {
				level = p.y - n.y
			}
		}
		for i, p := range g.places {
			in[i] = p.flat(n.spot) < max(n.radius, g.size) && math.Abs(p.y-n.y-level) < 1.5
		}
		return in
	}
	seen, there := map[int]bool{}, ends(b)
	var todo []int
	for i, in := range ends(a) {
		if in {
			seen[i] = true
			todo = append(todo, i)
		}
	}
	if len(todo) == 0 {
		return a.spot, false
	}
	best := g.places[todo[0]]
	for len(todo) > 0 {
		i := todo[0]
		todo = todo[1:]
		p := g.places[i]
		if there[i] || !g.tried[i] && (g.full || !g.whole) {
			return p, true
		}
		if p.flat(b.spot) < best.flat(b.spot) {
			best = p
		}
		for _, n := range g.walks[i] {
			if !seen[n] && inside(g.places[n]) {
				seen[n] = true
				todo = append(todo, n)
			}
		}
	}
	return best, false
}

// spread picks so many places all over the ground, as far from each other as possible.
func (g *ground) spread(n int) (some []spot) {
	main := g.main()
	far := make([]float64, len(g.places))
	next := -1
	for i := range far {
		far[i] = math.Inf(1)
		if main[i] && next < 0 {
			next = i
		}
	}
	for next >= 0 && len(some) < n {
		at := g.places[next]
		some = append(some, at)
		next = -1
		most := 2 * g.size
		for i, p := range g.places {
			if !main[i] {
				continue
			}
			if far[i] = min(far[i], math.Hypot(p.flat(at), 3*(p.y-at.y))); far[i] > most {
				next, most = i, far[i]
			}
		}
	}
	return some
}
