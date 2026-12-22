package hud

import (
	"bytes"
	"math"
	"testing"

	"bf2/internal/lvl"
)

func data(name string, text string, values ...float32) []byte {
	b := append(lvl.Num(lvl.FNV(name)), byte(len(values)+1))
	b = append(b, lvl.Num(uint32(4*(len(values)+1)))...)
	for _, v := range values {
		b = append(b, lvl.Num(math.Float32bits(v))...)
	}
	return lvl.Make("DATA", b, lvl.Num(uint32(len(text)+1)), lvl.Z(text))
}

func TestNotAHud(t *testing.T) {
	for _, b := range [][]byte{nil, []byte("no level file"), lvl.Make("ucfb", lvl.Make("hud_", data("FileInfo", "2playerhud")))} {
		if _, err := Shrink(b, 75, true); err == nil {
			t.Errorf("%q was shrunk", b)
		}
	}
}

func TestSameSize(t *testing.T) {
	hud := lvl.Make("hud_", data("FileInfo", "1playerhud"), data("Group", "player1map"), lvl.Make("SCOP", data("Position", "Viewport", .9, .1)))
	file := lvl.Make("ucfb", hud)
	got, err := Shrink(file, 100, true)
	if err != nil || !bytes.Equal(got, file) {
		t.Errorf("%q\nnot %q (%v)", got, file, err)
	}
	if _, err := Shrink(file, 75, true); err == nil {
		t.Error("a HUD without most of its panels went through: the small HUD would be half done")
	}
}
