// Package lift takes models, textures, animations and combos out of another mod's side file, and turns them into source files that can be
// edited and that a build makes into a side file again (ScriptMod.pack).
package lift

import (
	"errors"
	"fmt"
	"image/png"
	"io"
	"maps"
	"os"
	"path/filepath"
	"slices"
	"strings"

	"bf2/internal/assets"
	"bf2/internal/lvl"
	"bf2/internal/msh"
	"bf2/internal/repo"
)

// Usage says how.
const Usage = `
  lift <settings.json> <side.lvl>       take models, textures and animations out of another mod's side file, as source files. They go into
                                        the folder named like the settings, and REPLACE what is there, with every change made to it
`

// Settings say what to lift (bfx_cis_plus/assets/bx.json is an example).
type Settings struct {
	About  []string `json:"about"`
	Layers []string `json:"layers"` // where the pieces are

	// Pieces are kinds of chunk and names, in the file's order. (A model comes with the skeleton just before it: names of skeletons are not
	// unique.)
	Pieces []struct {
		Kind string `json:"kind"`
		Name string `json:"name"`
	} `json:"pieces"`

	// Combos: attacks of melee weapons (they only have a number for a name), and values to write instead of theirs.
	Combos map[string]map[string]string `json:"combos"`
	// Options for the model munger, by model.
	Options map[string]string `json:"options"`

	// Animations: a bank only keeps numbers for the names of its bones and animations, so the names have to be said.
	Animations struct {
		Bones    string   `json:"bones"`    // the model whose bones the bank moves
		And      []string `json:"and"`      // more bones
		Names    []string `json:"names"`    // what its animations are called
		LeaveOut []string `json:"leaveOut"` // more names, of animations that are not wanted
	} `json:"animations"`
	// Faster: animations of the game's own ingame.lvl, on this skeleton and in fewer frames.
	Faster struct {
		Frames int               `json:"frames"`
		Names  map[string]string `json:"names"` // the game's, and what it is called here
	} `json:"faster"`
}

type piece struct {
	kind, name string
	body       []byte
	skeleton   []byte // of a model
}

// Run does `bf2 lift`.
func Run(args []string, modtools, game string, out io.Writer) error {
	if len(args) != 2 {
		return errors.New("lift what?\n" + Usage)
	}
	var s Settings
	if err := repo.ReadJSON(args[0], &s); err != nil {
		return err
	}
	pieces, err := s.find(args[1])
	if err != nil {
		return err
	}
	files := map[string][]byte{} // all of it first: nothing is replaced when something is wrong
	bank := map[string]piece{}
	var body []msh.Bone
	for _, p := range pieces {
		switch p.kind {
		case "tex_":
			err = texture(files, p)
		case "comb":
			var text string
			text, err = comboText(p.body, comboWords(modtools))
			for old, new := range s.Combos[p.name] {
				text = strings.ReplaceAll(text, " "+old+";", " "+new+";")
			}
			files["combos/"+p.name+".combo"] = []byte(text)
		case "modl":
			var bones []msh.Bone
			if bones, err = s.model(files, p); strings.EqualFold(p.name, s.Animations.Bones) {
				body = bones
			}
		case "zaf_", "zaa_":
			bank[p.kind] = p
		}
		if err != nil {
			return fmt.Errorf("%s %s: %w", p.kind, p.name, err)
		}
	}
	if len(bank) > 0 {
		if err := s.animations(files, bank, body, game); err != nil {
			return fmt.Errorf("the animations: %w", err)
		}
	}
	folder := strings.TrimSuffix(args[0], filepath.Ext(args[0]))
	if err := os.RemoveAll(folder); err != nil {
		return err
	}
	count := map[string]int{}
	for name, b := range files {
		path := filepath.Join(folder, filepath.FromSlash(name))
		if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
			return err
		}
		if err := os.WriteFile(path, b, 0o644); err != nil {
			return err
		}
		count[strings.Split(name, "/")[0]]++
	}
	for _, k := range slices.Sorted(maps.Keys(count)) {
		fmt.Fprintf(out, "== %s/%s: %d files\n", folder, k, count[k])
	}
	return nil
}

// find gets the pieces out of the file.
func (s *Settings) find(path string) ([]piece, error) {
	top, err := lvl.ReadFile(path)
	if err != nil {
		return nil, err
	}
	var out []piece
	seen := map[string]bool{}
	for _, c := range top {
		if c.Tag != "lvl_" {
			continue
		}
		layer, inside := c.Layer()
		if !slices.ContainsFunc(s.Layers, func(n string) bool { return lvl.FNV(n) == layer }) {
			continue
		}
		var skeleton []byte
		for _, k := range lvl.Whole(inside) {
			p := piece{kind: k.Tag, body: k.Body, name: lvl.Text(lvl.Get(k.Body, "NAME"))}
			wanted := false
			switch k.Tag {
			case "skel":
				skeleton = k.Body
			case "comb":
				for n := range s.Combos {
					if name := lvl.Get(k.Body, "NAME"); len(name) >= 4 && lvl.U32(name, 0) == lvl.FNV(n) {
						p.name, wanted = n, true
					}
				}
			default:
				for _, w := range s.Pieces {
					wanted = wanted || w.Kind == k.Tag && strings.EqualFold(w.Name, p.name)
				}
			}
			key := p.kind + strings.ToLower(p.name)
			if !wanted || seen[key] { // (the second unit has pieces of the first again)
				continue
			}
			seen[key] = true
			if p.kind == "modl" {
				p.skeleton = skeleton
			}
			out = append(out, p)
		}
	}
	for _, w := range s.Pieces {
		if !seen[w.Kind+strings.ToLower(w.Name)] {
			return nil, fmt.Errorf("%s has no %s %s", path, w.Kind, w.Name)
		}
	}
	return out, nil
}

func texture(files map[string][]byte, p piece) error {
	body, err := assets.Texture(p.body, "")
	if err != nil {
		return err
	}
	pic, err := readPicture(body)
	if err != nil {
		return err
	}
	var b strings.Builder
	if err := png.Encode(&b, pic.image); err != nil {
		return err
	}
	files["textures/"+p.name+".png"] = []byte(b.String())
	files["textures/"+p.name+".option"] = []byte(fmt.Sprintf("-format %s -maps %d", strings.ToLower(pic.format), pic.mips))
	return nil
}

func (s *Settings) model(files map[string][]byte, p piece) (bones []msh.Bone, err error) {
	if p.skeleton != nil {
		if bones, err = msh.ReadSkeleton(p.skeleton); err != nil {
			return nil, err
		}
	}
	m, err := msh.ReadModel(p.body)
	if err != nil {
		return nil, err
	}
	b, err := m.Source(bones)
	if err != nil {
		return nil, err
	}
	files["models/"+p.name+".msh"] = b
	if o := s.Options[p.name]; o != "" {
		files["models/"+p.name+".msh.option"] = []byte(o)
	}
	return bones, nil
}

func (s *Settings) animations(files map[string][]byte, bank map[string]piece, body []msh.Bone, game string) error {
	names := slices.Clone(s.Animations.And)
	for _, b := range body {
		names = append(names, b.Name)
	}
	skeleton, err := msh.ReadBankSkeleton(bank["zaf_"].body, names)
	if err != nil {
		return err
	}
	all, err := msh.ReadMovements(bank["zaa_"].body)
	if err != nil {
		return err
	}
	moves, err := msh.Named(all, append(slices.Clone(s.Animations.Names), s.Animations.LeaveOut...))
	if err != nil {
		return err
	}
	folder := "animations/" + bank["zaf_"].name + "/"
	files[folder+"basepose.msh"] = skeleton.BasePose()
	for n, m := range moves {
		if !slices.Contains(s.Animations.LeaveOut, n) {
			files[folder+n+".msh"] = skeleton.Source(n, m)
		}
	}
	return s.faster(files, folder, skeleton, game)
}

func (s *Settings) faster(files map[string][]byte, folder string, skeleton msh.Skeleton, game string) error {
	if len(s.Faster.Names) == 0 {
		return nil
	}
	top, err := lvl.ReadFile(lvl.Find("data/_lvl_pc/ingame.lvl", game))
	if err != nil {
		return err
	}
	found := map[string]bool{}
	lvl.Walk(top, func(c lvl.Chunk) {
		if c.Tag != "zaa_" || err != nil {
			return
		}
		moves, e := msh.ReadMovements(c.Body)
		if e != nil {
			err = e
			return
		}
		for _, m := range moves {
			for theirs, ours := range s.Faster.Names {
				if msh.CRC(theirs) == m.Name {
					found[theirs] = true
					files[folder+ours+".msh"] = skeleton.Source(ours, m.Faster(s.Faster.Frames))
				}
			}
		}
	})
	if err == nil && len(found) != len(s.Faster.Names) {
		err = errors.New("ingame.lvl does not have all of the animations to make faster")
	}
	return err
}
