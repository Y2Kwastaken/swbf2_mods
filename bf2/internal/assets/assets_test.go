package assets

import (
	"bytes"
	"strings"
	"testing"

	"bf2/internal/lvl"
)

func texture(name string, formats ...string) []byte {
	info := append(lvl.Num(uint32(len(formats))), strings.Join(formats, "")...)
	b := append(lvl.Make("NAME", lvl.Z(name)), lvl.Make("INFO", info)...)
	for _, f := range formats {
		b = append(b, lvl.Make("FMT_", lvl.Make("INFO", []byte(f), make([]byte, 12)))...)
	}
	return lvl.Make("tex_", b)
}

func TestTrim(t *testing.T) {
	plain, small := texture("sky", "DXT1", "R5G6", "X8R8"), texture("sky", "DXT1")
	own := lvl.Make("wrld", lvl.Make("NAME", lvl.Z("con")))
	file := lvl.Make("ucfb", texture("ground", "R5G6", "DXT3", "A8R8"),
		lvl.MakeLayer(lvl.FNV("map_con"), append(bytes.Clone(plain), own...)), lvl.MakeLayer(lvl.FNV("map_ctf"), plain), lvl.MakeLayer(lvl.FNV("map_hunt"), plain))
	got, err := Trim("map.lvl", file, Changes{Layers: []string{"map_con", "MAP_CTF"}})
	if err != nil {
		t.Fatal(err)
	}
	// only the wanted layers, no larger copies of a picture, and what both layers have only once, before them
	want := lvl.Make("ucfb", texture("ground", "R5G6", "DXT3"), small, lvl.MakeLayer(lvl.FNV("map_con"), own), lvl.MakeLayer(lvl.FNV("map_ctf"), nil))
	if !bytes.Equal(got, want) {
		t.Errorf("%q\nnot %q", got, want)
	}
	if _, err := Trim("map.lvl", file, Changes{Layers: []string{"map_tdm"}}); err == nil || !strings.Contains(err.Error(), "map_tdm") {
		t.Error("a layer that is missing:", err)
	}
}

func TestVehicles(t *testing.T) {
	spot := func(vehicle string) []byte {
		return lvl.Make("ucfb", lvl.Make("wrld", lvl.Make("NAME", lvl.Z("con")), lvl.Make("inst",
			lvl.Make("PROP", lvl.Num(lvl.FNV("ClassRepATK")), lvl.Z(vehicle)), lvl.Make("PROP", lvl.Num(lvl.FNV("ClassCISATK")), lvl.Z("rep_tank")))))
	}
	got, err := Trim("map.lvl", spot("Rep_Tank"), Changes{Vehicles: map[Vehicle]string{{"Rep", "rep_tank"}: "rep_walker"}})
	if err != nil || !bytes.Equal(got, spot("rep_walker")) {
		t.Errorf("%q %v", got, err)
	}
}

// Terrain that names no detail texture gets the plain one; one that has its own keeps it.
func TestTerrainDetail(t *testing.T) {
	file := func(detail string) []byte {
		return lvl.Make("ucfb", lvl.Make("tern", lvl.Make("LTEX", lvl.Z("ground")), lvl.Make("DTLX", lvl.Z(detail)), lvl.Make("PCHS", []byte{1, 2, 3, 4})))
	}
	for had, want := range map[string]string{"": "null_detailmap", "geo_detail": "geo_detail"} {
		got, err := Trim("map.lvl", file(had), Changes{})
		if err != nil || !bytes.Equal(got, file(want)) {
			t.Errorf("%q: %q %v", had, got, err)
		}
	}
}
