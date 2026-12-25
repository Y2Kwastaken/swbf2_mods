package bake

import (
	"bytes"
	"slices"
	"testing"

	"bf2/internal/lvl"
)

func TestTerrainChanges(t *testing.T) {
	full := append(bytes.Repeat([]byte{9}, 24), 0, 100, 200, 7)
	packed := append(bytes.Repeat([]byte{9}, 12), 0, 100, 200, 7)
	patch := func(full, packed []byte) []byte {
		return lvl.Make("PTCH", lvl.Make("VBUF", nums(1, 28, 0x122), full), lvl.Make("VBUF", nums(1, 16, 0x5122), packed))
	}
	b := slices.Concat(lvl.Make("LTEX", lvl.Z("rock"), lvl.Z("sand"), lvl.Z("")), lvl.Make("DTLX", lvl.Z("old")), lvl.Make("LUMI", []byte{0, 255, 0, 0}),
		lvl.Make("PCHS", patch(full, packed)))
	got, err := Terrain{Detail: "snow", Textures: map[string]string{"rock": "stone"}, Least: 0.2, Gray: 1}.change(b)
	if err != nil {
		t.Fatal(err)
	}
	for f, at := range map[*[]byte]int{&full: 24, &packed: 12} { // (the middle of 0, 100 and 200, lifted by 0.2)
		copy((*f)[at:], []byte{131, 131, 131})
	}
	want := slices.Concat(lvl.Make("LTEX", lvl.Z("stone"), lvl.Z("sand"), lvl.Z("")), lvl.Make("DTLX", lvl.Z("snow")), lvl.Make("LUMI", []byte{51, 255, 51, 51}),
		lvl.Make("PCHS", patch(full, packed)))
	if !bytes.Equal(got, want) {
		t.Errorf("got %x\nwant %x", got, want)
	}
	if _, err := (Terrain{Textures: map[string]string{"mud": "stone"}}).change(b); err == nil {
		t.Error("a texture that the terrain does not have went through")
	}
}

func TestSwapAndHaze(t *testing.T) {
	tex := func(name, picture string) lvl.Chunk {
		return lvl.Chunk{Tag: "tex_", Body: slices.Concat(lvl.Make("NAME", lvl.Z(name)), lvl.Make("FMT_", []byte(picture)))}
	}
	top := []lvl.Chunk{tex("black", "none"), tex("junk", "good")}
	if err := (&Look{Swap: map[string]string{"black": "junk"}}).swap(top); err != nil || !bytes.Equal(top[0].Body, tex("black", "good").Body) {
		t.Errorf("%v %q", err, top[0].Body)
	}
	sky := func(v ...float64) []byte {
		return lvl.Make("SCOP", lvl.Make("DATA", nums(lvl.FNV("FogColor")), []byte{4}, floats(v...), nums(0)))
	}
	if got := (&Look{Fog: v3{1, 2, 3}}).haze(sky(9, 9, 9, 100)); !bytes.Equal(got, sky(1, 2, 3, 100)) {
		t.Errorf("got %x", got)
	}
}
