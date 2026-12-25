//go:build linux

package main

import (
	"errors"
	"flag"
	"fmt"
	"image"
	"image/color"
	"image/draw"
	"image/jpeg"
	"os"
	"path/filepath"
	"slices"
	"strings"
	"sync"
	"time"
)

// What every unit does for its pictures: from three sides, then what it holds, through its own eyes.
const lookSteps = "wait 500ms, see front, wait 300ms, picture, see side, picture, see back, picture, see off, view, wait 700ms, picture, " +
	"switch, wait 900ms, picture, switch, wait 900ms, switch2, wait 500ms, picture, switch2, wait 500ms, picture, switch2, wait 500ms, picture, view, wait 200ms"

const lookW, lookH, bodyW = 640, 360, 210

func (l Lab) look(args []string) error {
	o := tryOptions{draws: true, quiet: true, safe: true, fps: 30, width: lookW, height: lookH}
	f := flag.NewFlagSet("lab look", flag.ContinueOnError)
	f.SetOutput(l.Out)
	f.Var(&o.addons, "addon", "a built addon `folder` to play with, such as death_watch/build/addon/DWM")
	copies := f.Int("copies", 3, "games at once, each with its share of the units")
	f.StringVar(&o.folder, "out", "", "the `folder` for the pictures (else: look, in the lab's folder)")
	fresh := f.Bool("fresh", false, "make the copies again, after the installed game has changed")
	f.Usage = func() {
		fmt.Fprintf(l.Out, "lab look [options] <mission> [unit]...\nA sheet of pictures for each team: every unit from the front, the side and the back, and each of its weapons in its hands, with the icon on the screen.\nAlso lists the textures and sounds that were looked for and not found.\n\nOptions:\n")
		f.PrintDefaults()
	}
	if err := f.Parse(args); err != nil {
		return err
	}
	if f.NArg() < 1 || *copies < 1 {
		return errors.New("lab look [options] <mission> [unit]...: lab look -h lists the options")
	}
	o.mission = f.Arg(0)
	if o.folder == "" {
		o.folder = filepath.Join(l.Folder, "look")
	}
	steps, err := parseSteps(lookSteps)
	if err != nil {
		return err
	}
	for _, class := range f.Args()[1:] {
		o.units = append(o.units, tryUnit{class, steps})
	}
	if len(o.units) == 0 {
		o.units = []tryUnit{{"all", steps}}
	}
	began := time.Now()
	trials, err := l.shared(o, *copies, *fresh)
	lines := map[string][]line{}
	var missed []lost
	for i, t := range trials {
		missed = append(missed, t.lost...)
		from := Lab{Folder: fmt.Sprintf("%s_try%d", l.Folder, i+1)}
		for _, u := range t.units {
			made, bad := from.portrait(u)
			err = errors.Join(err, bad)
			lines[u.team] = append(lines[u.team], made)
		}
	}
	if bad := os.MkdirAll(o.folder, 0o755); bad != nil {
		return errors.Join(err, bad)
	}
	fmt.Fprintf(l.Out, "%s in %.0f seconds\n", o.mission, time.Since(began).Seconds())
	for _, team := range []string{"1", "2"} {
		if len(lines[team]) == 0 {
			continue
		}
		slices.SortFunc(lines[team], func(a, b line) int { return strings.Compare(a.unit, b.unit) })
		file := filepath.Join(o.folder, o.mission+"_team"+team+".jpg")
		err = errors.Join(err, sheet(file, lines[team]))
		fmt.Fprintln(l.Out, file)
	}
	reportLost(l.Out, "", missed, len(o.addons) > 0)
	return err
}

// shared plays the units in several copies at once, each with its share.
func (l Lab) shared(o tryOptions, copies int, fresh bool) ([]trial, error) {
	dll, err := helperDLL()
	if err != nil {
		return nil, err
	}
	trials, errs := make([]trial, copies), make([]error, copies)
	var all sync.WaitGroup
	for i := range copies {
		all.Add(1)
		go func() {
			defer all.Done()
			c, p := l, o
			c.Folder, p.share, p.shares = fmt.Sprintf("%s_try%d", l.Folder, i+1), i, copies
			trials[i], errs[i] = c.perform(p, dll, fresh)
		}()
	}
	all.Wait()
	return trials, errors.Join(errs...)
}

// line is one unit in a sheet.
type line struct {
	unit          string
	bodies, hands []image.Image
	held          []string
}

func (l Lab) portrait(u unitTrial) (line, error) {
	made := line{unit: u.class}
	for i, p := range u.pictures {
		m, err := readRaw(l.data("lab_pictures", fmt.Sprintf("%05d.raw", p.no)), lookW, lookH)
		if err != nil {
			return made, err
		}
		if i < 3 {
			made.bodies = append(made.bodies, m)
			continue
		}
		held := u.holds(p.ms)
		if !slices.Contains(made.held, held) { // (one that has fewer weapons comes round to the first again)
			made.held, made.hands = append(made.held, held), append(made.hands, m)
		}
	}
	return made, nil
}

// holds names the weapons that are chosen at that time.
func (u unitTrial) holds(ms float64) string {
	var names []string
	for _, m := range u.moments {
		if m.ms < ms {
			continue
		}
		for _, g := range m.guns {
			if g.chosen {
				names = append(names, g.name)
			}
		}
		break
	}
	return strings.Join(names, " : ")
}

// sheet saves the lines of a team as one picture.
func sheet(file string, lines []line) error {
	width := 0
	for _, l := range lines {
		width = max(width, len(l.bodies)*bodyW+len(l.hands)*lookW)
	}
	m := image.NewRGBA(image.Rect(0, 0, max(width, 1), len(lines)*lookH))
	draw.Draw(m, m.Bounds(), image.NewUniform(color.Gray{40}), image.Point{}, draw.Src)
	for i, l := range lines {
		x, y := 0, i*lookH
		for _, p := range l.bodies {
			draw.Draw(m, image.Rect(x, y, x+bodyW, y+lookH), p, image.Pt((lookW-bodyW)/2, 0), draw.Src)
			x += bodyW
		}
		for n, p := range l.hands {
			draw.Draw(m, image.Rect(x, y, x+lookW, y+lookH), p, image.Point{}, draw.Src)
			write(m, x+4, y+4, l.held[n][:min(len(l.held[n]), (lookW-12)/12)])
			x += lookW
		}
		write(m, 4, y+lookH-22, l.unit)
	}
	f, err := os.Create(file)
	if err != nil {
		return err
	}
	return errors.Join(jpeg.Encode(f, m, &jpeg.Options{Quality: 88}), f.Close())
}
