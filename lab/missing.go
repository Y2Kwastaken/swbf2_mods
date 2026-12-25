//go:build linux

package main

import (
	"bytes"
	_ "embed"
	"encoding/binary"
	"fmt"
	"io"
	"io/fs"
	"os"
	"path/filepath"
	"slices"
	"strings"
)

// lost is a name that the game looked for in the match and never found: a texture, a sound, a model...
type lost struct {
	kind, name string
	users      []string // classes, or files, of the addon that name it; nobody: it is the game's own files, or another mod's
}

// readLost reads what dll/missing.c wrote, and finds out who in the addons names it.
func readLost(file, folder string, addons []string) []lost {
	b, err := os.ReadFile(file)
	if err != nil {
		return nil
	}
	var all []lost
	for _, line := range strings.Split(string(b), "\n") {
		if f := strings.Split(strings.TrimSpace(line), "\t"); len(f) == 4 && len(f[3]) > 2 {
			all = append(all, lost{kind: f[0], name: f[3]})
		}
	}
	for _, a := range addons {
		filepath.WalkDir(filepath.Join(folder, filepath.Base(a)), func(path string, d fs.DirEntry, err error) error {
			if err != nil || d.IsDir() || !strings.EqualFold(filepath.Ext(path), ".lvl") {
				return nil
			}
			b, err := os.ReadFile(path)
			if err != nil {
				return nil
			}
			low := lower(b)
			for i := range all {
				for _, user := range users(b, low, all[i].name) {
					if user == "" {
						user = filepath.Base(path)
					}
					if !slices.Contains(all[i].users, user) {
						all[i].users = append(all[i].users, user)
					}
				}
			}
			return nil
		})
	}
	return all
}

// users are the classes in a .lvl that have the name as a value, "" for something else than a class. (A class is a chunk with TYPE, its name, and PROP
// for each value: a number and the text.)
func users(b, low []byte, name string) (out []string) {
	name = strings.ToLower(name)
	for at := 0; ; {
		i := bytes.Index(low[at:], []byte(name))
		if i < 0 {
			return out
		}
		i += at
		at = i + 1
		end := i + len(name)
		if i < 12 || end >= len(b) || b[end] != 0 && b[end] != ' ' { // (a sound's name may have " defer" after it)
			continue
		}
		if string(b[i-12:i-8]) != "PROP" {
			if b[i-1] < ' ' && !inScript(b, i) {
				out = append(out, "")
			}
			continue
		}
		if t := bytes.LastIndex(b[:i], []byte("TYPE")); t >= 0 && t+8 < i {
			out = append(out, text(b[t+8:i]))
		}
	}
}

// What five stock maps with Battlefront Extreme miss without any addon, as "kind name".
//
//go:embed known.txt
var known string

// lower is for binary files: bytes.ToLower takes them for text, and changes their length.
func lower(b []byte) []byte {
	out := bytes.Clone(b)
	for i, c := range out {
		if 'A' <= c && c <= 'Z' {
			out[i] = c | 0x20
		}
	}
	return out
}

// inScript is whether a place is in a script: words there need not be names.
func inScript(b []byte, i int) bool {
	s := bytes.LastIndex(b[:i], []byte("scr_"))
	return s >= 0 && i < s+8+int(binary.LittleEndian.Uint32(b[s+4:]))
}

func text(b []byte) string {
	if i := bytes.IndexByte(b, 0); i >= 0 {
		b = b[:i]
	}
	return string(b)
}

// reportLost lists what the addon itself names in vain, and only counts the rest. Without an addon it lists everything.
func reportLost(w io.Writer, build string, all []lost, ours bool) {
	seen := map[string]bool{}
	var lines, others []string
	usual := 0
	for _, l := range all {
		key := l.kind + " " + l.name
		if seen[key] {
			continue
		}
		seen[key] = true
		switch {
		case strings.Contains(known, "\n"+key+"\n"):
			usual++
		case !ours:
			lines = append(lines, "  "+key)
		case len(l.users) > 0:
			by := strings.Join(l.users[:min(len(l.users), 4)], ", ")
			if more := len(l.users) - 4; more > 0 {
				by += fmt.Sprintf(" and %d more", more)
			}
			lines = append(lines, fmt.Sprintf("  %s: %s", key, by))
		default:
			others = append(others, key)
		}
	}
	slices.Sort(lines)
	fmt.Fprintf(w, "\nLooked for and not found%s: %d\n", strings.TrimSuffix(" ("+build+")", " ()"), len(lines))
	for _, l := range lines {
		fmt.Fprintln(w, l)
	}
	if usual > 0 {
		fmt.Fprintf(w, "  (and %d of lab/known.txt, which the game or Battlefront Extreme always miss)\n", usual)
	}
	if len(others) > 0 {
		fmt.Fprintf(w, "  (and %d that the addon does not name itself: another mod's, or the map's)\n", len(others))
	}
}
