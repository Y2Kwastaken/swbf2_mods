package build

import (
	"bytes"
	"errors"
	"slices"
	"strings"
	"testing"

	"bf2/internal/lvl"
)

func TestAddme(t *testing.T) {
	a := &addon{id: "TST", needs: []string{"BDT"}, maps: []*gameMap{
		{id: "NEW", name: "New map", eras: []eraName{{"c", "Old wars", "rep_icon"}}, missions: []mission{{era: "c", mode: "con"}, {era: "g", mode: "con", needs: []string{"BFX"}}}},
		{id: "TAT2", missions: []mission{{era: "x", mode: "ass"}}},
	}}
	if err := a.check(); err != nil {
		t.Fatal(err)
	}
	got := a.addme()
	for _, want := range []string{
		`if Installed({ "BDT" }) then`,
		`AddMap("NEW", { era_c = 1, mode_con_c = 1, change = { era_c = { name = "Old wars", icon2 = "rep_icon" } } }, { "NEWc_con" })`,
		`if Installed({ "BFX" }) then` + "\n\t\t" + `ExtendMap("NEW", { era_g = 1, mode_con_g = 1 }, { "NEWg_con" })`,
		`ExtendMap("TAT2", { era_x = 1, mode_assault_x = 1 }, { "TAT2x_ass" })`,
		`..\\..\\addon\\TST\\data\\_LVL_PC\\core.lvl`,
	} {
		if !strings.Contains(got, want) {
			t.Errorf("no %s in\n%s", want, got[strings.Index(got, "if Installed({"):])
		}
	}
	if strings.Contains(got, "@") {
		t.Error("a name was not filled in")
	}
	a.maps = append(a.maps, &gameMap{id: "tat2", missions: []mission{{era: "x", mode: "ass"}}})
	if a.check() == nil {
		t.Error("the same mission twice")
	}
}

func TestClearLeftovers(t *testing.T) {
	model := func(flags uint32, leftover byte) []byte {
		v := bytes.Repeat([]byte{1}, 28)
		v[11] = leftover
		return lvl.Make("shdw", lvl.Make("GSHD", lvl.Make("VBUF", lvl.Num(2), lvl.Num(28), lvl.Num(flags), v, v)))
	}
	m, other := model(0x780e, 0x5a), model(0x100e, 0x5a)
	clearLeftovers(m)
	clearLeftovers(other)
	if !bytes.Equal(m, model(0x780e, 0)) {
		t.Error("the unused byte is still what the munger's memory had")
	}
	if !bytes.Equal(other, model(0x100e, 0x5a)) {
		t.Error("vertices of another kind were changed")
	}
}

func TestAllErrors(t *testing.T) {
	one, two := errors.New("one"), errors.New("two")
	err := all(func() error { return one }, func() error { return nil }, func() error { return two })
	if !errors.Is(err, one) || !errors.Is(err, two) {
		t.Error("not every error is told:", err)
	}
	if err := all(); err != nil {
		t.Error(err)
	}
}

func TestReq(t *testing.T) {
	got := req(section("script", "a", "b"), section("texture"))
	if !strings.HasPrefix(got, "ucft") || !strings.Contains(got, `"a"`) || !slices.Contains(strings.Fields(got), `"script"`) {
		t.Error(got)
	}
}
