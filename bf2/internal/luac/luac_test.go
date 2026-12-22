package luac

import (
	"bytes"
	"os"
	"strings"
	"testing"

	"bf2/internal/lvl"
	"bf2/internal/repo"
)

func abx(op Op, a, bx int) Ins   { return Ins(op) | Ins(bx)<<6 | Ins(a)<<24 }
func abc(op Op, a, b, c int) Ins { return Ins(op) | Ins(c)<<6 | Ins(b)<<15 | Ins(a)<<24 }

// mission reads a side file and gives a team a unit:
//
//	ReadDataFile("SIDE\\rep.lvl", "rep_inf"); AddUnitClass("rep_inf")
func mission() *Function {
	text := func(s string) Const { return Const{Kind: 's', Text: s} }
	header := []byte("\x1bLua\x50\x01\x04\x04\x04\x06\x08\x09\x09\x04")
	return &Function{
		Header: append(header, 0, 0, 0, 0)[:18], Tail: []byte{0}, MaxStack: 3,
		K: []Const{text("ReadDataFile"), text(`SIDE\rep.lvl`), text("rep_inf"), text("AddUnitClass"), {Kind: 'n', Bits: 0x3f000000}, {}},
		Code: []Ins{
			abx(GetGlobal, 0, 0), abx(LoadK, 1, 1), abx(LoadK, 2, 2), abc(Call, 0, 3, 1),
			abx(GetGlobal, 0, 3), abx(LoadK, 1, 2), abc(Call, 0, 2, 1),
			abc(Return, 0, 1, 0),
		},
	}
}

func again(t *testing.T, f *Function) *Function {
	t.Helper()
	g, err := Parse(f.Dump())
	if err != nil {
		t.Fatal(err)
	}
	return g
}

func calls(f *Function) (out []string) {
	for _, c := range f.Calls() {
		out = append(out, c.Name+" "+strings.Join(c.Texts(), " "))
	}
	return out
}

func expect(t *testing.T, f *Function, want ...string) {
	t.Helper()
	if got := calls(again(t, f)); strings.Join(got, "\n") != strings.Join(want, "\n") {
		t.Errorf("got:\n%s", strings.Join(got, "\n"))
	}
}

func TestEdits(t *testing.T) {
	expect(t, mission(), `ReadDataFile SIDE\rep.lvl rep_inf`, "AddUnitClass rep_inf")

	f := mission()
	if n := f.SwapNames(map[string]string{"rep_inf": "my_inf"}); n["rep_inf"] != 1 {
		t.Error(n)
	}
	expect(t, f, `ReadDataFile SIDE\rep.lvl rep_inf`, "AddUnitClass my_inf") // (what is read stays)

	f = mission()
	if err := f.ReadNames("side/REP.lvl", []string{"rep_hero"}); err != nil {
		t.Error(err)
	}
	expect(t, f, `ReadDataFile SIDE\rep.lvl rep_inf rep_hero`, "AddUnitClass rep_inf")
	if mission().ReadNames(`SIDE\cis.lvl`, []string{"x"}) == nil {
		t.Error("a file that is not read got more names")
	}

	f = mission()
	if err := f.ReadAfter(`SIDE\rep.lvl`, "mine.lvl"); err != nil {
		t.Error(err)
	}
	expect(t, f, `ReadDataFile SIDE\rep.lvl rep_inf`, "ReadDataFile mine.lvl", "AddUnitClass rep_inf")
}

func TestDamaged(t *testing.T) {
	b := mission().Dump()
	for n := range len(b) - 1 {
		if _, err := Parse(b[:n]); err == nil {
			t.Fatalf("the first %d of %d bytes were read as a script", n, len(b))
		}
	}
}

func TestListings(t *testing.T) {
	if got := mission().Readable(); got != "ReadDataFile(\"SIDE\\\\rep.lvl\", \"rep_inf\")\nAddUnitClass(\"rep_inf\")\n" {
		t.Error(got)
	}
	if got := mission().Bytecode(); !strings.Contains(got, `r2 = "rep_inf"`) || !strings.Contains(got, "args r1..+2") {
		t.Error(got)
	}
}

// With the game installed: every script of its missions comes out again as it went in.
func TestGame(t *testing.T) {
	r, err := repo.Here()
	if err != nil {
		t.Skip(err)
	}
	b, err := os.ReadFile(lvl.Find("data/_lvl_pc/mission.lvl", r.Setting("SWBF2_GAMEDATA")))
	if err != nil {
		t.Skip("the game is not here")
	}
	n := 0
	_, changed, err := lvl.EditScripts(b, func(name string, body []byte) ([]byte, error) {
		f, err := Parse(body)
		if err != nil {
			return nil, err
		}
		if n++; !bytes.Equal(f.Dump(), body) {
			t.Error(name, "came out different")
		}
		f.Readable()
		f.Bytecode()
		return nil, nil
	})
	if err != nil || len(changed) > 0 || n < 100 {
		t.Error(n, changed, err)
	}
}
