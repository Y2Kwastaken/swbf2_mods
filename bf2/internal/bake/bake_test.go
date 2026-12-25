package bake

import (
	"math"
	"os"
	"path/filepath"
	"slices"
	"strings"
	"testing"

	"bf2/internal/lvl"
)

// block is a class with a model: a square of 2r meters that looks up, 0 high.
func block(name, texture string, r float64) []byte {
	var v []byte
	for _, p := range [][2]float64{{-r, -r}, {-r, r}, {r, -r}, {r, r}} {
		v = append(v, floats(p[0], 0, p[1], 0, 1, 0, 0, 0)...)
	}
	return slices.Concat(
		lvl.Make("modl", lvl.Make("NAME", lvl.Z(name)), lvl.Make("INFO", nums(0, 0, 1, 0), floats(make([]float64, 12)...), nums(1, 500)),
			lvl.Make("segm", lvl.Make("INFO", nums(5, 4, 2)), lvl.Make("MTRL", make([]byte, 25)), lvl.Make("TNAM", nums(0), lvl.Z(texture)),
				lvl.Make("IBUF", nums(4), []byte{0, 0, 1, 0, 2, 0, 3, 0}), lvl.Make("VBUF", nums(4, 32, 0x222), v))),
		lvl.Make("entc", lvl.Make("BASE", lvl.Z("prop")), lvl.Make("TYPE", lvl.Z(name)), lvl.Make("PROP", nums(lvl.FNV("GeometryName")), lvl.Z(name))))
}

func put(class string, at v3) []byte {
	return object(class, class, [9]float64{1, 0, 0, 0, 1, 0, 0, 0, 1}, at)
}

func TestMap(t *testing.T) {
	game := t.TempDir()
	texture := func(n string) []byte { return lvl.Make("tex_", lvl.Make("NAME", lvl.Z(n))) }
	if err := os.WriteFile(filepath.Join(game, "cor1.lvl"), lvl.Make("ucfb", texture("stone"), texture("other")), 0o644); err != nil {
		t.Fatal(err)
	}
	settings := filepath.Join(game, "look.json")
	os.WriteFile(settings, []byte(`{"Bake": ["floor"], "Textures": {"old": {"Wall": "stone", "Size": [4, 4]}}, "From": ["cor1.lvl"],
		"Remove": [{"At": [0, 0], "Reach": 5, "Classes": ["tree"]}], "Place": [{"Class": "lamp", "At": [1, 0, 1]}],
		"Sun": {"To": [0, -1, 0], "Color": [0.6, 0.6, 0.6]}, "Sky": [0.4, 0.4, 0.4], "Horizon": [0.2, 0.2, 0.2], "Ground": [0.1, 0.1, 0.1],
		"Pieces": {"Zone": [-50, -50, 50, 50], "Near": 1, "Else": 4, "Far": 30, "Change": 0.1}}`), 0o644)
	look, err := Read(settings)
	if err != nil {
		t.Fatal(err)
	}
	// two floors in one plane, the small one inside of the large one, and a roof over one corner
	in := lvl.Make("ucfb", block("floor_large", "old", 8), block("floor_small", "old", 2), block("roof", "metal", 3),
		lvl.Make("wrld", put("floor_large", v3{}), put("floor_small", v3{0, .005, 0}), put("roof", v3{-6, 4, -6}), put("big_tree", v3{1, 0, 0}), put("big_tree", v3{7, 0, 0})))
	out, err := look.Map(in, game, game)
	if err != nil {
		t.Fatal(err)
	}
	again, err := look.Map(in, game, game)
	if err != nil || !slices.Equal(out, again) {
		t.Error("a second time gives something else")
	}

	top, err := lvl.File(out)
	if err != nil {
		t.Fatal(err)
	}
	var names []string
	covered, sunny, shady := 0., 0., 1.
	for _, c := range top {
		n := name(c.Body, "NAME")
		if c.Tag == "tex_" {
			names = append(names, n)
		}
		if c.Tag == "wrld" {
			for _, p := range kids(c.Body) {
				names = append(names, name(lvl.Get(p.Body, "INFO"), "TYPE"))
			}
		}
		if c.Tag != "modl" {
			continue
		}
		segments := 0
		for _, s := range kids(c.Body) {
			if s.Tag != "segm" {
				continue
			}
			segments++
			var v []byte
			wide := 0
			for _, q := range kids(s.Body) {
				if q.Tag == "VBUF" && lvl.U32(q.Body, 8)&0xf000 == 0 {
					v, wide = q.Body[12:], int(lvl.U32(q.Body, 4))
				}
			}
			ix := lvl.Get(s.Body, "IBUF")[4:]
			corner := func(k int) v3 {
				o := wide * (int(ix[2*k]) | int(ix[2*k+1])<<8)
				return v3{fl(v, o), fl(v, o+4), fl(v, o+8)}
			}
			size := 0.
			for k := range int(lvl.U32(lvl.Get(s.Body, "INFO"), 8)) {
				a, b, d := corner(k), corner(k+1), corner(k+2)
				if k%2 == 1 {
					a, b = b, a
				}
				w := b.sub(a).cross(d.sub(a))
				if w[1] < -1e-6 {
					t.Fatalf("%s: a triangle looks down", n)
				}
				size += w.len() / 2
			}
			switch {
			case strings.HasPrefix(n, "baked"):
				covered += size
				for o := 0; o < len(v); o += wide {
					sunny, shady = max(sunny, float64(v[o+24])/255), min(shady, float64(v[o+24])/255)
				}
			case strings.HasPrefix(n, "floor") && size > 0:
				t.Errorf("%s is still seen", n)
			case n == "roof" && size == 0:
				t.Error("the roof is gone")
			}
		}
		if got := int(lvl.U32(lvl.Get(c.Body, "INFO"), 8)); got != segments {
			t.Errorf("%s says %d segments, not %d", n, got, segments) // (the game hangs)
		}
	}
	if want := []string{"stone", "floor_large", "floor_small", "roof", "big_tree", "lamp", "baked_00", "baked_01", "baked_02", "baked_03"}; !slices.Equal(names, want) {
		t.Errorf("textures and objects: %v, not %v", names, want)
	}
	// (16 x 16 meters, and 5 cm of the large floor all along the edge of the small one, which lies a little higher)
	if want := 256 + 16*.05; math.Abs(covered-want) > .1 {
		t.Errorf("%.2f square meters are drawn, not %.2f: something is there twice, or missing", covered, want)
	}
	if sunny < .85 || sunny > 1 || shady > .4 {
		t.Errorf("light from %.2f to %.2f", shady, sunny)
	}
}

// A map's own copy of a borrowed thing goes, with its skeleton and its collision; everything else stays.
func TestInstead(t *testing.T) {
	c := func(tag, name string) lvl.Chunk {
		field := "NAME"
		switch tag {
		case "entc":
			field = "TYPE"
		case "prim", "skel":
			field = "INFO"
		}
		return lvl.Chunk{Tag: tag, Body: lvl.Make(field, lvl.Z(name))}
	}
	top := []lvl.Chunk{c("tex_", "leaf"), c("tex_", "stone"), c("skel", "tree"), c("modl", "Tree"), c("prim", "tree"), c("skel", "rock"), c("modl", "rock"), c("entc", "tree")}
	with := []lvl.Chunk{c("tex_", "leaf"), c("skel", "tree"), c("modl", "tree"), c("entc", "tree")}
	var got []string
	for _, k := range instead(top, with) {
		got = append(got, k.Tag+" "+name(k.Body, "NAME")+name(k.Body, "INFO"))
	}
	if want := []string{"tex_ stone", "skel rock", "modl rock"}; !slices.Equal(got, want) {
		t.Errorf("%q stay, not %q", got, want)
	}
}

// An object is moved, its neighbor stays, and a name that the map does not have is an error.
func TestMove(t *testing.T) {
	turn := [9]float64{1, 0, 0, 0, 1, 0, 0, 0, 1}
	world := slices.Concat(object("stairs", "Stairs6", turn, v3{1, 2, 3}), object("stairs", "stairs5", turn, v3{4, 5, 6}))
	l := &Look{Move: map[string]v3{"stairs6": {0, -.5, 0}}}
	b, err := l.furnish(world)
	if err != nil {
		t.Fatal(err)
	}
	for i, want := range []v3{{1, 1.5, 3}, {4, 5, 6}} {
		x := lvl.Get(lvl.Get(kids(b)[i].Body, "INFO"), "XFRM")
		if got := (v3{fl(x, 36), fl(x, 40), fl(x, 44)}); got != want {
			t.Errorf("at %v, not %v", got, want)
		}
	}
	l.Move["stairs7"] = v3{}
	if _, err := l.furnish(world); err == nil {
		t.Error("no error for an object that is not there")
	}
}

// A tilted step that a floor cuts through is found, with its depth. One that is clear of the floor, one of the same look and one in Fine are not.
func TestWalked(t *testing.T) {
	flat := func(inst int, tex string, y float64, dip float64) []tri { // 2 x 2 m, lower by dip along one side
		a, b, c, d := v3{0, y, 0}, v3{0, y - dip, 2}, v3{2, y - dip, 2}, v3{2, y, 0}
		n := b.sub(a).cross(c.sub(a)).unit()
		return []tri{{p: [3]v3{a, b, c}, n: n, inst: inst, tex: tex, baked: true}, {p: [3]v3{a, c, d}, n: n, inst: inst, tex: tex, baked: true}}
	}
	turn := [9]float64{1, 0, 0, 0, 1, 0, 0, 0, 1}
	world := slices.Concat(object("floor", "floor1", turn, v3{}), object("stairs", "Stairs1", turn, v3{}))
	l := &Look{}
	for _, k := range []struct {
		what string
		y    float64
		tex  string
		fine []string
		bad  bool
	}{{"through", .04, "step", nil, true}, {"clear", .1, "step", nil, false}, {"same look", .04, "stone", nil, false}, {"fine", .04, "step", []string{"stairs1"}, false}} {
		l.Fine = k.fine
		err := l.walked(world, append(flat(1, "stone", 0, 0), flat(2, k.tex, k.y, .08)...))
		if (err != nil) != k.bad {
			t.Errorf("%s: %v", k.what, err)
		}
		if err != nil && !strings.Contains(err.Error(), "4.0 cm") {
			t.Errorf("%s: how deep? %v", k.what, err)
		}
	}
}

// Both copies of a model's points move the way they face, and no other surface does.
func TestApart(t *testing.T) {
	l := &Look{Props: Props{Apart: map[string]float64{"banner": .25}}}
	box := floats(-1, -1, -1, 1, 1, 1)
	point := floats(0, .5, 0, -1, 0, 0, 0, 0)
	part := func(texture string) []byte {
		return lvl.Make("segm", lvl.Make("TNAM", nums(0), lvl.Z(texture)), lvl.Make("VBUF", nums(1, 20, 0xd322), packed(append(point[:24:24], make([]byte, 12)...), 1)),
			lvl.Make("VBUF", nums(1, 32, 0x222), point))
	}
	b, err := l.apart(slices.Concat(lvl.Make("INFO", nums(0, 0, 2, 0), box, box, nums(1, 5)), part("banner"), part("pole")))
	if err != nil {
		t.Fatal(err)
	}
	want := []float64{-.25, 0}
	for _, s := range kids(b) {
		if s.Tag != "segm" {
			continue
		}
		v := kids(s.Body)
		small := float64(int16(uint16(v[1].Body[12])|uint16(v[1].Body[13])<<8)) / most
		if x := fl(v[2].Body, 12); math.Abs(x-want[0]) > 1e-6 || math.Abs(small-want[0]) > .002 || fl(v[2].Body, 16) != .5 {
			t.Errorf("at %.3f and %.3f, not %.3f", x, small, want[0])
		}
		want = want[1:]
	}
}

// Points of neighbors that are nearly in one place are in one place afterwards, on the grid that the game's numbers can say exactly.
func TestWeld(t *testing.T) {
	polys := []poly{
		{p: []v3{{0, 0, 0}, {0, 0, 10}, {63.9993, 0, 10}, {64.0004, 0, 0}}, n: v3{0, 1, 0}},
		{p: []v3{{64.001, 0, 0}, {63.9999, .0004, 10}, {70, 0, 10}, {70, 0, 0}, {70, 0, .001}}, n: v3{0, 1, 0}},
	}
	weld(polys)
	if a, b := polys[0], polys[1]; a.p[3] != b.p[0] || a.p[2] != b.p[1] || len(b.p) != 4 {
		t.Errorf("%v and %v do not meet", a.p, b.p)
	}
	for _, p := range polys {
		for _, q := range p.p {
			if q != grid(q, p.step) {
				t.Errorf("%v is not on the grid", q)
			}
		}
	}
}

// The side of a slab that shows only at its very top is not taken for hidden.
func TestNarrow(t *testing.T) {
	var tris []tri
	quad := func(inst int, n, a, b, c, d v3) {
		for _, p := range [][3]v3{{a, b, c}, {a, c, d}} {
			tris = append(tris, tri{p: p, n: n, inst: inst, baked: true})
		}
	}
	quad(1, v3{0, 1, 0}, v3{-9, 0, -9}, v3{-9, 0, 9}, v3{9, 0, 9}, v3{9, 0, -9}) // the floor of a thick block
	quad(1, v3{0, -1, 0}, v3{-9, -9, -9}, v3{9, -9, -9}, v3{9, -9, 9}, v3{-9, -9, 9})
	quad(1, v3{1, 0, 0}, v3{9, -9, -9}, v3{9, 0, -9}, v3{9, 0, 9}, v3{9, -9, 9})
	quad(1, v3{-1, 0, 0}, v3{-9, -9, -9}, v3{-9, -9, 9}, v3{-9, 0, 9}, v3{-9, 0, -9})
	quad(1, v3{0, 0, 1}, v3{-9, -9, 9}, v3{9, -9, 9}, v3{9, 0, 9}, v3{-9, 0, 9})
	quad(1, v3{0, 0, -1}, v3{-9, -9, -9}, v3{-9, 0, -9}, v3{9, 0, -9}, v3{9, -9, -9})
	quad(2, v3{1, 0, 0}, v3{2, -2, -1}, v3{2, .04, -1}, v3{2, .04, 1}, v3{2, -2, 1}) // 4 cm of 2 m
	l := &Look{Pieces: Pieces{Zone: [4]float64{-9, -9, 9, 9}, Near: 1.5, Else: 6, Far: 30, Change: .2}}
	shown := 0.
	for _, p := range l.pieces(tris, nil) {
		if p.n[0] > .9 && p.p[0][0] < 3 {
			for _, q := range p.p {
				shown = max(shown, q[1])
			}
		}
	}
	if shown < .035 {
		t.Errorf("the side reaches up to %.3f, not 0.04", shown)
	}
}

// The street under a roof that has only an upper side stays, also where all that is above it is seen from behind. An object's floor there does not.
func TestGround(t *testing.T) {
	var tris []tri
	quad := func(tex string, y, size float64) {
		a, b, c, d := v3{-size, y, -size}, v3{-size, y, size}, v3{size, y, size}, v3{size, y, -size}
		for _, p := range [][3]v3{{a, b, c}, {a, c, d}} {
			tris = append(tris, tri{p: p, n: v3{0, 1, 0}, inst: len(tris)/2 + 1, tex: tex, baked: true})
		}
	}
	l := &Look{Pieces: Pieces{Zone: [4]float64{-9, -9, 9, 9}, Near: 1.5, Else: 6, Far: 30, Change: .2}}
	quad("roof", 1, 90)
	for tex, want := range map[string]float64{street: 324, "floor": 0} {
		tris = tris[:2]
		quad(tex, 0, 9)
		got := 0.
		for _, p := range l.pieces(tris, nil) {
			if p.p[0][1] < .5 {
				q := p.p
				if p.joined { // (its first point is the middle)
					q = q[1 : len(q)-1]
				}
				got += area(q)
			}
		}
		if math.Abs(got-want) > 1 {
			t.Errorf("%s: %.1f square meters are left, not %.1f", tex, got, want)
		}
	}
}

func TestStrips(t *testing.T) {
	got := strips([]uint16{0, 1, 2, 0, 2, 3, 4, 5, 6})
	var real [][3]uint16
	for k := 0; k+2 < len(got); k++ {
		a, b, c := got[k], got[k+1], got[k+2]
		if a == b || b == c || a == c {
			continue
		}
		if k%2 == 1 {
			a, b = b, a
		}
		for a > b || a > c { // (from the lowest)
			a, b, c = b, c, a
		}
		real = append(real, [3]uint16{a, b, c})
	}
	slices.SortFunc(real, func(a, b [3]uint16) int { return slices.Compare(a[:], b[:]) })
	area := map[[3]uint16]bool{}
	for _, r := range real {
		area[r] = true
	}
	if len(real) != 3 || !area[[3]uint16{4, 5, 6}] {
		t.Errorf("%v became %v", got, real)
	}
}

func TestSettings(t *testing.T) {
	p := filepath.Join(t.TempDir(), "look.json")
	for _, wrong := range []string{`{"Skye": [1, 1, 1]}`, `{}`, `{"Pieces": {"Near": 1, "Else": 4, "Far": 30, "Change": 0.1}, "Textures": {"a": {"Wall": "b"}}}`} {
		os.WriteFile(p, []byte(wrong), 0o644)
		if _, err := Read(p); err == nil {
			t.Errorf("%s was taken", wrong)
		}
	}
}
