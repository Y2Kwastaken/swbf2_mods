package lvl

import (
	"bytes"
	"os"
	"path/filepath"
	"slices"
	"testing"
)

func TestNames(t *testing.T) {
	if FNV("ATK") != FNV("atk") {
		t.Error("upper and lower case are the same name in the game")
	}
	if n := FNV("mapname.name.CDN"); n != 0xba24bc8e {
		t.Errorf("%#x", n)
	}
}

func script(name, body string) []byte {
	return Make("scr_", Make("NAME", Z(name)), Make("INFO", []byte{1}), Make("BODY", []byte(body)))
}

func TestChunks(t *testing.T) {
	b := Make("ucfb", script("one", "abc"), MakeLayer(FNV("inside"), script("two", "defgh")))
	if len(b)%4 != 0 {
		t.Error("chunks end on 4 bytes")
	}
	top, err := File(b)
	if err != nil {
		t.Fatal(err)
	}
	var names []string
	Walk(top, func(c Chunk) {
		if c.Tag == "scr_" {
			names = append(names, Text(Get(c.Body, "NAME"))+"="+string(Get(c.Body, "BODY")))
		}
	})
	if !slices.Equal(names, []string{"one=abc", "two=defgh"}) {
		t.Error(names)
	}
	if name, _ := top[1].Layer(); name != FNV("Inside") {
		t.Error("the layer's name")
	}
	for _, bad := range [][]byte{nil, []byte("ucfb"), b[:len(b)-6], []byte("not a level file")} {
		if _, err := File(bad); err == nil {
			t.Errorf("%q was read", bad)
		}
	}
}

func TestEditScripts(t *testing.T) {
	b := Make("ucfb", script("one", "abc"), MakeLayer(7, script("two", "defgh")), Make("tex_", []byte("left alone")))
	edit := func(to string) []byte {
		out, changed, err := EditScripts(b, func(name string, body []byte) ([]byte, error) {
			if name == "two" {
				return []byte(to), nil
			}
			return nil, nil
		})
		if err != nil || (to != "defgh") != slices.Equal(changed, []string{"two"}) {
			t.Fatal(changed, err)
		}
		return out
	}
	if !bytes.Equal(edit("defgh"), b) {
		t.Error("nothing changed, but the file did")
	}
	want := Make("ucfb", script("one", "abc"), MakeLayer(7, script("two", "a longer one")), Make("tex_", []byte("left alone")))
	if !bytes.Equal(edit("a longer one"), want) {
		t.Error("the sizes around the script are wrong")
	}
}

func TestFind(t *testing.T) {
	d := t.TempDir()
	os.MkdirAll(filepath.Join(d, "Data", "_LVL_PC"), 0o755)
	f := filepath.Join(d, "Data", "_LVL_PC", "Core.lvl")
	os.WriteFile(f, nil, 0o644)
	if got := Find(`data\_lvl_pc\core.lvl`, t.TempDir(), d); got != f {
		t.Error(got)
	}
	if got := Find("../core.LVL", filepath.Join(d, "Data", "_LVL_PC", "x")); got != f {
		t.Error(got)
	}
	if got := Find("data/none.lvl", d); got != "" {
		t.Error(got)
	}
}

func TestTexts(t *testing.T) {
	table := func(b []byte, language string) *Table {
		t.Helper()
		return texts(b[8:]).In(language)
	}
	game := texts(Make("ucfb", Locl("english", [][]byte{Entry("a", "one"), Entry("b", "two")}), Locl("german", [][]byte{Entry("a", "eins")}))[8:])
	theirs := texts(Make("ucfb", Locl("english", [][]byte{Entry("mapname.name.XYZ", "Their map")}))[8:])
	b := CoreLvl(game, []Text1{{"b", "2"}, {"c", "Größe – ok"}}, []Borrowed{{theirs, "XYZ"}}, nil, []string{"a"})
	en := table(b, "english")
	for key, want := range map[string]string{"a": "", "b": "2", "c": "Größe – ok", "mapname.name.XYZ": "Their map"} {
		if got := en.Get(FNV(key)); got != want {
			t.Errorf("%s: %q, not %q", key, got, want)
		}
	}
	if got := table(b, "german").Get(FNV("c")); got != "Größe – ok" {
		t.Errorf("every language gets our texts: %q", got)
	}
}
