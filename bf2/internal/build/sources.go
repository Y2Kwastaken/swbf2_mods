package build

import (
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"slices"
	"strings"

	"bf2/internal/classes"
	"bf2/internal/lvl"
)

// menuFile is the file of an addon that its addme.script loads into the menus.
const menuFile = "menu.lvl"

// ownSources makes the files of an addon that are its own, from the sources in assets/, into a folder build/own that its missions then read
// like the copied ones:
//
//	assets/<name>/    SIDE/<name>.lvl: units and weapons (odf), with textures, animations, models, effects and combos;
//	                  a folder with only models is fine too
//	assets/sound/     sound/<name>.lvl for each <name>.req there
//	assets/menu/      menu.lvl: textures that the game's menus load too (the icon of an era)
//
// With check the files hold only what the simulated game asks for, without the slow Mod Tools.
func (j *job) ownSources(check bool) (string, error) {
	assets, own := filepath.Join(j.project, "assets"), j.path("own")
	var do []func() error
	var sides []string
	for _, kind := range append(files(assets+"/*/odf"), files(assets+"/*/models")...) {
		if folder := filepath.Dir(kind); !slices.Contains(sides, folder) {
			sides = append(sides, folder)
		}
	}
	for _, folder := range sides {
		do = append(do, func() error {
			alone := *j // (with its own place to work in)
			alone.dir = j.path("side", filepath.Base(folder))
			b, err := alone.ownSide(folder, check)
			if err != nil {
				return fmt.Errorf("%s: %w", folder, err)
			}
			return save(filepath.Join(own, "SIDE", filepath.Base(folder)+".lvl"), b)
		})
	}
	if reqs := files(assets + "/sound/*.req"); len(reqs) > 0 {
		do = append(do, func() error {
			return j.ownSounds(filepath.Join(assets, "sound"), filepath.Join(own, "sound"), reqs, check)
		})
	}
	if exists(assets + "/menu/textures") {
		do = append(do, func() error {
			var pictures [][]byte
			if !check {
				var err error
				if pictures, err = j.texturesIn(assets+"/menu/textures", "menu"); err != nil {
					return err
				}
			}
			return save(filepath.Join(own, menuFile), lvl.Make("ucfb", pictures...))
		})
	}
	if len(do) == 0 {
		return "", nil
	}
	return own, all(do...)
}

func (j *job) ownSide(folder string, check bool) ([]byte, error) {
	made, err := readClasses(folder + "/odf")
	if err != nil {
		return nil, err
	}
	var body []byte
	if !check {
		pieces, err := j.pieces(folder)
		if err != nil {
			return nil, err
		}
		body = slices.Concat(pieces...)
	}
	for _, c := range made {
		body = append(body, c.Chunk()...)
	}
	return lvl.Make("ucfb", body), nil
}

// readClasses reads the .odf files of a folder, each after the ones that it names: the game looks a parent up while it loads a class.
func readClasses(folder string) (out []*classes.Class, err error) {
	all := map[string]*classes.Class{}
	var names []string
	for _, f := range files(folder + "/*.odf") {
		b, err := os.ReadFile(f)
		if err != nil {
			return nil, err
		}
		c, err := classes.ReadODF(base(f), string(b))
		if err != nil {
			return nil, err
		}
		n := strings.ToLower(c.Name)
		all[n], names = c, append(names, n)
	}
	seen := map[string]bool{}
	var add func(n string)
	add = func(n string) {
		c := all[n]
		if c == nil || seen[n] {
			return
		}
		seen[n] = true
		add(c.Parent)
		for _, p := range c.Props {
			add(strings.ToLower(p.Value))
		}
		out = append(out, c)
	}
	for _, kind := range []string{"explosion", "ordnance", "weapon", "unit"} {
		for _, n := range names {
			if all[n].Kind == kind {
				add(n)
			}
		}
	}
	return out, nil
}

// ownSounds makes sound files: .snd says when a sound is played, .sfx lists the .wav files that are kept in memory, .stm the ones that are
// played from the file (long ones, and many: the game drops a bank that is too big), and each .req is one file.
func (j *job) ownSounds(folder, out string, reqs []string, check bool) error {
	if check {
		for _, r := range reqs {
			if err := save(filepath.Join(out, base(r)+".lvl"), lvl.Make("ucfb")); err != nil {
				return err
			}
		}
		return nil
	}
	work := j.path("sound")
	if err := j.folders("sound/munged", "own/sound"); err != nil {
		return err
	}
	for _, f := range files(folder + "/*") {
		if err := copyTo(f, filepath.Join(work, filepath.Base(f))); err != nil {
			return err
		}
	}
	banks := func() error {
		for _, f := range append(files(folder+"/*.sfx"), files(folder+"/*.stm")...) {
			args := []string{"-platform", "pc", "-banklistinput", filepath.Base(f), "-bankoutput", `munged\`}
			if filepath.Ext(f) == ".stm" {
				args = append(args, "-stream")
			}
			if err := j.Tools.Run(work, "SoundFLMunge.exe", append(args, "-resample", "-checkid", "noabort")...); err != nil {
				return err
			}
		}
		return nil
	}
	err := all(banks, func() error { return j.Tools.Munge(work, "ConfigMunge.exe", "*.snd", "munged", "-hashstrings") })
	if err != nil {
		return err
	}
	if err := j.Tools.Pack(work, "*.req", "munged", `..\own\sound`); err != nil {
		return err
	}
	var errs []error
	for _, r := range reqs {
		errs = append(errs, made(filepath.Join(out, base(r)+".lvl")))
	}
	return errors.Join(errs...)
}
