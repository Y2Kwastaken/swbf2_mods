//go:build linux

package lab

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

const line = "F\t%\t1\t0\t1\t2\t3\t90\t400\t"

func moments(t *testing.T, guns ...string) []moment {
	t.Helper()
	text := "S\t100\n"
	for i, g := range guns {
		text += strings.Replace(line, "%", string(rune('1'+i))+"00", 1) + g + "\n"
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

func TestJudge(t *testing.T) {
	uses := []use{
		{unit: "a", name: "rifle", size: 50, shots: 50, reload: 1.5, asked: 1.5, loud: -33},
		{unit: "b", name: "pistols", shots: 50, reload: 8.1, asked: 1.25, loud: -33},
		{unit: "c", name: "launcher", size: 1, free: 9, loud: silent},
		{unit: "d", name: "dart", slot: 2, shots: 1, blocks: 2.9, blocked: true, loud: -60},
	}
	moves := []moving{{unit: "a", sprint: 9, jump: 2, jet: 6, jetLoudness: -34}, {unit: "b", sprint: 9, jump: 2, jet: 6, jetLoudness: -34}, {unit: "c", sprint: 9, jump: 2, jet: 6, jetLoudness: -43}}
	found := strings.Join(judge(uses, moves), "\n")
	for _, want := range []string{"b: pistols took 8.1 s to load", "c: launcher shoots without", "d: no shot from another weapon", "d: dart is very quiet", "c: its jetpack is very quiet"} {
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
