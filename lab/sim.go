//go:build linux

package main

import (
	"bytes"
	"embed"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"io"
	"maps"
	"os"
	"os/exec"
	"path/filepath"
	"slices"
	"strconv"
	"strings"
	"sync"
	"text/tabwriter"
	"time"
)

//go:embed sim.lua
var simScript string

// The helper dll of the copies: a clock of its own, and hands for the player.
//
//go:embed dll
var dllSource embed.FS

// Result is what bots did in a simulation: counts by kind ("kills", "hits"...) and key ("2 rep_inf_cw_trooper rep_weap_grenade_b").
type Result struct {
	Mission string
	Options []string
	Minutes float64 // of the game's time, all copies together
	Seconds float64 // it took
	Counts  map[string]map[string]float64
	Copies  []map[string]float64 // each copy's losses: "lost 1", "lost 2"
}

// pairs is a flag that can be given several times.
type pairs []string

func (p *pairs) String() string     { return strings.Join(*p, " ") }
func (p *pairs) Set(s string) error { *p = append(*p, s); return nil }

type simOptions struct {
	mission          string
	addons           pairs
	swap, count, set pairs
	spawn            pairs
	weapon           pairs
	minutes, speed   float64
	copies, fps      int
	draw             bool
	out, compare     string
}

func (o simOptions) config(copy int) (string, error) {
	table := func(b *strings.Builder, name string, items []string, item func(k, v string) (string, error)) error {
		fmt.Fprintf(b, "%s = {", name)
		for _, s := range items {
			k, v, ok := strings.Cut(s, "=")
			if !ok {
				return fmt.Errorf("-%s %s: there is no = in it", name, s)
			}
			text, err := item(k, v)
			if err != nil {
				return fmt.Errorf("-%s %s: %w", name, s, err)
			}
			b.WriteString(text)
		}
		b.WriteString("}, ")
		return nil
	}
	var b strings.Builder
	b.WriteString("local CONFIG = { ")
	err := errors.Join(
		table(&b, "swap", o.swap, func(k, v string) (string, error) {
			unit, n, some := strings.Cut(v, ":")
			if !some {
				return fmt.Sprintf("[%q] = { %q }, ", k, unit), nil
			}
			_, err := strconv.Atoi(n)
			return fmt.Sprintf("[%q] = { %q, %s }, ", k, unit, n), err
		}),
		table(&b, "count", o.count, func(k, v string) (string, error) {
			_, err := strconv.Atoi(v)
			return fmt.Sprintf("[%q] = %s, ", k, v), err
		}),
		table(&b, "spawn", o.spawn, func(k, v string) (string, error) {
			_, err := strconv.Atoi(v)
			return fmt.Sprintf("[%q] = %s, ", k, v), err
		}),
	)
	values := map[string][]string{}
	for _, s := range o.set {
		name, v, ok := strings.Cut(s, "=")
		unit, prop, dot := strings.Cut(name, ".")
		if !ok || !dot {
			return "", fmt.Errorf("-set %s: it is class.Property=value", s)
		}
		values[unit] = append(values[unit], fmt.Sprintf("[%q] = %q, ", prop, v))
	}
	b.WriteString("weapon = { ")
	for _, s := range o.weapon {
		where, what, ok := strings.Cut(s, "=")
		unit, slot, ok1 := strings.Cut(where, ":")
		gun, ammo, ok2 := strings.Cut(what, ":")
		_, e1 := strconv.Atoi(slot)
		_, e2 := strconv.Atoi(ammo)
		if !ok || !ok1 || !ok2 || e1 != nil || e2 != nil {
			return "", fmt.Errorf("-weapon %s: it is unit:slot=weapon:ammo", s)
		}
		fmt.Fprintf(&b, "{ %q, %s, %q, %s }, ", unit, slot, gun, ammo)
	}
	b.WriteString("}, set = { ")
	for _, unit := range slices.Sorted(maps.Keys(values)) {
		fmt.Fprintf(&b, "[%q] = { %s}, ", unit, strings.Join(values[unit], ""))
	}
	// The side without the player wins more, and the posts are not equal: the four copies are the four ways to deal these out.
	fmt.Fprintf(&b, "}, player = %d, posts = %t, length = %g }\n", copy%2+1, copy/2%2 == 1, o.minutes*60)
	return b.String(), err
}

func (l Lab) sim(args []string) error {
	var o simOptions
	f := flag.NewFlagSet("lab sim", flag.ContinueOnError)
	f.SetOutput(l.Out)
	f.Var(&o.addons, "addon", "a built addon `folder` to play with, such as death_watch/build/addon/DWM")
	f.Var(&o.swap, "swap", "`old=new:2`: the match gets the unit new in the place of old, two of them")
	f.Var(&o.count, "count", "`unit=4`: bots play four of it")
	f.Var(&o.spawn, "spawn", "`unit=2`: two bots always play it. The only way for a hero: bots never choose one")
	f.Var(&o.set, "set", "`unit.Property=value` for this simulation only (units and vehicles; weapons are in the files)")
	f.Var(&o.weapon, "weapon", "`unit:3=weapon:2`: the unit's third weapon is this one, with ammo for two (to try several in one simulation; the class must be loaded)")
	f.Float64Var(&o.minutes, "minutes", 10, "of the match, in each copy")
	f.Float64Var(&o.speed, "speed", 0, "at most this many times as fast as real time (0: as fast as it goes)")
	f.IntVar(&o.copies, "copies", 4, "games at once; 4 is each side with and without the player, on both sides of the map")
	f.IntVar(&o.fps, "fps", 30, "steps in a second of the match")
	f.BoolVar(&o.draw, "draw", false, "draw the match too (slower)")
	f.StringVar(&o.out, "out", "", "write the result to this `file.json`")
	f.StringVar(&o.compare, "compare", "", "show an older result, a `file.json`, beside this one")
	fresh := f.Bool("fresh", false, "make the copies again, after the installed game has changed")
	if err := f.Parse(args); err != nil {
		return err
	}
	if f.NArg() != 1 || o.copies < 1 || o.fps < 1 || o.minutes <= 0 {
		return errors.New("lab sim [options] <mission>: lab sim -h lists the options")
	}
	o.mission = f.Arg(0)
	var before *Result
	if o.compare != "" {
		b, err := os.ReadFile(o.compare)
		if err != nil {
			return err
		}
		if err := json.Unmarshal(b, &before); err != nil {
			return fmt.Errorf("%s: %w", o.compare, err)
		}
	}
	dll, err := helperDLL()
	if err != nil {
		return err
	}
	began := time.Now()
	results, errs := make([]map[string]map[string]float64, o.copies), make([]error, o.copies)
	var all sync.WaitGroup
	for i := range o.copies {
		all.Add(1)
		go func() {
			defer all.Done()
			c := l
			c.Folder = fmt.Sprintf("%s_sim%d", l.Folder, i+1)
			results[i], errs[i] = c.simulate(o, i, dll, *fresh)
			if errs[i] != nil {
				errs[i] = fmt.Errorf("copy %d: %w", i+1, errs[i])
			}
		}()
	}
	all.Wait()
	r := Result{Mission: o.mission, Options: args, Seconds: time.Since(began).Seconds(), Counts: map[string]map[string]float64{}}
	for _, one := range results {
		if one == nil {
			continue
		}
		r.Minutes += one["time"]["match"] / 60
		lost := map[string]float64{}
		for kind, keys := range one {
			for key, n := range keys {
				if r.Counts[kind] == nil {
					r.Counts[kind] = map[string]float64{}
				}
				r.Counts[kind][key] += n
				if kind == "deaths" {
					lost["lost "+key[:1]] += n
				}
			}
		}
		r.Copies = append(r.Copies, lost)
	}
	if r.Minutes > 0 {
		r.write(l.Out, before)
		if o.out != "" {
			b, err := json.MarshalIndent(r, "", "\t")
			if err != nil {
				return err
			}
			errs = append(errs, os.WriteFile(o.out, append(b, '\n'), 0o644))
		}
	}
	return errors.Join(errs...)
}

// helperDLL compiles the files in dll/.
func helperDLL() ([]byte, error) {
	const compiler = "i686-w64-mingw32-gcc"
	if _, err := exec.LookPath(compiler); err != nil {
		return nil, fmt.Errorf("%s is not installed (Fedora: sudo dnf install mingw32-gcc)", compiler)
	}
	dir, err := os.MkdirTemp("", "lab")
	if err != nil {
		return nil, err
	}
	defer os.RemoveAll(dir)
	if err := os.CopyFS(dir, dllSource); err != nil {
		return nil, err
	}
	args := []string{"-O2", "-shared", "-static-libgcc", "-s", "-mincoming-stack-boundary=2", "-Wl,--kill-at,--enable-stdcall-fixup", "-o", "lab.dll", "lab.def"}
	sources, _ := filepath.Glob(filepath.Join(dir, "dll", "*.c"))
	for _, f := range sources {
		args = append(args, filepath.Base(f))
	}
	cmd := exec.Command(compiler, args...)
	cmd.Dir = filepath.Join(dir, "dll")
	if out, err := cmd.CombinedOutput(); err != nil {
		return nil, fmt.Errorf("the helper dll: %w: %s", err, out)
	}
	return os.ReadFile(filepath.Join(dir, "dll", "lab.dll"))
}

// hidden finds an addon in the copy that has the mission too, under another name than the folder that is to be tried: the game would play that one.
func (l Lab) hidden(from, mission string) error {
	has := func(folder string) bool {
		found, _ := filepath.Glob(filepath.Join(folder, "[dD][aA][tT][aA]", "_[lL][vV][lL]_[pP][cC]", "mission.lvl"))
		for _, f := range found {
			b, _ := os.ReadFile(f)
			if bytes.Contains(bytes.ToLower(b), append([]byte(strings.ToLower(mission)), 0)) {
				return true
			}
		}
		return false
	}
	if !has(from) {
		return nil
	}
	others, _ := filepath.Glob(l.data("addon", "*"))
	for _, other := range others {
		if name := filepath.Base(other); name != filepath.Base(from) && has(other) {
			return fmt.Errorf("the addon %s has %s too, and the game would play that one: the folder to try has to be named %s, not %s", name, mission, name, filepath.Base(from))
		}
	}
	return nil
}

// replace puts a file or folder in the copy. What is there may be the installed game's own file (a hard link): it is taken away first, never written to.
func (l Lab) replace(from, to string) error {
	if err := os.RemoveAll(to); err != nil {
		return err
	}
	if out, err := exec.Command("cp", "-r", "--reflink=auto", from, to).CombinedOutput(); err != nil {
		return fmt.Errorf("%w: %s", err, out)
	}
	return nil
}

// prepare makes the copy when there is none, and puts the addons to try and the helper dll in it.
func (l Lab) prepare(addons, missions []string, dll []byte, fresh bool) error {
	if _, err := os.Stat(l.data("BattlefrontII.exe")); err != nil || fresh {
		if err := l.setup(); err != nil {
			return err
		}
	}
	if err := l.restore(addons); err != nil {
		return err
	}
	for _, from := range addons {
		for _, m := range missions {
			if err := l.hidden(from, m); err != nil {
				return err
			}
		}
		if err := l.replace(from, l.data("addon", filepath.Base(from))); err != nil {
			return err
		}
	}
	// (a copy only for this: its dsound.dll is ours from now on)
	os.Remove(l.data("dsound.dll"))
	return os.WriteFile(l.data("dsound.dll"), dll, 0o755)
}

// restore puts back the installed addons in the place of the builds that were tried here before.
func (l Lab) restore(addons []string) error {
	note := filepath.Join(l.Folder, "tried.txt")
	old, _ := os.ReadFile(note)
	var names []string
	for _, a := range addons {
		names = append(names, filepath.Base(a))
	}
	for _, name := range strings.Fields(string(old)) {
		if slices.Contains(names, name) {
			continue
		}
		installed := filepath.Join(l.Game, "addon", name)
		if _, err := os.Stat(installed); err != nil {
			if err := os.RemoveAll(l.data("addon", name)); err != nil {
				return err
			}
		} else if err := l.replace(installed, l.data("addon", name)); err != nil {
			return err
		}
	}
	return os.WriteFile(note, []byte(strings.Join(names, "\n")), 0o644)
}

func (l Lab) simulate(o simOptions, copy int, dll []byte, fresh bool) (map[string]map[string]float64, error) {
	if err := l.prepare(o.addons, []string{o.mission}, dll, fresh); err != nil {
		return nil, err
	}
	config, err := o.config(copy)
	if err != nil {
		return nil, err
	}
	draw := "0"
	if o.draw {
		draw = "1"
	}
	r, err := l.start(config+simScript, o.mission, "LAB_W=640", "LAB_H=480", "BF2_SIM_DRAW="+draw,
		fmt.Sprintf("BF2_SIM_STEP=%g", 1000/float64(o.fps)), fmt.Sprintf("BF2_SIM_SPEED=%g", o.speed))
	if err != nil {
		return nil, err
	}
	defer r.end()
	// It is given up when its clock stands still, not after a time: how fast it goes depends on the PC.
	last, moved := 0, time.Now()
	for {
		time.Sleep(250 * time.Millisecond)
		b, _ := os.ReadFile(r.log)
		text := string(b)
		if len(b) != last {
			last, moved = len(b), time.Now()
		}
		text, over := firstMatch(text)
		switch counts := simCounts(text); {
		case over:
			return counts, fmt.Errorf("the match was over after %.0f to %.0f minutes: a team lost all of its command posts", counts["time"]["match"]/60, counts["time"]["match"]/60+1)
		case strings.Contains(text, "LAB: done"):
			return counts, nil
		case isDone(r.ended):
			return counts, fmt.Errorf("the game closed: %s%s", r.output, l.stopped())
		case r.stop.Err() != nil:
			return counts, errors.New("stopped")
		case time.Since(moved) > 2*limit:
			return counts, fmt.Errorf("nothing happened for %.0f seconds: %s and %s%s", 2*limit.Seconds(), r.output, r.log, l.stopped())
		}
	}
}

func isDone(c chan struct{}) bool {
	select {
	case <-c:
		return true
	default:
		return false
	}
}

// firstMatch is the log up to where the mission starts for the second time: a match that is won early begins again, with new counts.
func firstMatch(log string) (string, bool) {
	const start = "LAB: starting"
	parts := strings.SplitN(log, start, 3)
	if len(parts) < 3 {
		return log, false
	}
	return parts[0] + start + parts[1], true
}

// simCounts reads the log. Each number is there several times, and the last one counts.
func simCounts(log string) map[string]map[string]float64 {
	counts := map[string]map[string]float64{}
	for _, line := range strings.Split(log, "\n") {
		_, text, ok := strings.Cut(strings.TrimRight(line, "\r\n"), "LAB: sim ")
		part := strings.Split(text, "\t")
		if !ok || len(part) != 3 {
			continue
		}
		n, err := strconv.ParseFloat(part[0], 64)
		if err != nil {
			continue
		}
		if counts[part[1]] == nil {
			counts[part[1]] = map[string]float64{}
		}
		counts[part[1]][part[2]] = n
	}
	return counts
}

// write shows what matters: who loses more, how good each class is, and with what it hits.
func (r Result) write(w io.Writer, before *Result) {
	c := r.Counts
	lost := func(r *Result, team string) (n float64) {
		for k, v := range r.Counts["deaths"] {
			if strings.HasPrefix(k, team+" ") {
				n += v
			}
		}
		return n
	}
	fmt.Fprintf(w, "%s: %.0f minutes of matches in %.0f seconds\n", r.Mission, r.Minutes, r.Seconds)
	for i, one := range r.Copies {
		fmt.Fprintf(w, "  copy %d: team 1 lost %.0f, team 2 lost %.0f\n", i+1, one["lost 1"], one["lost 2"])
	}
	fmt.Fprintf(w, "team 1 lost %.0f, team 2 lost %.0f: %.2f to 1\n", lost(&r, "1"), lost(&r, "2"), ratio(lost(&r, "1"), lost(&r, "2")))
	if before != nil {
		fmt.Fprintf(w, "before: %.0f and %.0f in %.0f minutes: %.2f to 1\n", lost(before, "1"), lost(before, "2"), before.Minutes, ratio(lost(before, "1"), lost(before, "2")))
	}
	t := tabwriter.NewWriter(w, 0, 4, 2, ' ', tabwriter.AlignRight)
	fmt.Fprintf(t, "\nclass\talive min\tkills\tdeaths\tk/d\tkills/min\tjumps/min\tm/s\tenemy <7 m\t<25 m\t<48 m\t\n")
	for _, k := range slices.Sorted(maps.Keys(c["alive"])) {
		alive, kills := c["alive"][k]/60, under(c["kills"], k)
		share := func(kind string) string { return fmt.Sprintf("%.0f%%", 100*ratio(c[kind][k], c["alive"][k])) }
		fmt.Fprintf(t, "%s\t%.1f\t%.0f\t%.0f\t%.2f\t%.2f\t%.1f\t%.1f\t%s\t%s\t%s\t\n", k, alive, kills, c["deaths"][k], ratio(kills, c["deaths"][k]), ratio(kills, alive),
			ratio(c["jumps"][k], alive), ratio(c["way"][k], c["alive"][k]), share("near7"), share("near25"), share("near48"))
	}
	fmt.Fprintf(t, "\nclass and weapon\tuses that hit/min\thits/min\tdamage/min\tshare of its damage\tkills/min\t")
	if before != nil {
		fmt.Fprintf(t, "damage/min before\tshare before\t")
	}
	fmt.Fprintln(t)
	for _, k := range slices.Sorted(maps.Keys(c["alive"])) {
		alive, sum := c["alive"][k]/60, under(c["damage"], k)
		guns := map[string]bool{}
		for _, kind := range []string{"hits", "kills"} {
			for g := range c[kind] {
				if strings.HasPrefix(g, k+" ") {
					guns[g] = true
				}
			}
		}
		for _, g := range slices.SortedFunc(maps.Keys(guns), func(a, b string) int { return int(c["damage"][b] - c["damage"][a]) }) {
			fmt.Fprintf(t, "%s\t%.2f\t%.1f\t%.0f\t%.0f%%\t%.2f\t", g, ratio(c["uses"][g], alive), ratio(c["hits"][g], alive), ratio(c["damage"][g], alive), 100*ratio(c["damage"][g], sum), ratio(c["kills"][g], alive))
			if before != nil {
				b := before.Counts
				fmt.Fprintf(t, "%.0f\t%.0f%%\t", ratio(b["damage"][g], b["alive"][k]/60), 100*ratio(b["damage"][g], under(b["damage"], k)))
			}
			fmt.Fprintln(t)
		}
	}
	t.Flush()
}

// under adds up all keys that begin with a class.
func under(m map[string]float64, class string) (n float64) {
	for k, v := range m {
		if strings.HasPrefix(k, class+" ") {
			n += v
		}
	}
	return n
}

func ratio(a, b float64) float64 {
	if b == 0 {
		return 0
	}
	return a / b
}
