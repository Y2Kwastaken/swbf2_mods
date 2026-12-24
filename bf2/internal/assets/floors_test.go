package assets

import (
	"math"
	"testing"

	"bf2/internal/lvl"
)

// Of two plates that overlap at one height the smaller one moves a little; one beside them and one of another class stay.
func TestFloors(t *testing.T) {
	floats := func(v ...float32) (b []byte) {
		for _, x := range v {
			b = append(b, lvl.Num(math.Float32bits(x))...)
		}
		return b
	}
	model := func(name string, x float32) []byte {
		points := append(append(lvl.Num(2), lvl.Num(12)...), lvl.Num(2)...)
		return lvl.Make("modl", lvl.Make("NAME", lvl.Z(name)), lvl.Make("segm", lvl.Make("VBUF", points, floats(-x, 0, -x, x, 1, x))))
	}
	object := func(name, class string, x, y float32) []byte {
		return lvl.Make("inst", lvl.Make("INFO", lvl.Make("TYPE", lvl.Z(class)), lvl.Make("NAME", lvl.Z(name)),
			lvl.Make("XFRM", floats(1, 0, 0, 0, 1, 0, 0, 0, 1, x, y, 0))))
	}
	file := lvl.Make("ucfb", model("floor_big", 8), model("floor_small", 2), model("tree", 2), lvl.Make("wrld", lvl.Make("NAME", lvl.Z("map")),
		object("small", "floor_small", 7, 0), object("big", "floor_big", 0, 0), object("beside", "floor_small", 20, 0), object("tree", "tree", 0, 0)))
	got, err := Trim("map.lvl", file, Changes{Floors: []string{"floor_"}})
	if err != nil {
		t.Fatal(err)
	}
	top, _ := lvl.File(got)
	heights := map[string]float64{}
	lvl.Walk(top, func(c lvl.Chunk) {
		if c.Tag == "wrld" {
			for _, p := range lvl.Whole(c.Body) {
				if p.Tag == "inst" {
					info := lvl.Get(p.Body, "INFO")
					heights[lvl.Text(lvl.Get(info, "NAME"))] = float(lvl.Get(info, "XFRM"), 40)
				}
			}
		}
	})
	if h := heights["small"]; math.Abs(math.Abs(h)-floorGap) > 1e-6 || heights["big"] != 0 || heights["beside"] != 0 || heights["tree"] != 0 || len(heights) != 4 {
		t.Error(heights)
	}
}
