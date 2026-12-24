package build

import (
	"errors"
	"fmt"
	"image"
	"image/draw"
	_ "image/png"
	"os"
	"path/filepath"
	"slices"
	"strings"

	"bf2/internal/classes"
	"bf2/internal/lvl"
	"bf2/internal/msh"
)

// sideFileOf makes a side file of a mod's own (ScriptMod.pack): what is in assets/<name>/ (textures, animations, models, combos), munged, then
// its classes. It also gives the names of its units, in lower case.
func (j *job) sideFileOf(p *pack, mod string, parents *classes.Side) ([]byte, map[string]bool, error) {
	name := strings.TrimSuffix(strings.TrimPrefix(p.file, mod+"_"), ".lvl")
	folder := filepath.Join(j.project, "assets", name)
	raw, err := j.pieces(folder)
	if err != nil {
		return nil, nil, err
	}
	if len(raw) == 0 {
		return nil, nil, fmt.Errorf("no pieces in %s", folder)
	}
	body := slices.Concat(raw...)
	mine, err := lvl.Chunks(body)
	if err != nil {
		return nil, nil, err
	}
	s := &sideClasses{p: p, name: name, parents: parents, made: map[string]string{}, models: map[string]bool{}, points: map[string]map[string]bool{}}
	if err := s.readModels(mine); err != nil {
		return nil, nil, err
	}
	var texts []lvl.Text1
	var made []byte
	units := map[string]bool{}
	for _, c := range p.classes {
		if err := s.check(c); err != nil {
			return nil, nil, err
		}
		key := classes.WeaponKey(c.name)
		if c.kind == "unit" {
			key = classes.UnitKey(c.name)
			units[strings.ToLower(c.name)] = true
		}
		made = append(made, classes.Make(c.kind, c.name, c.parent, c.values)...)
		if c.label != "" {
			texts = append(texts, lvl.Text1{Key: key, Text: c.label})
		}
	}
	return lvl.Make("ucfb", classes.Labels(texts, j.texts), body, made), units, nil
}

// pieces makes everything but the classes of a side file.
func (j *job) pieces(folder string) ([][]byte, error) {
	var pieces [5][][]byte
	var errs [5]error
	all( // (each writes its own folder)
		func() error { pieces[0], errs[0] = j.textures(folder + "/textures"); return nil },
		func() error { pieces[1], errs[1] = j.animations(folder + "/animations"); return nil },
		func() error { pieces[2], errs[2] = j.models(folder + "/models"); return nil },
		func() error { pieces[3], errs[3] = j.configs(folder+"/effects", "fx", "fx__"); return nil },
		func() error { pieces[4], errs[4] = j.configs(folder+"/combos", "combo", "comb"); return nil },
	)
	return slices.Concat(pieces[:]...), errors.Join(errs[:]...)
}

// sideClasses finds mistakes in the classes of a side file.
type sideClasses struct {
	p       *pack
	name    string
	parents *classes.Side
	made    map[string]string          // the classes so far, with their kind
	models  map[string]bool            // the models that are there
	points  map[string]map[string]bool // the bones of each model of the mod
}

func (s *sideClasses) readModels(mine []lvl.Chunk) error {
	theirs, err := lvl.ReadFile(s.parents.Path)
	if err != nil {
		return err
	}
	lvl.Walk(theirs, func(c lvl.Chunk) {
		if c.Tag == "modl" {
			s.models[strings.ToLower(lvl.Text(lvl.Get(c.Body, "NAME")))] = true
		}
	})
	bones := map[string]bool{}
	for _, c := range mine { // (a model's skeleton comes just before it)
		switch c.Tag {
		case "skel":
			list, err := msh.ReadSkeleton(c.Body)
			if err != nil {
				return err
			}
			bones = map[string]bool{}
			for _, b := range list {
				bones[strings.ToLower(b.Name)] = true
			}
		case "modl":
			n := strings.ToLower(lvl.Text(lvl.Get(c.Body, "NAME")))
			s.models[n], s.points[n] = true, bones
		}
	}
	return nil
}

func (s *sideClasses) check(c *packClass) error {
	n, parent := strings.ToLower(c.name), strings.ToLower(c.parent)
	if s.made[n] != "" || s.parents.Weapons[n] != nil || s.parents.Units[n] != nil {
		return fmt.Errorf("the name %s is taken, the game would skip it", c.name)
	}
	known := s.parents.Weapons
	if c.kind == "unit" {
		known = s.parents.Units
	}
	if known[parent] == nil && s.made[parent] != c.kind {
		return fmt.Errorf("%s is made from %s, which %s does not have", c.name, c.parent, s.p.parents)
	}
	last := map[string]string{}
	for _, v := range c.values {
		last[v.Key] = v.Value
		low := strings.ToLower(v.Value)
		switch v.Key {
		case "GeometryName", "HighResGeometry", "GeometryLowRes":
			if !s.models[low] {
				return fmt.Errorf("%s says %s %s, a model that is not in assets/%s and not in %s", c.name, v.Key, v.Value, s.name, s.p.parents)
			}
		case "OrdnanceName", "WeaponName":
			kind := map[string]string{"OrdnanceName": "ordnance", "WeaponName": "weapon"}[v.Key]
			if s.made[low] != kind && s.parents.Weapons[low] == nil {
				return fmt.Errorf("%s says %s %s, which nobody has", c.name, v.Key, v.Value)
			}
		}
	}
	if fire := last["FirePointName"]; c.kind == "weapon" && fire != "" {
		if bones := s.points[strings.ToLower(last["GeometryName"])]; bones != nil && !bones[strings.ToLower(fire)] {
			return fmt.Errorf("%s fires from %s, which its model %s does not have", c.name, fire, last["GeometryName"])
		}
	}
	s.made[n] = c.kind
	return nil
}

func files(pattern string) []string {
	f, _ := filepath.Glob(pattern) // (sorted)
	return f
}

func base(path string) string {
	b := filepath.Base(path)
	return strings.TrimSuffix(b, filepath.Ext(b))
}

// textures makes tex_ chunks from the pictures in a folder (name.png, and name.option with the munger's options). A texture has the name of
// its file.
func (j *job) textures(folder string) ([][]byte, error) { return j.texturesIn(folder, "textures") }

// texturesIn does that in a folder of its own.
func (j *job) texturesIn(folder, work string) (out [][]byte, err error) {
	pictures := files(folder + "/*.png")
	if len(pictures) == 0 {
		return nil, nil
	}
	if err := j.folders(work + "/munged"); err != nil {
		return nil, err
	}
	for _, f := range pictures {
		b, err := tga(f)
		if err == nil {
			err = save(j.path(work, base(f)+".tga"), b)
		}
		if err == nil {
			err = copyTo(strings.TrimSuffix(f, ".png")+".option", j.path(work, base(f)+".tga.option"))
		}
		if err != nil {
			return nil, err
		}
	}
	if err := j.Tools.Munge(j.path(work), "pc_TextureMunge.exe", "*.tga", "munged"); err != nil {
		return nil, err
	}
	for _, f := range pictures {
		top, err := lvl.ReadFile(j.path(work, "munged", base(f)+".texture"))
		if err != nil {
			return nil, fmt.Errorf("%s was not munged: %w", base(f), err)
		}
		for _, c := range top {
			out = append(out, lvl.Make(c.Tag, c.Body))
		}
	}
	return out, nil
}

// tga is a picture as an uncompressed 32 bit .tga, from the bottom up.
func tga(path string) ([]byte, error) {
	f, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer f.Close()
	src, _, err := image.Decode(f)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", path, err)
	}
	r := src.Bounds()
	p, ok := src.(*image.NRGBA)
	if !ok {
		p = image.NewNRGBA(r)
		draw.Draw(p, r, src, r.Min, draw.Src)
	}
	w, h := r.Dx(), r.Dy()
	out := []byte{0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, byte(w), byte(w >> 8), byte(h), byte(h >> 8), 32, 8}
	for y := h - 1; y >= 0; y-- {
		row := p.Pix[y*p.Stride:]
		for x := 0; x < w; x++ {
			c := row[4*x:]
			out = append(out, c[2], c[1], c[0], c[3])
		}
	}
	return append(append(out, make([]byte, 8)...), "TRUEVISION-XFILE.\x00"...), nil
}

// models makes skel, modl, gmod and coll chunks from the models in a folder (name.msh, and name.msh.option with the munger's options).
func (j *job) models(folder string) (out [][]byte, err error) {
	models := files(folder + "/*.msh")
	if len(models) == 0 {
		return nil, nil
	}
	if err := j.folders("models/munged"); err != nil {
		return nil, err
	}
	for _, f := range append(slices.Clone(models), files(folder+"/*.msh.option")...) {
		if err := copyTo(f, j.path("models", filepath.Base(f))); err != nil {
			return nil, err
		}
	}
	if err := j.Tools.Munge(j.path("models"), "pc_ModelMunge.exe", "*.msh", "munged"); err != nil {
		return nil, err
	}
	for _, f := range models {
		top, err := lvl.ReadFile(j.path("models/munged", base(f)+".model"))
		if err != nil {
			return nil, fmt.Errorf("%s was not munged: %w", base(f), err)
		}
		if !slices.ContainsFunc(top, func(c lvl.Chunk) bool { return c.Tag == "modl" }) {
			return nil, fmt.Errorf("%s: the munger found nothing to draw in it", filepath.Base(f))
		}
		for _, c := range top {
			if c.Tag == "modl" {
				clearLeftovers(c.Body)
			}
			out = append(out, lvl.Make(c.Tag, c.Body))
		}
	}
	return out, nil
}

// clearLeftovers zeroes the bytes that the munger never fills in: in the vertices of a skinned shadow, the fourth of the bone numbers holds
// whatever was in its memory, so the same model came out different in another folder.
func clearLeftovers(model []byte) {
	const skinnedShadow, size, unused = 0x780e, 28, 11
	for _, shadow := range lvl.Whole(model) {
		if shadow.Tag != "shdw" {
			continue
		}
		for _, mesh := range lvl.Whole(shadow.Body) {
			if mesh.Tag != "GSHD" {
				continue
			}
			for _, v := range lvl.Whole(mesh.Body) { // (a VBUF: how many, the size of one, what it has, the vertices)
				if v.Tag != "VBUF" || lvl.U32(v.Body, 4) != size || lvl.U32(v.Body, 8) != skinnedShadow {
					continue
				}
				for at := 12; at+size <= len(v.Body); at += size {
					v.Body[at+unused] = 0
				}
			}
		}
	}
}

// animations makes zaf_ and zaa_ chunks from the animation banks in a folder: one folder for each, with basepose.msh and its animations.
func (j *job) animations(folder string) (out [][]byte, err error) {
	for _, bank := range files(folder + "/*") {
		made, err := j.bank(bank)
		if err != nil {
			return nil, fmt.Errorf("the animations in %s: %w", bank, err)
		}
		out = append(out, made...)
	}
	return out, nil
}

func (j *job) bank(folder string) (out [][]byte, err error) {
	name, moves := filepath.Base(folder), files(folder+"/*.msh")
	work := j.path("animations", name)
	wanted := map[uint32]bool{}
	for _, f := range moves {
		if err := copyTo(f, filepath.Join(work, filepath.Base(f))); err != nil {
			return nil, err
		}
		if base(f) != "basepose" {
			wanted[msh.CRC(base(f))] = true
		}
	}
	if err := j.Tools.Run(work, "ZenAsset.exe", "/multimsh", "/writefiles", "/keepframe0", "/dest", name+".zaf", "/comp_debug", "0"); err != nil {
		return nil, err
	}
	for _, ext := range []string{"zaf", "zaa"} {
		b, err := os.ReadFile(filepath.Join(work, name+"."+ext))
		if err != nil {
			return nil, fmt.Errorf("ZenAsset made nothing: %w", err)
		}
		out = append(out, lvl.Make(ext+"_", lvl.Make("NAME", lvl.Z(name)), lvl.Make("BIN_", b)))
	}
	// it says nothing when it leaves things out
	if !strings.Contains(string(out[0]), "TNOJ") {
		return nil, errors.New("ZenAsset made a bank without joints")
	}
	made, err := msh.ReadMovements(out[1])
	if err != nil {
		return nil, err
	}
	n := 0
	for _, m := range made {
		if len(m.Joints) > 0 && wanted[m.Name] {
			n++
		} else if len(m.Joints) > 0 {
			return nil, fmt.Errorf("ZenAsset made an animation %08x that nobody asked for", m.Name)
		}
	}
	if n != len(wanted) {
		return nil, fmt.Errorf("ZenAsset made %d of the %d animations", n, len(wanted))
	}
	return out, nil
}

// configs makes chunks from the text files in a folder: comb from .combo (the attacks of melee weapons), fx__ from .fx (effects).
func (j *job) configs(folder, kind, tag string) (out [][]byte, err error) {
	texts := files(folder + "/*." + kind)
	if len(texts) == 0 {
		return nil, nil
	}
	if err := j.folders(kind + "/munged"); err != nil {
		return nil, err
	}
	for _, f := range texts {
		if err := copyTo(f, j.path(kind, filepath.Base(f))); err != nil {
			return nil, err
		}
	}
	if err := j.Tools.Munge(j.path(kind), "ConfigMunge.exe", "*."+kind, "munged"); err != nil {
		return nil, err
	}
next:
	for _, f := range texts {
		for _, m := range files(j.path(kind, "munged", base(f)+".*")) {
			top, _ := lvl.ReadFile(m)
			for _, c := range top {
				if c.Tag == tag {
					out = append(out, lvl.Make(c.Tag, c.Body))
					continue next
				}
			}
		}
		return nil, fmt.Errorf("ConfigMunge could not make %s", filepath.Base(f))
	}
	return out, nil
}
