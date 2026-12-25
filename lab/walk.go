//go:build linux

package main

import (
	"bytes"
	_ "embed"
	"errors"
	"flag"
	"fmt"
	"image"
	"image/color"
	"image/png"
	"io"
	"maps"
	"math"
	"os"
	"path/filepath"
	"slices"
	"strings"
	"sync"
	"time"
)

//go:embed walk.lua
var walkScript string

// walk lets every bot feel its way over a map, and says where a soldier gets stuck, trips or falls.
func (l Lab) walk(args []string) error {
	var addons pairs
	f := flag.NewFlagSet("lab walk", flag.ContinueOnError)
	f.SetOutput(l.Out)
	f.Var(&addons, "addon", "a built addon `folder` to play with, such as death_watch/build/addon/DWM")
	size := f.Float64("size", 0, "how far a step is, in `meters` (0: 1.2, and up to 2.4 on a large map)")
	most := f.Int("most", 60000, "stop after so many places")
	folder := f.String("out", filepath.Join(l.Folder, "walk"), "the `folder` for the picture of the ground")
	list := f.Int("list", 8, "so many findings of each kind")
	again := f.Bool("again", false, "look at the result of the last run again, without the game")
	fresh := f.Bool("fresh", false, "make the copy again, after the installed game has changed")
	f.Usage = func() {
		fmt.Fprintf(l.Out, "lab walk [options] <mission>...\nThe bots stop fighting and feel out the whole map, step by step: where does nobody get over a step, fall forever, or not get out again?\n\nOptions:\n")
		f.PrintDefaults()
	}
	if err := f.Parse(args); err != nil {
		return err
	}
	if f.NArg() < 1 {
		return errors.New("lab walk [options] <mission>...: lab walk -h lists the options")
	}
	dll, err := helperDLL()
	if err != nil {
		return err
	}
	// (three copies of the game share the missions)
	copies := min(3, f.NArg())
	todo, said, errs := make(chan int), make([]bytes.Buffer, f.NArg()), make([]error, f.NArg())
	var all sync.WaitGroup
	for c := range copies {
		from := l
		from.Folder = fmt.Sprintf("%s_try%d", l.Folder, c+1)
		all.Add(1)
		go func() {
			defer all.Done()
			for i := range todo {
				mission := f.Arg(i)
				began := time.Now()
				if !*again {
					errs[i] = from.feel(addons, mission, dll, *fresh, *size, *most)
					os.MkdirAll(*folder, 0o755)
					if err := copyFile(from.data("lab_walk.txt"), filepath.Join(*folder, mission+".txt")); err != nil {
						errs[i] = errors.Join(errs[i], err)
						continue
					}
				}
				errs[i] = errors.Join(errs[i], judged(&said[i], *folder, mission, *most, *list, time.Since(began)))
			}
		}()
	}
	for i := range f.NArg() {
		todo <- i
	}
	close(todo)
	all.Wait()
	for i := range said {
		io.Copy(l.Out, &said[i])
		if errs[i] != nil {
			errs[i] = fmt.Errorf("%s: %w", f.Arg(i), errs[i])
		}
	}
	return errors.Join(errs...)
}

// judged says what is wrong with the ground of a mission, and draws it.
func judged(w io.Writer, folder, mission string, most, list int, took time.Duration) error {
	text, err := os.ReadFile(filepath.Join(folder, mission+".txt"))
	if err != nil {
		return err
	}
	g := parseGround(string(text), most)
	main, n := g.main(), 0
	for _, in := range main {
		if in {
			n++
		}
	}
	faults := g.faults()
	fmt.Fprintf(w, "%s: %.0f square meters to walk on, %d steps of %.1f meters tried in %.0f seconds\n", mission, float64(n)*g.size*g.size, strings.Count(string(text), "\nE"), g.size, took.Seconds())
	if g.full || !g.whole {
		fmt.Fprintf(w, "  not all of the map was looked at, only %d places around the spawns (-most, -size)\n", len(g.places))
	}
	told := map[string]int{}
	for i, x := range faults {
		if told[x.kind]++; told[x.kind] <= list {
			fmt.Fprintf(w, "  %2d %s: %s  %s\n", i+1, x.kind, x.at, x.detail)
		}
	}
	for _, kind := range slices.Sorted(maps.Keys(told)) {
		if n := told[kind]; n > list {
			fmt.Fprintf(w, "  and %d more: %s\n", n-list, kind)
		}
	}
	if len(faults) == 0 {
		fmt.Fprintln(w, "  nothing found")
	}
	return g.draw(filepath.Join(folder, mission+".png"), main, faults)
}

// feel plays the match in which the bots walk about. What they find out is in lab_walk.txt.
func (l Lab) feel(addons pairs, mission string, dll []byte, fresh bool, size float64, most int) error {
	if err := l.prepare(addons, []string{mission}, dll, fresh); err != nil {
		return err
	}
	os.Remove(l.data("lab_trace.txt"))
	os.Remove(l.data("lab_walk.txt"))
	config := fmt.Sprintf("local CONFIG = { size = %g, most = %d, from = { } }\n", size, most)
	r, err := l.start(config+walkScript, mission, "LAB_W=640", "LAB_H=480", "BF2_LAB_PLAYER=1", "BF2_LAB_SOUND=0", "BF2_SIM_DRAW=0", "BF2_SIM_STEP=33.333")
	if err != nil {
		return err
	}
	log, err := l.finish(r)
	r.end()
	for _, line := range strings.Split(log, "\n") {
		if strings.Contains(line, "LAB: error") {
			err = errors.Join(err, errors.New(strings.TrimSpace(line)))
		}
	}
	return err
}

func copyFile(from, to string) error {
	b, err := os.ReadFile(from)
	if err != nil {
		return err
	}
	return os.WriteFile(to, b, 0o644)
}

// draw is the map from above: the ground by its height, gray what is cut off, red what was found.
func (g *ground) draw(file string, main []bool, faults []fault) error {
	const most = 1800
	lo, hi := spot{math.Inf(1), math.Inf(1), math.Inf(1)}, spot{math.Inf(-1), math.Inf(-1), math.Inf(-1)}
	for i, p := range g.places {
		if main[i] {
			lo = spot{min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z)}
			hi = spot{max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z)}
		}
	}
	if lo.x > hi.x {
		return nil
	}
	lo.x, lo.z, hi.x, hi.z = lo.x-10, lo.z-10, hi.x+10, hi.z+10
	scale := min(12, most/max(hi.x-lo.x, hi.z-lo.z))
	m := image.NewRGBA(image.Rect(0, 0, int((hi.x-lo.x)*scale), int((hi.z-lo.z)*scale)))
	for i := range m.Pix {
		m.Pix[i] = [4]uint8{24, 24, 28, 255}[i%4]
	}
	at := func(p spot) (int, int) { return int((hi.x - p.x) * scale), int((p.z - lo.z) * scale) }
	box := func(p spot, half float64, c color.RGBA) {
		x, y := at(p)
		for dy := -int(half); dy <= int(half); dy++ {
			for dx := -int(half); dx <= int(half); dx++ {
				if image.Pt(x+dx, y+dy).In(m.Rect) {
					m.SetRGBA(x+dx, y+dy, c)
				}
			}
		}
	}
	for i, p := range g.places {
		h := (p.y - lo.y) / max(1, hi.y-lo.y)
		c := color.RGBA{uint8(60 + 180*h), uint8(110 + 100*h), uint8(170 - 90*h), 255}
		if !main[i] {
			c = color.RGBA{90, 90, 90, 255}
		}
		box(p, max(1, g.size*scale*0.45), c)
	}
	for i, k := range g.kinds {
		if k == post || k == spawned {
			box(g.places[i], 3, color.RGBA{255, 255, 255, 255})
		}
	}
	for i, x := range faults {
		box(x.at, 5, color.RGBA{230, 30, 30, 255})
		px, py := at(x.at)
		write(m, px+7, py-6, fmt.Sprint(i+1))
	}
	if err := os.MkdirAll(filepath.Dir(file), 0o755); err != nil {
		return err
	}
	out, err := os.Create(file)
	if err != nil {
		return err
	}
	return errors.Join(png.Encode(out, m), out.Close())
}
