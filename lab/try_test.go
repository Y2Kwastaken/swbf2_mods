//go:build linux

package main

import (
	"os"
	"os/exec"
	"path/filepath"
	"slices"
	"strings"
	"testing"
)

func TestSteps(t *testing.T) {
	steps, err := parseSteps("forward 1s, roll left, fire x2, fire empty, turn -90, look 20, ready, jetpack 2s")
	if err != nil {
		t.Fatal(err)
	}
	want := [][]string{
		{"H 1000 17", "H 100"},
		{"H 350 30", "H 130 30 56", "H 700 30", "H 100"}, // (the roll is a key of its own, pressed while running)
		{"H 130 256", "H 100", "H 130 256", "H 100"},
		{"U 20000 256", "H 100"},
		{"T -90 0"},
		{"T 0 20"},
		{"R 40000"},
		{"H 130 57", "H 100", "H 2000 57", "H 100"},
	}
	for i, w := range want {
		if !slices.Equal(steps[i].ops, w) {
			t.Errorf("%s: %q, not %q", steps[i].Name, steps[i].ops, w)
		}
	}
	for _, bad := range []string{"", "dance", "turn", "turn left"} {
		if _, err := parseSteps(bad); err == nil {
			t.Errorf("%q is accepted", bad)
		}
	}
	if _, err := parseSteps(drillSteps); err != nil {
		t.Error(err)
	}
}

const frameLine = "F\t%\t1\t0\t1\t2\t3\t90\t400\t"

func moments(t *testing.T, guns ...string) []moment {
	t.Helper()
	text := "S\t100\n"
	for i, g := range guns {
		text += strings.Replace(frameLine, "%", string(rune('1'+i))+"00", 1) + g + "\n"
	}
	units, start, err := parseTrace(text + "F\t9") // (and half a line)
	if err != nil || len(units) != 1 || start != 100 {
		t.Fatal(units, start, err)
	}
	return units[0].moments
}

func TestShots(t *testing.T) {
	m := moments(t,
		"0,rifle,1,0,1,1,1.0000,3,50,1.00,0,0",
		"0,rifle,1,1,0,1,0.9400,3,50,1.00,0,0",   // three rounds
		"0,rifle,1,4,0,1.5,0.0000,3,50,1.00,0,0", // the reload key
		"0,rifle,1,0,0,1,1.0000,2,50,1.00,0,0")
	var n []int
	for i := 1; i < len(m); i++ {
		n = append(n, shots(m[i-1].gun(0), m[i].gun(0)))
	}
	if !slices.Equal(n, []int{3, 0, 0}) {
		t.Errorf("shots %v", n)
	}
	sword := moments(t, "0,sword,1,0,1,1,1,3,50,1,0,1", "0,sword,1,1,0,1,1,3,50,1,0,1", "0,sword,1,1,0,1,1,3,50,1,0,1")
	if shots(sword[0].gun(0), sword[1].gun(0)) != 1 || shots(sword[1].gun(0), sword[2].gun(0)) != 0 {
		t.Error("a swing is one use")
	}
	// the Heavy's launcher of Death Watch had an endless clip, and nobody noticed for a week
	l := moments(t, "0,launcher,1,1,0,0.01,1,4,1,1,0,0", "0,launcher,1,0,0,0.01,1,4,1,1,0,0", "0,launcher,1,0,0.1,0.01,1,4,1,1,0,0")
	if !free(l[0].gun(0), l[1].gun(0), l[2].gun(0)) {
		t.Error("a shot that takes no round is not noticed")
	}
}

// hurt kills 300 health in so many seconds.
func hurt(seconds float64) *harm {
	return &harm{times: []float64{0, seconds * 500, seconds * 1000}, each: []float64{100, 100, 100}}
}

func TestHarms(t *testing.T) {
	u := tried{hits: []hit{{left: 1000}, {ms: 100, weapon: "rifle", left: 900}, {ms: 200, weapon: "dart", left: 850}, {ms: 600, weapon: "rifle", left: 700},
		{ms: 5000, left: 1000}, {ms: 5100, weapon: "sword", left: 600}}} // (a new target in between)
	h := u.harms()
	if len(h) != 3 || h[0].total != 250 || h[1].total != 50 || h[2].total != 400 {
		t.Fatalf("%+v %+v %+v", h[0], h[1], h[2])
	}
	if s := h[0].kills(200); s != 0.5 {
		t.Errorf("kills in %v", s)
	}
	if s := h[0].kills(2000); s != -1 {
		t.Errorf("never kills, but: %v", s)
	}
}

func TestMissing(t *testing.T) {
	b := []byte("\xffABC\xfe\x80Z")
	if string(lower(b)) != "\xffabc\xfe\x80z" || string(b) != "\xffABC\xfe\x80Z" {
		t.Errorf("%q", lower(b))
	}
	var out strings.Builder
	reportLost(&out, "", []lost{{"texture", "my_body", []string{"my.lvl"}}, {"texture", "my_body", nil}, {"sound", "theirs", nil}, {"texture", "loading", nil}}, true)
	for _, want := range []string{"not found: 1\n", "  texture my_body: my.lvl\n", "(and 1 of lab/known.txt", "(and 1 that the addon does not name"} {
		if !strings.Contains(out.String(), want) {
			t.Errorf("no %q in %s", want, out.String())
		}
	}
}

func TestJudge(t *testing.T) {
	uses := []use{
		{unit: "a", name: "rifle", size: 50, shots: 50, reload: 1.5, asked: 1.5, loud: -33, hit: hurt(0.6)},
		{unit: "b", name: "pistols", shots: 50, reload: 8.1, asked: 1.25, loud: -33},
		{unit: "c", name: "launcher", size: 1, free: 9, loud: silent},
		{unit: "d", name: "dart", slot: 2, shots: 1, blocks: 2.9, blocked: true, loud: -60},
		{unit: "e", name: "cannon", size: 30, shots: 30, loud: -33, hit: hurt(6)},
		{unit: "f", name: "blaster", size: 30, shots: 30, loud: -33},
	}
	for range 5 {
		uses = append(uses, use{unit: "a", name: "rifle", size: 50, shots: 50, loud: -33, hit: hurt(0.5)})
	}
	moves := []moving{{unit: "a", health: 300, sprint: 9, jump: 2, jet: 6, jetLoudness: -34}, {unit: "b", health: 300, sprint: 9, jump: 2, jet: 6, jetLoudness: -34}, {unit: "c", health: 300, sprint: 9, jump: 2, jet: 6, jetLoudness: -43}}
	found := strings.Join(judge(uses, moves), "\n")
	for _, want := range []string{"b: pistols took 8.1 s to load", "c: launcher shoots without", "d: no shot from another weapon", "d: dart is very quiet", "c: its jetpack is very quiet", "e: cannon kills a unit of 300 health in 6.0 s", "f: blaster: 30 shots, and none hurt"} {
		if !strings.Contains(found, want) {
			t.Errorf("no %q in\n%s", want, found)
		}
	}
	if strings.Contains(found, "a: ") {
		t.Errorf("nothing is wrong with a:\n%s", found)
	}
}

func TestLoudness(t *testing.T) {
	loud := make([]int16, rate/5*2)
	for i := range loud {
		loud[i] = int16(8000 * (1 - i/2%48/24*2)) // 1000 Hz
	}
	if v := loudness(loud); v < -14 || v > -10 {
		t.Errorf("%.1f dB", v)
	}
	if v := loudness(make([]int16, 9600)); v != silent {
		t.Errorf("silence is %.1f dB", v)
	}
}

func TestSources(t *testing.T) {
	if _, err := exec.LookPath("i686-w64-mingw32-gcc"); err == nil {
		if dll, err := helperDLL(); err != nil || len(dll) == 0 {
			t.Error(err)
		}
	}
	luajit, err := exec.LookPath("luajit")
	if err != nil {
		t.Skip("no luajit")
	}
	file := filepath.Join(t.TempDir(), "try.lua")
	if err := os.WriteFile(file, []byte("local CONFIG = {}\n"+tryScript), 0o644); err != nil {
		t.Fatal(err)
	}
	if out, err := exec.Command(luajit, "-bl", file).CombinedOutput(); err != nil {
		t.Errorf("%s", out)
	}
}
