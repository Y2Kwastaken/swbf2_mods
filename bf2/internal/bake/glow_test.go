package bake

import (
	"image"
	"image/color"
	"math"
	"testing"
)

func TestMapping(t *testing.T) {
	p := [3]v3{{1, 2, 3}, {4, 2, 3}, {1, 6, 5}}
	uv := [3][2]float64{{.25, .5}, {1.5, -2}, {.75, 3}}
	m := mapping(p, uv)
	for i, q := range p {
		if u, v := m.of(q); math.Abs(u-uv[i][0]) > 1e-9 || math.Abs(v-uv[i][1]) > 1e-9 {
			t.Errorf("corner %d: %g, %g", i, u, v)
		}
	}
	if w := m.wide(p[:]); math.Abs(w-5) > 1e-9 {
		t.Errorf("%g wide", w)
	}
}

// A sign that is red on one half and dark on the other, 3 meters over the floor and facing it, lights the floor red, more on its side, and not behind a wall.
func TestGlow(t *testing.T) {
	img := image.NewNRGBA(image.Rect(0, 0, 8, 8))
	for y := range 8 {
		for x := range 4 {
			img.SetNRGBA(x, y, color.NRGBA{255, 0, 0, 255})
		}
	}
	a, b, c, d := v3{0, 3, 0}, v3{8, 3, 0}, v3{0, 3, 2}, v3{8, 3, 2}
	sign := func(p [3]v3, uv [3][2]float64) tri {
		return tri{p: p, n: v3{0, -1, 0}, tex: "sign", baked: true, uv: mapping(p, uv)}
	}
	tris := []tri{sign([3]v3{a, b, d}, [3][2]float64{{0, 0}, {1, 0}, {1, 1}}), sign([3]v3{a, d, c}, [3][2]float64{{0, 0}, {1, 1}, {0, 1}}),
		{p: [3]v3{{-1, 0, -9}, {-1, 9, 0}, {-1, 0, 9}}, n: v3{1, 0, 0}, tex: "wall"}}
	l := &Look{Textures: map[string]Paint{"sign": {Keep: true, Glow: 4}}}
	l.glowers_ = l.glowers(tris, map[string]*image.NRGBA{"sign": img})
	w := sorted(tris)
	up := v3{0, 1, 0}
	near, far, behind := l.glow(w, v3{1, 0, 1}, up), l.glow(w, v3{7, 0, 1}, up), l.glow(w, v3{-2, 0, 0}, up)
	if near[0] < .1 || near[1] != 0 || far[0] >= near[0]*.6 || behind[0] != 0 {
		t.Errorf("near %v, at the dark side %v, behind the wall %v", near, far, behind)
	}
	if up := l.glow(w, v3{1, 4, 1}, v3{0, -1, 0}); up[0] != 0 {
		t.Error("it shines to its back")
	}
}
