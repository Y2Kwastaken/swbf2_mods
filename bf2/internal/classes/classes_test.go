package classes

import (
	"bytes"
	"io"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"bf2/internal/lvl"
)

// side is a side file with two clones. Only the first one carries the rifle and its shot.
func side(t *testing.T) *Side {
	t.Helper()
	unit := func(name string) []byte { return Make("unit", name, "com_inf", []Set{{"MaxHealth", "300"}}) }
	rifle := append(Make("ordnance", "rep_shot", "com_shot", []Set{{"MaxDamage", "40"}}),
		Make("weapon", "rep_rifle", "com_rifle", []Set{{"OrdnanceName", "rep_shot"}, {"GeometryName", "rifle"}, {"ShotDelay", "0.2"}, {"ShotDelay", "0.1"}})...)
	p := filepath.Join(t.TempDir(), "rep.lvl")
	b := lvl.Make("ucfb", lvl.MakeLayer(lvl.FNV("rep_inf"), append(rifle, unit("Rep_Inf")...)), lvl.MakeLayer(lvl.FNV("rep_pilot"), unit("rep_pilot")))
	if err := os.WriteFile(p, b, 0o644); err != nil {
		t.Fatal(err)
	}
	s, err := ReadSide(p)
	if err != nil {
		t.Fatal(err)
	}
	return s
}

func TestShow(t *testing.T) {
	s := side(t)
	text, err := s.Show("REP_RIFLE", map[uint32]string{lvl.FNV("ShotDelay"): "ShotDelay"})
	for _, want := range []string{"weapon rep_rifle  (made from com_rifle)", "ShotDelay                    0.2", "ShotDelay                    0.1"} {
		if err != nil || !strings.Contains(text, want) {
			t.Errorf("no %q in %s (%v)", want, text, err)
		}
	}
	if _, err := s.Show("rep_none", nil); err == nil {
		t.Error("a class that is not there")
	}
	if v := Value("shotdelay", "rep_rifle", s.Weapons); v != "0.1" {
		t.Errorf("the last value counts, not %s", v)
	}
}

func TestGunFile(t *testing.T) {
	s := side(t)
	gun := func(change func(*Gun)) ([]byte, error) {
		g := Gun{Name: "my_rifle", File: "rep.lvl", Parent: "rep_rifle", Weapon: []Set{{"ShotDelay", "0.5"}}, Ordnance: []Set{{"MaxDamage", "90"}},
			Give: []Give{{Unit: "rep_inf"}}}
		change(&g)
		return GunFile(g, "my", s, nil, io.Discard)
	}
	got, err := gun(func(*Gun) {})
	// the shot comes first: a weapon finds it while it loads. The model is said again
	want := lvl.Make("ucfb", Make("ordnance", "my_rifle_ord", "rep_shot", []Set{{"MaxDamage", "90"}}),
		Make("weapon", "my_rifle", "rep_rifle", []Set{{"GeometryName", "rifle"}, {"OrdnanceName", "my_rifle_ord"}, {"ShotDelay", "0.5"}}))
	if err != nil || !bytes.Equal(got, want) {
		t.Errorf("%q\nnot %q (%v)", got, want, err)
	}
	for why, change := range map[string]func(*Gun){
		"would crash":     func(g *Gun) { g.Give = []Give{{Unit: "rep_pilot"}} },
		"is no unit of":   func(g *Gun) { g.Give = []Give{{Unit: "cis_inf"}} },
		"no unit gets":    func(g *Gun) { g.Give = nil },
		"is no weapon of": func(g *Gun) { g.Parent = "rep_shot" },
		"the mod's name":  func(g *Gun) { g.Name = "rifle" },
		"letters, digits": func(g *Gun) { g.Name = "my rifle" },
	} {
		if _, err := gun(change); err == nil || !strings.Contains(err.Error(), why) {
			t.Errorf("%s: %v", why, err)
		}
	}
}
