//go:build linux

package main

import (
	_ "embed"
	"errors"
	"flag"
	"fmt"
	"image"
	"io"
	"math"
	"os"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
	"sync"
	"time"
)

//go:embed try.lua
var tryScript string

type tryOptions struct {
	mission       string
	addons        pairs
	against       string
	bots, first   bool
	draws         bool     // although there is no time between pictures
	by            float64  // lab map: how far the camera moves between two pictures
	hold          int      // lab map -fps: look at each view for so many ms, and take no pictures
	views         []string // lab map: "x,y,z,x,y,z"; not nil: a tour of the map
	quiet, safe   bool
	fps           int
	every         time.Duration
	most          int
	width, height int
	folder        string
	at            []float64 // x, y, z, x, z: where the player stands, and where it looks
	units         []tryUnit
	share, shares int // which part of "all" this copy does
}

type tryUnit struct {
	class string // or "all"
	steps []Step
}

// trial is what came out of one run of the game.
type trial struct {
	name  string // of the build
	units []unitTrial
	sound sound
	views []string // their names, for lab map
	lost  []lost   // looked for and not found
}

type unitTrial struct {
	class string
	team  string
	steps []Step
	fell  bool // off the map, and was put back
	tried
}

func (l Lab) try(args []string) error {
	var o tryOptions
	f := flag.NewFlagSet("lab try", flag.ContinueOnError)
	f.SetOutput(l.Out)
	f.Var(&o.addons, "addon", "a built addon `folder` to play with, such as death_watch/build/addon/DWM")
	f.StringVar(&o.against, "against", "", "the same addon in an older build, a `folder` with the same name: both are played, and their pictures put together")
	f.BoolVar(&o.bots, "bots", false, "leave the bots in the match. Without them nobody shoots at the player")
	f.BoolVar(&o.first, "first", false, "the first person's view")
	f.BoolVar(&o.quiet, "quiet", false, "no sound: a little faster")
	f.BoolVar(&o.safe, "safe", false, "the player cannot die")
	f.IntVar(&o.fps, "fps", 30, "steps in a second of the match")
	f.DurationVar(&o.every, "every", 200*time.Millisecond, "the time between two pictures; 0 takes none")
	f.IntVar(&o.most, "most", 8, "pictures of one step: a long one gets them further apart")
	f.IntVar(&o.width, "width", 480, "of a picture, in pixels")
	f.StringVar(&o.folder, "out", "", "the `folder` for the pictures and the trace (else: try, in the lab's folder)")
	f.Func("at", "where the player starts, and what it looks at, in the map: `x,y,z,x,z` (lab map prints places). Else beside a bot of its team", func(v string) error {
		for _, n := range strings.Split(v, ",") {
			x, err := strconv.ParseFloat(strings.TrimSpace(n), 64)
			if err != nil {
				return err
			}
			o.at = append(o.at, x)
		}
		if len(o.at) != 5 {
			return errors.New("it takes five numbers")
		}
		return nil
	})
	fresh := f.Bool("fresh", false, "make the copy again, after the installed game has changed")
	f.Usage = func() {
		fmt.Fprintf(l.Out, "lab try [options] <mission> \"<unit>: <steps>\"...\nThe player is that unit (all: each of both teams) and does the steps, on a clock of the game's own. Shows how it moves and what its weapons do.\n\n%s\n\nOptions:\n", stepsHelp)
		f.PrintDefaults()
	}
	if err := f.Parse(args); err != nil {
		return err
	}
	if f.NArg() < 2 || o.fps < 1 || o.width < 64 {
		return errors.New("lab try [options] <mission> \"<unit>: <steps>\"...: lab try -h explains the steps")
	}
	o.mission, o.height = f.Arg(0), o.width*9/16
	for _, a := range f.Args()[1:] {
		class, text, ok := strings.Cut(a, ":")
		if !ok {
			return fmt.Errorf("%q: it is \"<unit>: <steps>\"", a)
		}
		steps, err := parseSteps(text)
		if err != nil {
			return err
		}
		o.units = append(o.units, tryUnit{strings.TrimSpace(class), steps})
	}
	trials, err := l.trials(o, *fresh)
	if err != nil {
		return err
	}
	for _, t := range trials {
		for _, u := range t.units {
			u.report(l.Out, t.name, t.sound)
		}
	}
	for _, t := range trials {
		reportLost(l.Out, t.name, t.lost, len(o.addons) > 0)
	}
	return l.strips(o, trials)
}

func (l Lab) out(o tryOptions) string {
	if o.folder != "" {
		return o.folder
	}
	return filepath.Join(l.Folder, "try")
}

// trials plays one build, or two at the same time.
func (l Lab) trials(o tryOptions, fresh bool) ([]trial, error) {
	dll, err := helperDLL()
	if err != nil {
		return nil, err
	}
	names := []string{""}
	if o.against != "" {
		names = []string{"before", "now"}
	}
	trials, errs := make([]trial, len(names)), make([]error, len(names))
	var all sync.WaitGroup
	for i, name := range names {
		all.Add(1)
		go func() {
			defer all.Done()
			c, p := l, o
			c.Folder = fmt.Sprintf("%s_try%d", l.Folder, i+1)
			if name == "before" {
				p.addons = append(append(pairs{}, o.addons...), o.against) // (the last one stays)
			}
			trials[i], errs[i] = c.perform(p, dll, fresh)
			trials[i].name = name
		}()
	}
	all.Wait()
	return trials, errors.Join(errs...)
}

var began = regexp.MustCompile(`LAB: unit (\d) (\S+)`)

// perform plays the units' steps in this copy.
func (l Lab) perform(o tryOptions, dll []byte, fresh bool) (trial, error) {
	var t trial
	if err := l.prepare(o.addons, []string{o.mission}, dll, fresh); err != nil {
		return t, err
	}
	os.RemoveAll(l.data("lab_pictures"))
	os.Remove(l.data("lab_trace.txt"))
	os.Remove(l.data("lab_sound.raw"))
	os.Remove(l.data("lab_missing.txt"))
	var config strings.Builder
	before := "-H 300"
	if !o.first {
		before = "-" + hold(tap, keys["view"]) + ";H 300" // (the view stays for the units after it)
	}
	fmt.Fprintf(&config, "local CONFIG = { bots = %t, safe = %t, share = %d, shares = %d, before = %q, units = { ", o.bots, o.safe, o.share, max(o.shares, 1), before)
	for _, u := range o.units {
		ops := []string{}
		for _, s := range u.steps {
			ops = append(ops, s.ops...)
		}
		fmt.Fprintf(&config, "{ %q, %q }, ", u.class, strings.Join(ops, ";"))
	}
	config.WriteString("}")
	if len(o.at) == 5 {
		fmt.Fprintf(&config, ", at = { %g, %g, %g, %g }", math.Atan2(o.at[3]-o.at[0], o.at[4]-o.at[2]), o.at[0], o.at[1], o.at[2])
	}
	if o.views != nil {
		fmt.Fprintf(&config, ", views = { %s }, hold = %d, by = %g", strings.Join(o.views, ", "), o.hold, o.by)
	}
	config.WriteString(" }\n")
	hears := "1"
	if o.quiet {
		hears = "0"
	}
	draws, size := "1", []string{"LAB_W=1280", "LAB_H=720"}
	if o.hold > 0 {
		size = []string{"LAB_W=1920", "LAB_H=1080"}
	}
	if o.every <= 0 && !o.draws {
		draws, size = "0", []string{"LAB_W=640", "LAB_H=480"}
	}
	r, err := l.start(config.String()+tryScript, o.mission, append(size, "BF2_LAB_PLAYER=1", "BF2_LAB_MISSING=1", "BF2_LAB_SOUND="+hears, "BF2_SIM_DRAW="+draws, fmt.Sprintf("BF2_SIM_STEP=%g", 1000/float64(o.fps)),
		fmt.Sprintf("BF2_LAB_PICTURE_MS=%d", o.every.Milliseconds()), fmt.Sprintf("BF2_LAB_PICTURE_W=%d", o.width), fmt.Sprintf("BF2_LAB_PICTURE_H=%d", o.height))...)
	if err != nil {
		return t, err
	}
	defer r.end()
	log, err := l.finish(r) // (what was done before it stopped still counts)
	for _, line := range strings.Split(log, "\n") {
		if strings.Contains(line, "LAB: no unit") || strings.Contains(line, "LAB: refused") || strings.Contains(line, "LAB: error") {
			err = errors.Join(err, errors.New(strings.TrimSpace(line)))
		}
	}
	for _, m := range regexp.MustCompile(`LAB: view (.*): (\S+)`).FindAllStringSubmatch(log, -1) {
		t.views = append(t.views, m[1]+" "+m[2])
	}
	trace, readErr := os.ReadFile(l.data("lab_trace.txt"))
	if readErr != nil {
		return t, errors.Join(err, readErr)
	}
	done, soundStart, parseErr := parseTrace(string(trace))
	if parseErr != nil {
		return t, errors.Join(err, parseErr)
	}
	t.lost = readLost(l.data("lab_missing.txt"), l.data("addon"), o.addons)
	t.sound = readSound(l.data("lab_sound.raw"), soundStart)
	_, after, _ := strings.Cut(log, "LAB: unit ")
	parts := strings.Split(after, "LAB: unit ")
	for i, m := range began.FindAllStringSubmatch(log, -1) {
		if i >= len(done) {
			break
		}
		u := unitTrial{team: m[1], class: m[2], tried: done[i], fell: strings.Contains(parts[i], "LAB: fell")}
		for _, asked := range o.units {
			if asked.class == u.class || asked.class == "all" && u.steps == nil {
				u.steps = asked.steps
			}
		}
		t.units = append(t.units, u)
	}
	return t, err
}

// patience is how long a copy may stand still: loading takes under 20 seconds, and steps never do.
const patience = 40 * time.Second

func lastUnit(log string) string {
	all := began.FindAllStringSubmatch(log, -1)
	if len(all) == 0 {
		return " before the first unit"
	}
	return " at " + all[len(all)-1][2]
}

// finish waits for the match's "LAB: done", and gives up when nothing has moved for a while.
func (l Lab) finish(r *running) (string, error) {
	size, moved := int64(0), time.Now()
	for {
		time.Sleep(200 * time.Millisecond)
		b, _ := os.ReadFile(r.log)
		now := int64(len(b))
		if st, err := os.Stat(l.data("lab_trace.txt")); err == nil {
			now += st.Size()
		}
		if now != size {
			size, moved = now, time.Now()
		}
		switch {
		case strings.Contains(string(b), "LAB: done"):
			return string(b), nil
		case isDone(r.ended):
			return string(b), fmt.Errorf("the game closed%s: %s%s", lastUnit(string(b)), r.output, l.stopped())
		case r.stop.Err() != nil:
			return string(b), errors.New("stopped")
		case time.Since(moved) > patience:
			return string(b), fmt.Errorf("the game stands still%s: %s and %s%s", lastUnit(string(b)), r.output, r.log, l.stopped())
		}
	}
}

// stepOf finds the step that an op belongs to.
func (u unitTrial) stepOf(op int) int {
	for i, s := range u.steps {
		if op < len(s.ops) {
			return i
		}
		op -= len(s.ops)
	}
	return -1
}

// span is the part of a trial that belongs to one step.
func (u unitTrial) span(step int) []moment {
	from, to := -1, 0
	for i, m := range u.moments {
		if u.stepOf(m.op) == step {
			if from < 0 {
				from = max(i-1, 0) // (what happened since the picture before counts too)
			}
			to = i + 1
		}
	}
	if from < 0 {
		return nil
	}
	return u.moments[from:to]
}

var stateNames = map[int]string{firing: "fires", firing2: "fires", charging: "charges", reloading: "reloads", overheated: "is too hot", empty: "is out of rounds"}

func clip(g gun) string {
	if g.size <= 0 || g.size == math.MaxInt32 {
		return ", no clip"
	}
	return fmt.Sprintf(", %d in a clip, %.3g clips more", g.size, g.clips)
}

func (u unitTrial) report(w io.Writer, build string, heard sound) {
	fmt.Fprintf(w, "\n%s (team %s) %s\n", u.class, u.team, build)
	if len(u.moments) == 0 {
		return
	}
	for _, g := range u.moments[0].guns {
		fmt.Fprintf(w, "  weapon %d: %s%s\n", g.slot+1, g.name, clip(g))
	}
	start := u.moments[0].ms
	for i, s := range u.steps {
		part := u.span(i)
		if len(part) == 0 {
			fmt.Fprintf(w, "  %-24s not done\n", s.Name)
			continue
		}
		a, b := part[0], part[len(part)-1]
		fmt.Fprintf(w, "  %6.2f s  %-24s %5.2f s", (a.ms-start)/1000, s.Name, (b.ms-a.ms)/1000)
		var top, up float64
		for j := range part[1:] {
			p, q := part[j], part[j+1]
			if q.dead || p.dead {
				continue
			}
			if v := math.Hypot(q.x-p.x, q.z-p.z) / (q.ms - p.ms) * 1000; v < 60 {
				top = max(top, v)
			}
			up = max(up, q.y-a.y)
		}
		if way := math.Hypot(b.x-a.x, b.z-a.z); way > 0.1 || up > 0.3 {
			fmt.Fprintf(w, "  moved %.1f m, at most %.1f m/s, %.1f m up", way, top, up)
		}
		if len(heard.samples) > 0 {
			if loud := loudness(heard.part(a.ms, b.ms, 0)); loud <= silent {
				fmt.Fprint(w, "  silent")
			} else {
				fmt.Fprintf(w, "  sound %.0f dB", loud)
			}
		}
		if b.dead && !a.dead {
			fmt.Fprint(w, "  DIED")
		}
		for _, g := range a.guns {
			fired, last, first := 0, -1, -1.0
			var states []string
			for j := range part {
				q := part[j].gun(g.slot)
				if q == nil {
					continue
				}
				if j > 0 {
					if n := shots(part[j-1].gun(g.slot), q); n > 0 {
						fired += n
						if first < 0 {
							first = part[j].ms - a.ms
						}
					}
				}
				if q.state != last && q.state != idle {
					if text := fmt.Sprintf("%s %.2f s", stateNames[q.state], q.length); !q.melee && (q.state >= reloading || q.length > 1) {
						states = append(states, text)
					}
				}
				last = q.state
			}
			if fired > 0 || len(states) > 0 {
				fmt.Fprintf(w, "\n%14s%s:", "", g.name)
				if fired > 0 {
					fmt.Fprintf(w, " %d shots, the first after %.2f s", fired, first/1000)
				}
				if len(states) > 0 {
					fmt.Fprintf(w, " %s", strings.Join(states, ", "))
				}
			}
		}
		fmt.Fprintln(w)
	}
	for _, h := range u.harms() {
		fmt.Fprintf(w, "  %s: %.0f damage in %d hits, the first of %.0f\n", h.weapon, h.total, len(h.times), h.each[0])
	}
}

// strips saves the effects that were heard, and the pictures of each unit in one: a line for each step, and with two builds one below the other.
func (l Lab) strips(o tryOptions, trials []trial) error {
	folder := l.out(o)
	if err := os.MkdirAll(folder, 0o755); err != nil {
		return err
	}
	for _, t := range trials {
		for i, u := range t.units {
			if len(t.sound.samples) == 0 || len(u.moments) == 0 {
				continue
			}
			file := filepath.Join(folder, fmt.Sprintf("%02d_%s%s.wav", i+1, u.class, strings.TrimSuffix("_"+t.name, "_")))
			if err := saveWav(file, t.sound.part(u.moments[0].ms, u.moments[len(u.moments)-1].ms, 0)); err != nil {
				return err
			}
			fmt.Fprintln(l.Out, file)
		}
	}
	if o.every <= 0 || len(trials) == 0 {
		return nil
	}
	for i, u := range trials[0].units {
		var rows []row
		for s, step := range u.steps {
			for b, t := range trials {
				if i >= len(t.units) || t.units[i].class != u.class {
					continue
				}
				r := row{name: strings.TrimSpace(t.name + " " + step.Name)}
				from := Lab{Folder: fmt.Sprintf("%s_try%d", l.Folder, b+1)}
				for _, p := range t.units[i].pictures {
					if t.units[i].stepOf(p.op) != s {
						continue
					}
					m, err := readRaw(from.data("lab_pictures", fmt.Sprintf("%05d.raw", p.no)), o.width, o.height)
					if err != nil {
						return err
					}
					r.pictures = append(r.pictures, image.Image(m))
					r.labels = append(r.labels, fmt.Sprintf("%.2f", (p.ms-t.units[i].moments[0].ms)/1000))
				}
				rows = append(rows, r.thin(o.most))
			}
		}
		file := filepath.Join(folder, fmt.Sprintf("%02d_%s.jpg", i+1, u.class))
		if err := strip(file, rows, o.width, o.height); err != nil {
			return err
		}
		fmt.Fprintln(l.Out, file)
	}
	return nil
}
