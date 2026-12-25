//go:build linux

package main

import (
	"os"
	"path/filepath"
	"testing"
)

func TestExplain(t *testing.T) {
	folder := t.TempDir()
	os.MkdirAll(filepath.Join(folder, "src"), 0o755)
	os.WriteFile(filepath.Join(folder, "src", "a.cpp"), []byte("// FUNCTION: SWBF2 0x00401000\nvoid Bot::Think(float dt)\n{\n}\n\n"+
		"// FUNCTION: SWBF2 0x00402000\n// GLOBAL: SWBF2 0x01e30334\nconst char* Name(int)\n\n// SYNTHETIC: SWBF2 0x00403000\n// Bot::`scalar deleting destructor'\n"), 0o644)
	all, err := readFunctions(folder)
	if err != nil || len(all) != 3 {
		t.Fatal(all, err)
	}
	if f, _ := all.find(0x402010); f.name != "Name" {
		t.Error(f)
	}
	if f, _ := all.find(0x403000); f.name != "Bot::`scalar deleting destructor'" {
		t.Error(f)
	}
	if _, ok := all.find(0x400000); ok {
		t.Error("nothing is there")
	}
	got := all.explain("12:00 QUIET\n12:01 FREEZE: it is at 401234  eax 402000 ebx 0\n12:01   stack: 401300 d3d9.dll+4010 402004 402100 403001\n12:02 CRASH? at ntdll.dll+10  eax 0\n")
	want := "FREEZE: it is at 401234, Bot::Think+234  (a.cpp:2)\n    from 402004 Name  (a.cpp:8)\n    from 403001 Bot::`scalar deleting destructor'  (a.cpp:11)\nCRASH? at ntdll.dll+10\n"
	if got != want {
		t.Errorf("got\n%s\nwant\n%s", got, want)
	}
}
