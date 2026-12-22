package release

import (
	"os"
	"path/filepath"
	"testing"

	"bf2/internal/install"
)

func pack(version string, mods ...install.Component) *install.Payload {
	return &install.Payload{Version: version, Kind: install.KindMain, Components: mods}
}

func mod(id, version, sha string) install.Component {
	return install.Component{ID: id, Version: version, Files: []install.File{{Path: id + "/a.lvl", Sha: sha}}}
}

func TestNextVersion(t *testing.T) {
	past := []*install.Payload{pack("0.2.3"), pack("0.2.10", mod("vpm", "1.0", "old"))}
	for _, c := range []struct {
		name, now, sha, want, get string
		fails                     bool
	}{
		{name: "raised by hand", now: "0.3", sha: "new", get: "0.3"},
		{name: "the same files again", now: "0.2.10", sha: "old", get: "0.2.10"},
		{name: "made before, with other files", now: "0.2.10", sha: "new", get: "0.2.11"},
		{name: "asked for", now: "0.2.10", sha: "new", want: "1.0", get: "1.0"},
		{name: "older than the last", now: "0.2.10", sha: "new", want: "0.2.9", fails: true},
		{name: "not a version", now: "0.2.10", sha: "new", want: "--from", fails: true},
	} {
		got, err := nextVersion(pack(c.now, mod("vpm", "1.0", c.sha)), past, c.want)
		if got != c.get || (err != nil) != c.fails {
			t.Errorf("%s: %q, %v", c.name, got, err)
		}
	}
}

func TestUnraised(t *testing.T) {
	theirs := mod("bfx", "2.2", "new")
	theirs.Provides = "bfx"
	old := pack("0.1", mod("same", "1.0", "x"), mod("forgotten", "1.0", "x"), mod("raised", "1.0", "x"), mod("bfx", "2.2", "x"))
	now := pack("0.2", mod("same", "1.0", "x"), mod("forgotten", "1.0", "y"), mod("raised", "1.1", "y"), theirs, mod("added", "1.0", "y"))
	if got := unraised(now, old); len(got) != 1 || got[0] != "forgotten" {
		t.Error(got)
	}
	if got := unraised(now, nil); got != nil {
		t.Error(got)
	}
}

func TestRaised(t *testing.T) {
	for from, to := range map[string]string{"0.2.9": "0.2.10", "1.0": "1.0.1", "1.3.0": "1.3.1"} {
		if got := raised(from); got != to {
			t.Errorf("%s -> %s, not %s", from, got, to)
		}
	}
}

func TestSetVersion(t *testing.T) {
	path := filepath.Join(t.TempDir(), "mod.json")
	os.WriteFile(path, []byte("{\n\t\"id\": \"a\",\n\t\"version\": \"1.0\",\n\t\"about\": \"1.0\"\n}\n"), 0o644)
	if err := setVersion(path, "1.0", "1.0.1"); err != nil {
		t.Fatal(err)
	}
	b, _ := os.ReadFile(path)
	if string(b) != "{\n\t\"id\": \"a\",\n\t\"version\": \"1.0.1\",\n\t\"about\": \"1.0\"\n}\n" {
		t.Errorf("%s", b)
	}
	if setVersion(path, "1.0", "2.0") == nil {
		t.Error("changed a version that is not there")
	}
}
