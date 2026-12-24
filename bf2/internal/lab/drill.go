//go:build linux

package lab

import (
	"errors"
	"flag"
	"fmt"
	"io"
	"math"
	"slices"
	"strings"
	"sync"
	"text/tabwriter"
	"time"
)

// What every unit does in a drill. After each gadget it tries to shoot at once: a gadget that blocks the gun for long shows there.
const drillSteps = "wait 300ms, fire empty 9s, ready 45s, " + drillGadget + drillGadget + drillGadget +
	"switch, wait 600ms, fire empty 2s, ready 45s, switch, wait 600ms, " +
	"turn 180, forward 700ms, back 700ms, forward sprint 1s, wait 500ms, roll left, roll right, wait 500ms, jump, wait 1s, jetpack 1500ms, wait 2s"

// (the gun is emptied while the gadget still cools down: some do not load again then)
const drillGadget = "second, fire empty 2500ms, fire empty 8s, wait 5s, ready 45s, switch2, wait 300ms, "

// use is what a weapon did in a drill.
type use struct {
	unit, name string
	slot       int
	size       int
	clips      float64
	shots      int
	first      float64 // seconds from the key to the first shot
	every      float64 // between two shots
	reload     float64 // the longest time it was loading or too hot
	asked      float64 // the time that loading should take
	blocks     float64 // seconds after its use in which the main weapon did not shoot, although its key was held
	blocked    bool    // it did not shoot at all in that time
	free       int     // shots that took no round and no heat
	dry        float64 // the longest time the main weapon stood empty after its use, without loading
	loud       float64
}

type moving struct {
	unit                   string
	speed, sprint, roll    float64
	jump, jet, jetLoudness float64
	health                 float64
	died, fell             bool
}

func (l Lab) drill(args []string) error {
	var o tryOptions
	f := flag.NewFlagSet("lab drill", flag.ContinueOnError)
	f.SetOutput(l.Out)
	f.Var(&o.addons, "addon", "a built addon `folder` to play with, such as death_watch/build/addon/DWM")
	f.IntVar(&o.fps, "fps", 30, "steps in a second of the match")
	copies := f.Int("copies", 3, "games at once, each with its share of the units")
	full := f.Bool("all", false, "every number, not only what is out of line")
	fresh := f.Bool("fresh", false, "make the copies again, after the installed game has changed")
	f.Usage = func() {
		fmt.Fprintf(l.Out, "lab drill [options] <mission> [unit]...\nEvery unit of both teams (or the ones named) empties its guns, uses each gadget and shoots right after it, runs, rolls and flies.\nShows what is out of line next to the other units of the mission.\n\nOptions:\n")
		f.PrintDefaults()
	}
	if err := f.Parse(args); err != nil {
		return err
	}
	if f.NArg() < 1 || *copies < 1 || o.fps < 1 {
		return errors.New("lab drill [options] <mission> [unit]...: lab drill -h lists the options")
	}
	o.mission, o.first, o.safe = f.Arg(0), true, true
	steps, err := parseSteps(drillSteps)
	if err != nil {
		return err
	}
	for _, class := range f.Args()[1:] {
		o.units = append(o.units, tryUnit{class, steps})
	}
	if len(o.units) == 0 {
		o.units = []tryUnit{{"all", steps}}
	}
	dll, err := helperDLL()
	if err != nil {
		return err
	}
	began := time.Now()
	trials, errs := make([]trial, *copies), make([]error, *copies)
	var all sync.WaitGroup
	for i := range *copies {
		all.Add(1)
		go func() {
			defer all.Done()
			c, p := l, o
			c.Folder, p.share, p.shares = fmt.Sprintf("%s_try%d", l.Folder, i+1), i, *copies
			trials[i], errs[i] = c.perform(p, dll, *fresh)
		}()
	}
	all.Wait()
	var uses []use
	var moves []moving
	for _, t := range trials {
		for _, u := range t.units {
			a, m := u.measure(t.sound)
			uses, moves = append(uses, a...), append(moves, m)
		}
	}
	fmt.Fprintf(l.Out, "%s: %d units in %.0f seconds\n", o.mission, len(moves), time.Since(began).Seconds())
	if *full {
		table(l.Out, uses, moves)
	}
	found := judge(uses, moves)
	fmt.Fprintf(l.Out, "\nOut of line: %d\n", len(found))
	for _, line := range found {
		fmt.Fprintln(l.Out, "  "+line)
	}
	fmt.Fprintln(l.Out, "\nNot looked at: how it looks (lab try takes pictures), whether a sound is the right one, damage, and how bots use it (lab sim).")
	return errors.Join(errs...)
}

// measure finds out what each weapon did, and how the unit moves.
func (u unitTrial) measure(heard sound) ([]use, moving) {
	m := moving{unit: u.class, jetLoudness: silent, fell: u.fell}
	if len(u.moments) == 0 {
		return nil, m
	}
	byName := map[string]*use{}
	var order []string
	get := func(g *gun) *use {
		if byName[g.name] == nil {
			byName[g.name] = &use{unit: u.class, name: g.name, slot: g.slot, size: g.size, clips: g.clips, first: -1, every: -1, loud: silent}
			order = append(order, g.name)
		}
		return byName[g.name]
	}
	m.health = u.moments[0].health
	secondBegan, second := 0.0, ""
	for i, s := range u.steps {
		part := u.span(i)
		if len(part) < 2 {
			continue
		}
		a, b := part[0], part[len(part)-1]
		m.died = m.died || b.dead
		loud := loudness(heard.part(a.ms, b.ms, 0))
		speed, up := 0.0, 0.0
		for j := range part[1:] {
			p, q := part[j], part[j+1]
			if p.dead || q.dead {
				continue
			}
			if v := math.Hypot(q.x-p.x, q.z-p.z) / (q.ms - p.ms) * 1000; v < 60 {
				speed = max(speed, v)
			}
			up = max(up, q.y-a.y)
		}
		switch s.Name {
		case "forward 700ms":
			m.speed = speed
		case "back 700ms":
			m.speed = max(m.speed, speed)
		case "forward sprint 1s":
			m.sprint = speed
		case "roll left", "roll right":
			m.roll = max(m.roll, speed)
		case "jump":
			m.jump = up
		case "jetpack 1500ms":
			m.jet, m.jetLoudness = up, loud
		}
		if s.Name == "second" {
			second, secondBegan = "", a.ms
		}
		firstShot := -1.0
		for _, g := range a.guns {
			for j := 2; j < len(part); j++ {
				if free(part[j-2].gun(g.slot), part[j-1].gun(g.slot), part[j].gun(g.slot)) {
					get(&g).free++
					if strings.HasPrefix(s.Name, "fire") && firstShot < 0 {
						firstShot = part[j-2].ms
					}
				}
			}
			var times []float64
			fired, hot, longest, asked := 0, 0.0, 0.0, 0.0
			for j := 1; j < len(part); j++ {
				p, q := part[j-1].gun(g.slot), part[j].gun(g.slot)
				if q == nil {
					continue
				}
				if n := shots(p, q); n > 0 {
					fired += n
					times = append(times, part[j].ms)
				}
				if q.hot || q.state == reloading {
					hot += (part[j].ms - part[j-1].ms) / 1000
					if q.state == reloading {
						asked = q.length
					}
					longest = max(longest, hot, asked)
				} else {
					hot = 0
				}
			}
			if longest > 0 {
				w := get(&g)
				w.reload, w.asked = max(w.reload, longest), max(w.asked, asked)
			}
			if fired == 0 {
				continue
			}
			w := get(&g)
			w.shots += fired
			w.loud = max(w.loud, loud)
			if w.first < 0 {
				w.first = (times[0] - a.ms) / 1000
			}
			if len(times) > 3 && w.every < 0 {
				w.every = (times[len(times)-1] - times[0]) / float64(len(times)-1) / 1000
			}
			if strings.HasPrefix(s.Name, "fire") && (firstShot < 0 || times[0] < firstShot) && g.name != second {
				firstShot = times[0]
			}
			if s.Name == "second" || strings.HasPrefix(s.Name, "fire empty 2500") && firstShot != times[0] {
				second = g.name
			}
		}
		if s.Name == "fire empty 2500ms" && second != "" {
			w := byName[second]
			if firstShot < 0 {
				w.blocks, w.blocked = max(w.blocks, (b.ms-secondBegan)/1000), true
			} else {
				w.blocks = max(w.blocks, (firstShot-secondBegan)/1000)
			}
		}
	}
	// the main weapon, empty and not loading, although it has clips
	since, by := -1.0, ""
	for i, now := range u.moments {
		for _, g := range now.guns {
			if g.slot != 0 && g.state != idle && g.state != empty && i > 0 {
				if before := u.moments[i-1].gun(g.slot); before != nil && before.state == idle {
					by = g.name
				}
			}
		}
		main := now.gun(0)
		if main == nil || main.size <= 1 || main.rounds > 0.001 || main.clips <= 0 || main.state == reloading || by == "" {
			since = -1
			continue
		}
		if since < 0 {
			since = now.ms
		}
		if w := byName[by]; w != nil {
			w.dry = max(w.dry, (now.ms-since)/1000)
		}
	}
	var uses []use
	for _, name := range order {
		uses = append(uses, *byName[name])
	}
	return uses, m
}

func median(v []float64) float64 {
	if len(v) == 0 {
		return 0
	}
	v = slices.Sorted(slices.Values(v))
	return v[len(v)/2]
}

// flies is whether the unit has a jetpack: a Jedi jumps twice as high too, but makes no noise with it.
func (m moving) flies() bool {
	return m.jet > m.jump+1.5 && !strings.Contains(m.unit, "_hero_")
}

// judge lists what a person would trip over. The limits are for what stands out next to the other units, not for taste.
func judge(uses []use, moves []moving) []string {
	var found []string
	say := func(unit, format string, a ...any) { found = append(found, unit+": "+fmt.Sprintf(format, a...)) }
	var loud, jets []float64
	for _, w := range uses {
		if w.loud > silent {
			loud = append(loud, w.loud)
		}
	}
	for _, m := range moves {
		if m.fell {
			continue
		}
		if m.flies() {
			jets = append(jets, m.jetLoudness)
		}
	}
	for _, w := range uses {
		if w.free > 2 && w.shots == 0 && w.size > 0 {
			say(w.unit, "%s shoots without using a round or getting hot (%d times)", w.name, w.free)
		}
		if w.dry > 2 {
			say(w.unit, "the main weapon stood empty for %.1f s after %s, and did not load", w.dry, w.name)
		}
		if w.slot == 0 && w.asked > 0 && w.reload > w.asked+1.5 {
			say(w.unit, "%s took %.1f s to load, although it needs %.1f: a gadget with a long cooldown holds it up", w.name, w.reload, w.asked)
		} else if w.reload > 8 {
			say(w.unit, "%s takes %.1f s until it can be used again", w.name, w.reload)
		}
		if w.blocked {
			say(w.unit, "no shot from another weapon for %.1f s after %s", w.blocks, w.name)
		} else if w.blocks > 2.2 {
			say(w.unit, "the next shot comes only %.1f s after %s", w.blocks, w.name)
		}
		if w.first > 2 && w.size != 1 {
			say(w.unit, "%s shoots %.1f s after the key", w.name, w.first)
		}
		if w.shots > 0 && w.loud < median(loud)-15 {
			say(w.unit, "%s is very quiet: %.0f dB, the others %.0f", w.name, w.loud, median(loud))
		}
	}
	for _, m := range moves {
		if m.died {
			say(m.unit, "died in the drill")
		}
		if m.fell {
			say(m.unit, "fell off the map, so its speeds were not measured: try another map")
			continue
		}
		if m.sprint > 0 && m.sprint < m.speed*0.9 {
			say(m.unit, "sprints %.1f m/s, but runs %.1f", m.sprint, m.speed)
		}
		if m.flies() && m.jetLoudness < median(jets)-6 {
			say(m.unit, "its jetpack is very quiet: %.0f dB, the others %.0f", m.jetLoudness, median(jets))
		}
	}
	return found
}

func table(w io.Writer, uses []use, moves []moving) {
	t := tabwriter.NewWriter(w, 0, 4, 2, ' ', tabwriter.AlignRight)
	number := func(v float64) string {
		if v < 0 {
			return "-"
		}
		return fmt.Sprintf("%.2f", v)
	}
	fmt.Fprint(t, "\nunit\tweapon\tclip\tshots\tfirst after s\ts between\treload s\tblocks s\tdB\t\n")
	for _, u := range uses {
		size := fmt.Sprint(u.size)
		if u.size <= 0 || u.size == math.MaxInt32 {
			size = "-"
		}
		fmt.Fprintf(t, "%s\t%s\t%s\t%d\t%s\t%s\t%s\t%s\t%.0f\t\n", u.unit, u.name, size, u.shots, number(u.first), number(u.every), number(u.reload), number(u.blocks), u.loud)
	}
	fmt.Fprint(t, "\nunit\thealth\tm/s\tsprint\troll\tjump m\tjet m\tjet dB\t\n")
	for _, m := range moves {
		fmt.Fprintf(t, "%s\t%.0f\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\t%.0f\t\n", m.unit, m.health, m.speed, m.sprint, m.roll, m.jump, m.jet, m.jetLoudness)
	}
	t.Flush()
}
