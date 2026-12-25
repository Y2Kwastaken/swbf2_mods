package main

import (
	"fmt"
	"math"
	"slices"
	"strconv"
	"strings"
)

// gun is what a weapon of the player was like in one moment.
type gun struct {
	slot   int
	name   string
	chosen bool
	state  int
	time   float64 // seconds in this state
	length float64 // how long the state takes
	rounds float64 // left, all clips together would be size*(rounds+clips)
	clips  float64
	size   int
	energy float64
	hot    bool
	melee  bool
}

// moment is one picture of the game: 1/30 of a second, or whatever -fps says.
type moment struct {
	ms      float64
	op      int
	dead    bool
	x, y, z float64
	yaw     float64
	health  float64
	guns    []gun
}

// hit is what is left of the target after something hit it.
type hit struct {
	ms     float64
	op     int
	weapon string // "": it has just been put there
	left   float64
}

type shot struct {
	ms     float64
	op, no int
}

// tried is what one unit did.
type tried struct {
	moments  []moment
	begins   []float64 // when each op began, on the real clock, in ms
	pictures []shot
	hits     []hit
}

// The states of a weapon in the program (weapon + 0xb0).
const (
	idle = iota
	firing
	firing2
	charging
	reloading
	overheated
	empty
)

// parseTrace reads lab_trace.txt of dll/player.c: what the units did, in their order, and when the sound begins.
func parseTrace(text string) (units []tried, soundStart float64, err error) {
	number := func(s string) float64 { f, _ := strconv.ParseFloat(s, 64); return f }
	for _, line := range strings.Split(text, "\n") {
		f := strings.Split(strings.TrimRight(line, "\r"), "\t")
		if f[0] == "E" {
			return nil, 0, fmt.Errorf("%s", f[1])
		}
		if f[0] == "S" {
			soundStart = number(f[1])
		}
		if len(f) < 5 {
			continue // (the last line may be half a one)
		}
		unit, _ := strconv.Atoi(f[2])
		op, _ := strconv.Atoi(f[3])
		for unit > len(units) {
			units = append(units, tried{})
		}
		if unit < 1 {
			continue
		}
		u := &units[unit-1]
		if f[0] == "P" {
			no, _ := strconv.Atoi(f[4])
			u.pictures = append(u.pictures, shot{number(f[1]), op, no})
			continue
		}
		if f[0] == "R" {
			for op >= len(u.begins) {
				u.begins = append(u.begins, 0)
			}
			u.begins[op] = number(f[4]) / 1000
			continue
		}
		if f[0] == "H" {
			if len(f) > 5 {
				u.hits = append(u.hits, hit{number(f[1]), op, f[4], number(f[5])})
			}
			continue
		}
		m := moment{ms: number(f[1]), op: op, dead: f[4] == "dead"}
		if !m.dead {
			if len(f) < 9 {
				continue
			}
			m.x, m.y, m.z, m.yaw, m.health = number(f[4]), number(f[5]), number(f[6]), number(f[7]), number(f[8])
			for _, one := range f[9:] {
				g := strings.Split(one, ",")
				if len(g) != 12 {
					continue
				}
				slot, _ := strconv.Atoi(g[0])
				state, _ := strconv.Atoi(g[3])
				size, _ := strconv.Atoi(g[8])
				m.guns = append(m.guns, gun{slot, g[1], g[2] == "1", state, number(g[4]), number(g[5]), number(g[6]), number(g[7]), size, number(g[9]), g[10] == "1", g[11] == "1"})
			}
		}
		u.moments = append(u.moments, m)
	}
	return units, soundStart, nil
}

func (m moment) gun(slot int) *gun {
	for i := range m.guns {
		if m.guns[i].slot == slot {
			return &m.guns[i]
		}
	}
	return nil
}

// harm is what a weapon did to the target: the damage, how often, and when.
type harm struct {
	weapon string
	total  float64
	times  []float64 // ms
	each   []float64
}

func (t tried) harms() (all []*harm) {
	left := 0.0
	for _, h := range t.hits {
		lost := left - h.left
		left = h.left
		if h.weapon == "" || lost <= 0 {
			continue
		}
		i := slices.IndexFunc(all, func(o *harm) bool { return o.weapon == h.weapon })
		if i < 0 {
			i = len(all)
			all = append(all, &harm{weapon: h.weapon})
		}
		all[i].total += lost
		all[i].times, all[i].each = append(all[i].times, h.ms), append(all[i].each, lost)
	}
	return all
}

// kills is how long after its first hit it had done so much damage; -1 if it never did.
func (h harm) kills(health float64) float64 {
	sum := 0.0
	for i, d := range h.each {
		if sum += d; sum >= health {
			return (h.times[i] - h.times[0]) / 1000
		}
	}
	return -1
}

// free is a shot that took nothing: the weapon has fired, and nothing got less.
func free(a, b, after *gun) bool {
	return a != nil && b != nil && after != nil && !b.melee && a.state == firing && b.state == idle && after.rounds == a.rounds && after.clips == a.clips && after.energy >= a.energy && !after.hot
}

// shots is how many rounds or how much energy a weapon used between two moments. (A new clip in between is not a shot.)
func shots(a, b *gun) int {
	if a == nil || b == nil || a.name != b.name {
		return 0
	}
	if b.melee {
		if b.state == firing && a.state != firing {
			return 1 // (a swing)
		}
		return 0
	}
	if a.size > 0 && a.rounds > b.rounds {
		if b.state == reloading && b.rounds < 0.001 && a.rounds*float64(a.size) > 1.5 {
			return 0 // (the reload key throws the clip away)
		}
		return int(math.Round((a.rounds - b.rounds) * float64(a.size)))
	}
	if b.energy < a.energy-0.001 && b.state != idle {
		return 1
	}
	return 0
}
