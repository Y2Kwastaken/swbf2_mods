package main

import (
	"fmt"
	"slices"
	"strings"
	"testing"
)

// The ground of a small map, 1 meter to a step: "." a place, higher by the number (in half meters), with walks between neighbors that are no more than one apart.
func smallGround(rows ...string) string {
	var b strings.Builder
	at := map[[2]int]int{}
	high := map[[2]int]float64{}
	n := 0
	for z, row := range rows {
		for x, c := range row {
			if c == ' ' {
				continue
			}
			kind := 0
			if c == 'S' {
				kind = spawned
			}
			if c >= '1' && c <= '9' {
				high[[2]int{x, z}] = float64(c-'0') * 0.3
			}
			at[[2]int{x, z}] = n
			fmt.Fprintf(&b, "C\t%d\t%.2f\t%.2f\t%.2f\t%d\n", n, float64(x)+0.5, high[[2]int{x, z}], float64(z)+0.5, kind)
			n++
		}
	}
	for z, row := range rows {
		for x := range row {
			from, ok := at[[2]int{x, z}]
			if !ok {
				continue
			}
			for _, d := range [][2]int{{0, 1}, {1, 0}, {0, -1}, {-1, 0}} {
				k := [2]int{x + d[0], z + d[1]}
				to, ok := at[k]
				up := high[k] - high[[2]int{x, z}]
				switch {
				case !ok:
					fmt.Fprintf(&b, "E\t%d\t-1\tb\t0\t0\t0\t0\n", from)
				case up > 0.5: // (too high even for a jump)
				case up > 0.2:
					fmt.Fprintf(&b, "E\t%d\t%d\tj\t0\t0\t0\t0\n", from, to)
				default:
					fmt.Fprintf(&b, "E\t%d\t%d\tw\t0\t0\t0\t0\n", from, to)
				}
			}
		}
	}
	return b.String()
}

func TestGround(t *testing.T) {
	kinds := func(g *ground) (all []string) {
		for _, f := range g.faults() {
			all = append(all, f.kind)
		}
		return all
	}
	flat := strings.Repeat(".", 20)
	for _, c := range []struct {
		name, text string
		want       []string
	}{
		{"a flat field", smallGround("S..................S", flat, flat) + "X\t60\t1\n", nil},
		{"a pit", smallGround("S.99999999999", "..99.....9999", "..99.....9999", "..99999999999") + "E\t1\t18\tw\t0\t0\t0\t0\nX\t60\t1\n", []string{faultTrap}},
		{"a room of its own", smallGround("SSS.. S", "..... .", "..... .") + "X\t18\t1\n", []string{faultSpawn}},
		{"the same, but not finished", smallGround("SSS.. S", "..... .", "..... ."), []string{faultSpawn}},
		{"a step", smallGround("S"+strings.Repeat(".", 11)+strings.Repeat("1", 12)) + "X\t24\t1\n", []string{faultStep}},
		{"a hole", smallGround("S....", ".....") + "E\t7\t-1\tf\t0\t0\t0\t0\nX\t10\t1\n", []string{faultFall}},
		{"a path into a wall", smallGround("S....  ....", ".....  ....") + "N\t0\t1.5\t0\t0.5\t1\nN\t1\t9.5\t0\t0.5\t1\nA\t0\t1\t1\t1\nX\t18\t1\n", []string{faultPath}},
		{"a path with a jump in it", smallGround("S....  ....", ".....  ....") + "N\t0\t1.5\t0\t0.5\t1\nN\t1\t9.5\t0\t0.5\t1\nA\t0\t1\t1\t2\nX\t18\t1\n", nil},
	} {
		if got := kinds(parseGround(c.text, 1000)); !slices.Equal(got, c.want) {
			t.Errorf("%s: %q, not %q", c.name, got, c.want)
		}
	}
	// (somebody has yet to go on from there: that room may have a door)
	if got := kinds(parseGround(smallGround("SSS..", ".....")+"C\t10\t20.5\t0\t0.5\t1\n", 1000)); got != nil {
		t.Errorf("not explored: %q", got)
	}
}

func TestSpread(t *testing.T) {
	g := parseGround(smallGround("S..................."), 1000)
	some := g.spread(3)
	if len(some) != 3 || some[0].x != 0.5 || some[1].x != 19.5 || some[2].x < 9 || some[2].x > 11 {
		t.Errorf("%v", some)
	}
}
