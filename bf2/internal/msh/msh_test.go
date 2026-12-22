package msh

import (
	"fmt"
	"math"
	"slices"
	"testing"

	"bf2/internal/lvl"
)

func near(a, b float64) bool { return math.Abs(a-b) < 1e-9 }

func TestCRC(t *testing.T) {
	if CRC("bone_root") != 0x16e27226 || CRC("Bone_Root") != CRC("bone_root") {
		t.Errorf("%#x", CRC("bone_root"))
	}
}

func TestRotations(t *testing.T) {
	for _, q := range []Quat{{0, 0, 0, 1}, {1, 0, 0, 0}, {0, 1, 0, 0}, {0, 0, 1, 0}, {.5, .5, .5, .5}, {.8, 0, .6, 0}, {0, -.6, 0, .8}} {
		back := quaternion(matrix(q))
		same := 0.0
		for k := range q {
			same += q[k] * back[k]
		}
		if !near(math.Abs(same), 1) { // (q and -q are the same rotation)
			t.Errorf("%v came back as %v", q, back)
		}
	}
}

func TestPlaces(t *testing.T) {
	quarter := matrix(Quat{0, 0, math.Sqrt2 / 2, math.Sqrt2 / 2}) // x goes to y
	level := mat{{1, 0, 0}, {0, 1, 0}, {0, 0, 1}}
	bones := []Bone{{"hand", "arm", level, vec{1, 0, 0}}, {"arm", "", quarter, vec{0, 0, 5}}}
	if got := places(bones)["hand"].pos; !near(got[0], 0) || !near(got[1], 1) || !near(got[2], 5) {
		t.Error(got)
	}
	if o := ordered(bones); o[0].Name != "arm" || o[1].Name != "hand" {
		t.Error("a child before its parent: the munger would lose it")
	}
}

// key is a triangle whatever corner it starts at (not whatever way round).
func key(t triangle) string {
	i := slices.Index(t[:], min(t[0], t[1], t[2]))
	return fmt.Sprint(t[i], t[(i+1)%3], t[(i+2)%3])
}

func TestStrips(t *testing.T) {
	var tris []triangle // a sheet of 4 by 4 squares, and a triangle by itself
	for y := 0; y < 4; y++ {
		for x := 0; x < 4; x++ {
			a := 5*y + x
			tris = append(tris, triangle{a, a + 1, a + 5}, triangle{a + 1, a + 6, a + 5})
		}
	}
	tris = append(tris, triangle{100, 101, 102})
	var want, got []string
	for _, x := range tris {
		want = append(want, key(x))
	}
	all := strips(tris)
	for _, s := range all {
		for _, x := range triangles(s) {
			got = append(got, key(x))
		}
	}
	slices.Sort(want)
	slices.Sort(got)
	if !slices.Equal(got, want) {
		t.Errorf("%v\nbecame %v", want, got)
	}
	if len(all) > 8 {
		t.Errorf("%d strips for %d triangles", len(all), len(tris))
	}
}

func TestMaterialFlags(t *testing.T) {
	for made, want := range map[uint32]byte{0: 1, 1: 0, 0x10: 2, 0x4: 4 | 1, 0x88: 0x80 | 1} {
		if got, err := materialFlags(made); err != nil || got != want {
			t.Errorf("%#x: %#x, not %#x (%v)", made, got, want, err)
		}
	}
	if _, err := materialFlags(0x100); err == nil {
		t.Error("flags that nobody knows went through")
	}
}

func TestFaster(t *testing.T) {
	half := Quat{0, 0, math.Sqrt2 / 2, math.Sqrt2 / 2}
	minus := Quat{0, 0, -half[2], -half[3]} // the same rotation, written the other way
	m := Movement{Frames: 5, Joints: []Joint{{7, []Quat{half, minus, half, minus, half}, []vec{{0}, {1}, {2}, {3}, {4}}}}}
	f := m.Faster(3)
	j := f.Joints[0]
	if f.Frames != 3 || len(j.Pos) != 3 || !near(j.Pos[1][0], 2) || !near(j.Pos[2][0], 4) {
		t.Error(j.Pos)
	}
	for _, q := range m.Faster(4).Joints[0].Rot {
		if !near(math.Abs(q[2]), half[2]) || !near(math.Abs(q[3]), half[3]) {
			t.Errorf("the joint turned on its way: %v", q)
		}
	}
}

// Every part of a .msh that is written here has to come out as chunks again, and its sizes are multiples of 4.
func TestSource(t *testing.T) {
	s := Skeleton{{"bone_root", "", Quat{0, 0, 0, 1}, vec{}}, {"bone_head", "bone_root", Quat{0, 0, 0, 1}, vec{0, 1, 0}}}
	b := s.BasePose()
	if len(b)%4 != 0 || lvl.U32(b, 4) != uint32(len(b)-8) {
		t.Fatal("the size of the file is wrong")
	}
	body := lvl.Get(b, "HEDR")
	names := []string{}
	for _, c := range lvl.Whole(lvl.Get(body, "MSH2")) {
		if c.Tag == "MODL" {
			names = append(names, lvl.Text(lvl.Get(c.Body, "NAME")))
		}
	}
	if !slices.Equal(names, []string{"bone_root", "bone_head", "markers"}) {
		t.Error(names)
	}
	if n := lvl.U32(lvl.Get(lvl.Get(body, "ANM2"), "KFR3"), 0); n != 2 {
		t.Errorf("%d joints move", n)
	}
	if _, err := ReadBankSkeleton([]byte("LEKS\xff\xff\xff\x00"), nil); err == nil {
		t.Error("a bank that is cut off was read")
	}
}
