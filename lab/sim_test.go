//go:build linux

package main

import (
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"testing"
)

func TestSimCounts(t *testing.T) {
	counts := simCounts("x\nLAB: sim 3\tkills\t2 dw rifle\nLAB: sim 7\tkills\t2 dw rifle\r\nLAB: sim 60.5\ttime\tmatch\nLAB: shown\n")
	if n := counts["kills"]["2 dw rifle"]; n != 7 {
		t.Errorf("the last count of a key is the one that counts: %v", n)
	}
	if n := counts["time"]["match"]; n != 60.5 {
		t.Errorf("time %v", n)
	}
}

func TestFirstMatch(t *testing.T) {
	one := "LAB: starting a\nLAB: sim 120\ttime\tmatch\n"
	if text, over := firstMatch(one); over || text != one {
		t.Error("one match is not over")
	}
	if text, over := firstMatch(one + "LAB: starting a\nLAB: sim 60\ttime\tmatch\n"); !over || simCounts(text)["time"]["match"] != 120 {
		t.Errorf("the second match counts too: %v %q", over, text)
	}
}

func TestSimConfig(t *testing.T) {
	o := simOptions{
		minutes: 2,
		swap:    pairs{"a=b:2", "c=d"},
		count:   pairs{"a=4"},
		spawn:   pairs{"hero=1"},
		set:     pairs{"a.MaxHealth=300"},
		weapon:  pairs{"a:3=gun:2"},
	}
	text, err := o.config(3)
	if err != nil {
		t.Fatal(err)
	}
	for _, want := range []string{`["a"] = { "b", 2 }`, `["c"] = { "d" }`, `["a"] = 4`, `spawn = {["hero"] = 1`, `["MaxHealth"] = "300"`, `{ "a", 3, "gun", 2 }`, "player = 2", "posts = true", "length = 120"} {
		if !strings.Contains(text, want) {
			t.Errorf("no %s in %s", want, text)
		}
	}
	if luajit, err := exec.LookPath("luajit"); err == nil {
		script, err := os.ReadFile("sim.lua")
		if err != nil {
			t.Fatal(err)
		}
		file := filepath.Join(t.TempDir(), "match.lua")
		if err := os.WriteFile(file, append([]byte(text), script...), 0o644); err != nil {
			t.Fatal(err)
		}
		if out, err := exec.Command(luajit, "-bl", file).CombinedOutput(); err != nil {
			t.Errorf("%s", out)
		}
	}
	for _, bad := range []simOptions{{swap: pairs{"a"}}, {count: pairs{"a=b"}}, {spawn: pairs{"a=b"}}, {set: pairs{"a=3"}}, {weapon: pairs{"a=gun:2"}}} {
		if _, err := bad.config(0); err == nil {
			t.Errorf("%+v is accepted", bad)
		}
	}
}

// A build under another name lies beside the installed one, and the game plays the installed one: hours of measurements were worth nothing.
func TestHiddenAddon(t *testing.T) {
	l := Lab{Folder: t.TempDir()}
	addon := func(folder string) string {
		data := filepath.Join(folder, "data", "_LVL_PC")
		if err := os.MkdirAll(data, 0o755); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(filepath.Join(data, "mission.lvl"), []byte("NAMEMNPm_con\x00"), 0o644); err != nil {
			t.Fatal(err)
		}
		return folder
	}
	addon(l.data("addon", "DWM"))
	if err := l.hidden(addon(filepath.Join(t.TempDir(), "test_DWM")), "mnpm_con"); err == nil {
		t.Error("another name for the same mission is not noticed")
	}
	if err := l.hidden(addon(filepath.Join(t.TempDir(), "DWM")), "MNPm_con"); err != nil {
		t.Error(err)
	}
}
