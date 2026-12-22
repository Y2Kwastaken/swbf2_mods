// Package lvl reads and writes the game's .lvl files. A .lvl is a tree of chunks: a 4 character tag, a little-endian size, the body,
// and zeros up to a multiple of 4. A `lvl_` chunk is a layer: the number of its name, a size, then chunks. Names are kept as numbers (FNV).
package lvl

import (
	"bytes"
	"encoding/binary"
	"fmt"
	"os"
	"path/filepath"
	"sort"
	"strings"
)

// Chunk is one piece of a file.
type Chunk struct {
	Tag  string
	Body []byte
	Raw  []byte // the chunk as it stands in the file: tag, size, body and the zeros after it
}

// FNV is the number the game keeps for a name (layers, text keys, properties): FNV-1a, ignoring case.
func FNV(s string) uint32 {
	h := uint32(0x811c9dc5)
	for i := 0; i < len(s); i++ {
		h = (h ^ uint32(s[i]|0x20)) * 0x01000193
	}
	return h
}

// U32 is the little-endian number at an offset.
func U32(b []byte, at int) uint32 { return binary.LittleEndian.Uint32(b[at:]) }

// Num is a number as the game's files hold it.
func Num(v uint32) []byte { return binary.LittleEndian.AppendUint32(nil, v) }

// Chunks lists the chunks in b. One that is cut off is an error.
func Chunks(b []byte) ([]Chunk, error) {
	out, rest := split(b)
	if rest >= 0 {
		return nil, fmt.Errorf("chunk %q at %d is cut off", b[rest:rest+4], rest)
	}
	return out, nil
}

// Whole lists the chunks in b up to the first one that is cut off: for looking around in bodies that may hold something else.
func Whole(b []byte) []Chunk {
	out, _ := split(b)
	return out
}

func split(b []byte) (out []Chunk, cut int) {
	for p := 0; p+8 <= len(b); {
		end := p + 8 + int(U32(b, p+4))
		if end > len(b) {
			return out, p
		}
		next := p + 8 + ((end - p - 8 + 3) &^ 3)
		out = append(out, Chunk{Tag: string(b[p : p+4]), Body: b[p+8 : end], Raw: b[p:min(next, len(b))]})
		p = next
	}
	return out, -1
}

// File is the chunks of a whole .lvl.
func File(b []byte) ([]Chunk, error) {
	if len(b) < 8 || string(b[:4]) != "ucfb" {
		return nil, fmt.Errorf("not a .lvl file")
	}
	end := 8 + int(U32(b, 4))
	if end > len(b) {
		return nil, fmt.Errorf("the file is cut off")
	}
	return Chunks(b[8:end])
}

// ReadFile is the chunks of a .lvl on disk.
func ReadFile(path string) ([]Chunk, error) {
	b, err := os.ReadFile(path)
	if err != nil {
		return nil, err
	}
	c, err := File(b)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", path, err)
	}
	return c, nil
}

// Layer is the number of a `lvl_` chunk's name, and what is in it.
func (c Chunk) Layer() (name uint32, inside []byte) { return U32(c.Body, 0), c.Body[8:] }

// Walk calls f for every chunk, and after a layer for the ones inside it.
func Walk(chunks []Chunk, f func(Chunk)) {
	for _, c := range chunks {
		f(c)
		if c.Tag == "lvl_" {
			_, inside := c.Layer()
			Walk(Whole(inside), f)
		}
	}
}

// Get is the body of the first chunk with a tag in b, or nil.
func Get(b []byte, tag string) []byte {
	for _, c := range Whole(b) {
		if c.Tag == tag {
			return c.Body
		}
	}
	return nil
}

// Make is a chunk with this body.
func Make(tag string, body ...[]byte) []byte {
	n := 0
	for _, b := range body {
		n += len(b)
	}
	out := make([]byte, 0, 8+n+3)
	out = append(out, tag...)
	out = binary.LittleEndian.AppendUint32(out, uint32(n))
	for _, b := range body {
		out = append(out, b...)
	}
	return append(out, make([]byte, -n&3)...)
}

// MakeLayer is a `lvl_` chunk.
func MakeLayer(name uint32, inside []byte) []byte {
	return Make("lvl_", Num(name), Num(uint32(len(inside))), inside)
}

// Text is a name kept as text that ends in a zero.
func Text(b []byte) string {
	if i := bytes.IndexByte(b, 0); i >= 0 {
		b = b[:i]
	}
	r := make([]rune, len(b)) // (Latin-1)
	for i, c := range b {
		r[i] = rune(c)
	}
	return string(r)
}

// Z is a text as the files keep it, with its zero.
func Z(s string) []byte { return append([]byte(s), 0) }

// Find is a file or folder below the first of these folders that has it, written with / or \ (and ".."). Upper and lower case do
// not matter, as in Windows. It is "" when nothing is there.
func Find(path string, folders ...string) string {
next:
	for _, d := range folders {
		for _, p := range strings.Split(strings.ReplaceAll(path, "\\", "/"), "/") {
			if p == ".." {
				d = filepath.Dir(d)
				continue
			}
			list, _ := os.ReadDir(d)
			found := ""
			for _, e := range list {
				if strings.EqualFold(e.Name(), p) && (found == "" || e.Name() == p) {
					found = e.Name()
				}
			}
			if found == "" {
				continue next
			}
			d = filepath.Join(d, found)
		}
		return d
	}
	return ""
}

// EditScripts changes scripts of a mission.lvl (`scr_` chunks, many of them inside layers). edit gives the new body of a script, or nil
// to keep it. Every other byte stays as it was. It also gives the names of the scripts that changed, sorted.
func EditScripts(b []byte, edit func(name string, body []byte) ([]byte, error)) ([]byte, []string, error) {
	top, err := File(b)
	if err != nil {
		return nil, nil, err
	}
	var changed []string
	var rewrite func([]Chunk) ([]byte, error)
	rewrite = func(chunks []Chunk) ([]byte, error) {
		var out []byte
		for _, c := range chunks {
			switch c.Tag {
			case "scr_":
				name, body := Text(Get(c.Body, "NAME")), Get(c.Body, "BODY")
				made, err := edit(name, body)
				if err != nil {
					return nil, err
				}
				if made == nil || bytes.Equal(made, body) {
					break
				}
				changed = append(changed, name)
				var parts []byte
				for _, k := range Whole(c.Body) {
					if k.Tag == "BODY" {
						parts = append(parts, Make("BODY", made)...)
					} else {
						parts = append(parts, k.Raw...)
					}
				}
				out = append(out, Make("scr_", parts)...)
				continue
			case "lvl_":
				_, inside := c.Layer()
				kids, err := Chunks(inside)
				if err != nil {
					return nil, err
				}
				made, err := rewrite(kids)
				if err != nil {
					return nil, err
				}
				size := int(U32(c.Body, 4)) + len(made) - len(inside)
				out = append(out, Make("lvl_", c.Body[:4], Num(uint32(size)), made)...)
				continue
			}
			out = append(out, c.Raw...)
		}
		return out, nil
	}
	body, err := rewrite(top)
	if err != nil {
		return nil, nil, err
	}
	sort.Strings(changed)
	return Make("ucfb", body), changed, nil
}
