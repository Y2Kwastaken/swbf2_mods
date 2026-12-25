package main

import (
	"fmt"
	"slices"
	"strconv"
	"strings"
	"time"
)

// The game's default keys, for soldiers and Jedi: the lab goes into a match before the player's profile is read. 256 and up are the mouse's buttons.
var keys = map[string]int{
	"forward": 17, "back": 31, "left": 30, "right": 32, "sprint": 42, "jump": 57, "crouch": 46, "roll": 56,
	"fire": 256, "second": 257, "power": 257, "block": 33, "reload": 19, "zoom": 44, "switch": 2, "switch2": 3, "lock": 16, "view": 47, "use": 18,
}

var directions = []string{"forward", "back", "left", "right", "sprint"}

const stepsHelp = `Steps, with commas between them:
  forward back left right sprint crouch zoom block lock use view     hold it: "forward 2s", "forward sprint 1s"
  fire, second (grenade, gadget), power (of a Jedi), reload          press it once: "fire", "fire x5"; or hold it: "fire 2s"; "fire empty" presses it until the clip is
  switch (main weapon), switch2 (second weapon or power)
  roll left, jump forward sprint                                     runs that way, does it, and goes on (alone: on the spot)
  jetpack 2s                                                         jumps, and holds the key for so long
  turn 90, look 20                                                   degrees to the right, degrees up
  see front (side, back; or an angle: see 45)                        the camera looks at the unit from there; "see off" ends it
  picture                                                            takes one
  ready                                                              waits until every weapon can be used again ("ready 60s": at most so long; 40 without)
  target 6, aim                                                      an enemy stands still 6 meters away ("target 0": gone); the player looks at it. Shows the damage
  wait 1s`

// Step is one thing the player does, as it was asked for, with the ops for dll/player.c.
type Step struct {
	Name string
	ops  []string
}

func hold(d time.Duration, codes ...int) string {
	op := fmt.Sprintf("H %d", d.Milliseconds())
	for _, c := range codes {
		op += " " + strconv.Itoa(c)
	}
	return op
}

const (
	tap = 130 * time.Millisecond
	gap = 100 * time.Millisecond
)

// parseSteps reads "forward 1s, roll left, fire empty".
func parseSteps(text string) ([]Step, error) {
	var steps []Step
	for _, part := range strings.Split(text, ",") {
		name := strings.Join(strings.Fields(strings.ReplaceAll(part, "+", " ")), " ")
		if name == "" {
			continue
		}
		ops, err := parseStep(strings.Fields(name))
		if err != nil {
			return nil, fmt.Errorf("the step %q: %w", name, err)
		}
		steps = append(steps, Step{name, ops})
	}
	if len(steps) == 0 {
		return nil, fmt.Errorf("no steps in %q", text)
	}
	return steps, nil
}

func parseStep(words []string) ([]string, error) {
	var length time.Duration
	var move, press []int
	var moves bool
	times, until := 1, false
	first := words[0]
	if first == "turn" || first == "look" {
		if len(words) != 2 {
			return nil, fmt.Errorf("it needs an angle: %s 90", first)
		}
		angle, err := strconv.ParseFloat(words[1], 64)
		if err != nil {
			return nil, err
		}
		if first == "turn" {
			return []string{fmt.Sprintf("T %g 0", angle)}, nil
		}
		return []string{fmt.Sprintf("T 0 %g", angle)}, nil
	}
	if first == "aim" && len(words) == 1 {
		return []string{"A"}, nil
	}
	if first == "target" {
		if len(words) != 2 {
			return nil, fmt.Errorf("it needs a distance: target 6")
		}
		away, err := strconv.ParseFloat(words[1], 64)
		if err != nil {
			return nil, err
		}
		return []string{fmt.Sprintf("D %g", away), hold(600 * time.Millisecond)}, nil
	}
	if first == "picture" && len(words) == 1 {
		return []string{"P"}, nil
	}
	if first == "see" {
		if len(words) != 2 {
			return nil, fmt.Errorf("it needs a side: see front")
		}
		if words[1] == "off" {
			return []string{"C 0 0 0", hold(gap)}, nil
		}
		angle, known := map[string]float64{"front": 0, "side": 90, "back": 180}[words[1]]
		if !known {
			var err error
			if angle, err = strconv.ParseFloat(words[1], 64); err != nil {
				return nil, err
			}
		}
		return []string{fmt.Sprintf("C %g -0.1 2.6", angle), hold(gap)}, nil
	}
	for i, w := range words {
		n, isNumber := strings.CutPrefix(w, "x")
		if d, err := time.ParseDuration(w); err == nil {
			length = d
		} else if c, err := strconv.Atoi(n); isNumber && err == nil && c > 0 && c <= 50 {
			times = c
		} else if w == "empty" {
			until = true
		} else if i == 0 && (w == "wait" || w == "ready" || w == "jetpack") {
			continue
		} else if code, ok := keys[w]; ok {
			if slices.Contains(directions, w) {
				move = append(move, code)
			} else {
				press = append(press, code)
				moves = moves || w == "roll" || w == "jump"
			}
		} else {
			return nil, fmt.Errorf("%q is not known. %s", w, stepsHelp)
		}
	}
	if len(move)+len(press) > 8 {
		return nil, fmt.Errorf("8 keys at once are the most")
	}
	or := func(d time.Duration) time.Duration {
		if length > 0 {
			return length
		}
		return d
	}
	both := append(slices.Clone(move), press...)
	var ops []string
	switch {
	case first == "wait":
		return []string{hold(or(time.Second))}, nil
	case first == "ready":
		return []string{fmt.Sprintf("R %d", or(40*time.Second).Milliseconds())}, nil
	case first == "jetpack":
		jump := append(slices.Clone(both), keys["jump"])
		return []string{hold(tap, jump...), hold(gap, both...), hold(or(time.Second), jump...), hold(gap)}, nil
	case until:
		op := hold(or(20*time.Second), both...)
		return []string{"U" + op[1:], hold(gap)}, nil
	case moves && len(move) > 0:
		return []string{hold(350*time.Millisecond, move...), hold(tap, both...), hold(or(700*time.Millisecond), move...), hold(gap)}, nil
	case moves:
		return []string{hold(tap, both...), hold(or(800 * time.Millisecond))}, nil
	}
	for range times {
		ops = append(ops, hold(or(tap), both...), hold(gap))
	}
	return ops, nil
}
