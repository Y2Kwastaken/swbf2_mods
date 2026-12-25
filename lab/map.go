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
	"regexp"
	"runtime"
	"strings"
	"sync"
	"time"
)

const mapW, mapH = 960, 540

var viewing = regexp.MustCompile(`^(-?[\d.]+)(,-?[\d.]+){5}$`)

// tour looks at a map from every command post, and finds what flickers: two surfaces at the same place, of which the graphics card draws now
// one and now the other. A still picture does not show that, but when the camera moves by a centimeter those pixels change and others hardly do.
func (l Lab) tour(args []string) error {
	o := tryOptions{draws: true, quiet: true, safe: true, fps: 30, width: mapW, height: mapH, views: []string{}, units: []tryUnit{{class: "all"}}, shares: 1000}
	f := flag.NewFlagSet("lab map", flag.ContinueOnError)
	f.SetOutput(l.Out)
	f.Var(&o.addons, "addon", "a built addon `folder` to play with, such as death_watch/build/addon/DWM")
	f.StringVar(&o.folder, "out", "", "the `folder` for the pictures (else: map, in the lab's folder)")
	fresh := f.Bool("fresh", false, "make the copy again, after the installed game has changed")
	plain := f.Bool("plain", false, "show the pictures as they are, without red marks")
	f.Usage = func() {
		fmt.Fprintf(l.Out, "lab map [options] <mission> [x,y,z,x,y,z]...\nPictures of the map without bots: from each command post in four directions and from above, or from the first place of each view to the second.\nPixels that flicker when the camera moves a centimeter are red. The numbers of each view are printed, to look from there again.\n\nOptions:\n")
		f.PrintDefaults()
	}
	if err := f.Parse(args); err != nil {
		return err
	}
	if f.NArg() < 1 {
		return errors.New("lab map [options] <mission> [x,y,z,x,y,z]...: lab map -h lists the options")
	}
	o.mission = f.Arg(0)
	for _, v := range f.Args()[1:] {
		if !viewing.MatchString(v) {
			return fmt.Errorf("a view is six numbers, where the camera is and where it looks: %q", v)
		}
		o.views = append(o.views, "{ "+v+" }")
	}
	if o.folder == "" {
		o.folder = filepath.Join(l.Folder, "map")
	}
	dll, err := helperDLL()
	if err != nil {
		return err
	}
	began := time.Now()
	from := l
	from.Folder += "_try1"
	t, err := from.perform(o, dll, *fresh)
	if len(t.units) == 0 || len(t.units[0].pictures) < 5*len(t.views) || len(t.views) == 0 {
		return errors.Join(err, fmt.Errorf("%d views, and no pictures of all of them", len(t.views)))
	}
	pictures := t.units[0].pictures
	if bad := os.MkdirAll(o.folder, 0o755); bad != nil {
		return errors.Join(err, bad)
	}
	seen, errs := make([]*image.RGBA, len(t.views)), make([]error, len(t.views))
	parts := make([]float64, len(t.views))
	var all sync.WaitGroup
	busy := make(chan struct{}, runtime.NumCPU()/2)
	for i := range t.views {
		all.Add(1)
		busy <- struct{}{}
		go func() {
			defer func() { <-busy; all.Done() }()
			var five []*image.RGBA
			for _, p := range pictures[5*i : 5*i+5] {
				m, err := readRaw(from.data("lab_pictures", fmt.Sprintf("%05d.raw", p.no)), mapW, mapH)
				if err != nil {
					errs[i] = err
					return
				}
				five = append(five, m.(*image.RGBA))
			}
			if seen[i], parts[i] = flicker(five); *plain {
				seen[i] = five[0]
			}
		}()
	}
	all.Wait()
	if bad := errors.Join(errs...); bad != nil {
		return errors.Join(err, bad)
	}
	fmt.Fprintf(l.Out, "%s: %d views in %.0f seconds\n", o.mission, len(t.views), time.Since(began).Seconds())
	const across = 3
	m := image.NewRGBA(image.Rect(0, 0, across*mapW, (len(seen)+across-1)/across*mapH))
	draw.Draw(m, m.Bounds(), image.NewUniform(color.Gray{40}), image.Point{}, draw.Src)
	sum := 0.0
	for i, p := range seen {
		at := image.Pt(i%across*mapW, i/across*mapH)
		draw.Draw(m, image.Rectangle{at, at.Add(image.Pt(mapW, mapH))}, p, image.Point{}, draw.Src)
		name, numbers := t.views[i][:strings.LastIndex(t.views[i], " ")], t.views[i][strings.LastIndex(t.views[i], " ")+1:]
		write(m, at.X+4, at.Y+4, fmt.Sprintf("%s: %.1f", name, parts[i]*100))
		fmt.Fprintf(l.Out, "  %5.2f%% flickers  %-14s %s\n", parts[i]*100, name, numbers)
		sum += parts[i]
	}
	file := filepath.Join(o.folder, o.mission+".jpg")
	out, bad := os.Create(file)
	if bad != nil {
		return errors.Join(err, bad)
	}
	fmt.Fprintf(l.Out, "  %5.2f%% on average\n%s\n", sum/float64(len(seen))*100, file)
	return errors.Join(err, jpeg.Encode(out, m, &jpeg.Options{Quality: 88}), out.Close())
}

// flicker marks what flickers in the first picture, and says how much of it that is. The first two are from the same spot: what differs there
// moves by itself. The others are each a centimeter further away.
func flicker(p []*image.RGBA) (*image.RGBA, float64) {
	out := image.NewRGBA(p[0].Rect)
	copy(out.Pix, p[0].Pix)
	differs := func(a, b *image.RGBA, i, by int) bool {
		for c := range 3 {
			if d := int(a.Pix[i+c]) - int(b.Pix[i+c]); d > by || d < -by {
				return true
			}
		}
		return false
	}
	w, h := out.Rect.Dx(), out.Rect.Dy()
	changed := make([]bool, w*h)
	for i := range changed {
		at := 4 * i
		changed[i] = !differs(p[0], p[1], at, 10) && (differs(p[0], p[2], at, 24) || differs(p[0], p[3], at, 24) || differs(p[0], p[4], at, 24))
	}
	n := 0
	for y := 1; y < h-1; y++ {
		for x := 1; x < w-1; x++ {
			near := 0 // (edges and rough pictures change in single pixels and thin lines; what flickers changes in patches)
			for dy := -1; dy <= 1; dy++ {
				for dx := -1; dx <= 1; dx++ {
					if changed[(y+dy)*w+x+dx] {
						near++
					}
				}
			}
			if near >= 7 {
				n++
				i := 4 * (y*w + x)
				out.Pix[i], out.Pix[i+1], out.Pix[i+2] = 255, 0, 0
			}
		}
	}
	return out, float64(n) / float64(len(out.Pix)/4)
}
