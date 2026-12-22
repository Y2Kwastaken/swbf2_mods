package lvl

import (
	"encoding/binary"
	"fmt"
	"os"
	"sort"
	"unicode/utf16"
)

// The game's text is in core.lvl: a `Locl` chunk for each language, with an entry for each key (number of the key, size, UTF-16).
// While a map of an addon loads and runs, the game uses the addon's core.lvl INSTEAD of its own, so that one needs all of the game's
// text too (else: [NULL] on the loading screen). The first text for a key wins: text that is read later (ReadDataFile) can add names,
// but not change them.

// Table is the text of one language: entries by the number of their key, in the file's order.
type Table struct {
	Language string
	keys     []uint32
	entries  map[uint32][]byte
}

// NewTable is an empty table.
func NewTable(language string) *Table {
	return &Table{Language: language, entries: map[uint32][]byte{}}
}

// Set puts an entry in; one that was there keeps its place.
func (t *Table) Set(key uint32, entry []byte) {
	if _, ok := t.entries[key]; !ok {
		t.keys = append(t.keys, key)
	}
	t.entries[key] = entry
}

// SetAll puts in every entry of another table.
func (t *Table) SetAll(o *Table) {
	if o != nil {
		for _, k := range o.keys {
			t.Set(k, o.entries[k])
		}
	}
}

// Has says whether there is text for a key.
func (t *Table) Has(key uint32) bool { return t != nil && t.entries[key] != nil }

// Keys are the numbers of the keys, in the file's order.
func (t *Table) Keys() []uint32 { return t.keys }

// Entry is the entry of a key (nil when there is none).
func (t *Table) Entry(key uint32) []byte {
	if t == nil {
		return nil
	}
	return t.entries[key]
}

// Get is the text of a key.
func (t *Table) Get(key uint32) string {
	e := t.Entry(key)
	if e == nil {
		return ""
	}
	var u []uint16
	for i := 6; i+1 < len(e); i += 2 {
		c := binary.LittleEndian.Uint16(e[i:])
		if c == 0 {
			break
		}
		u = append(u, c)
	}
	return string(utf16.Decode(u))
}

// Texts is the text of a core.lvl, a table for each language in the file's order.
type Texts []*Table

// In is the table of a language, or nil.
func (t Texts) In(language string) *Table {
	for _, l := range t {
		if l.Language == language {
			return l
		}
	}
	return nil
}

// ReadTexts reads a complete core.lvl.
func ReadTexts(path string) (Texts, error) {
	b, err := os.ReadFile(path)
	if err != nil {
		return nil, err
	}
	var out Texts
	if len(b) > 8 {
		out = texts(b[8:])
	}
	if en := out.In("english"); en == nil || len(en.keys) < 4000 {
		return nil, fmt.Errorf("could not read the text of %s", path)
	}
	return out, nil
}

func texts(b []byte) (out Texts) {
	for _, c := range Whole(b) {
		if c.Tag != "Locl" {
			continue
		}
		name, body := Text(Get(c.Body, "NAME")), Get(c.Body, "BODY")
		t := out.In(name)
		if t == nil {
			t = NewTable(name)
			out = append(out, t)
		}
		for p := 0; p+6 <= len(body); {
			key, n := U32(body, p), int(binary.LittleEndian.Uint16(body[p+4:]))
			if n == 0 || p+n > len(body) {
				break
			}
			if !t.Has(key) {
				t.Set(key, body[p:p+n])
			}
			p += n
		}
	}
	return out
}

// Entry is a text as a core.lvl keeps it.
func Entry(key, text string) []byte {
	u := append(utf16.Encode([]rune(text)), 0)
	n := 6 + 2*len(u)
	out := binary.LittleEndian.AppendUint32(nil, FNV(key))
	out = binary.LittleEndian.AppendUint16(out, uint16((n+3)&^3))
	for _, c := range u {
		out = binary.LittleEndian.AppendUint16(out, c)
	}
	return append(out, make([]byte, -n&3)...)
}

// Locl is the chunk with a language's text.
func Locl(language string, entries [][]byte) []byte {
	var body []byte
	for _, e := range entries {
		body = append(body, e...)
	}
	return Make("Locl", Make("NAME", Z(language)), Make("BODY", body, make([]byte, 8)))
}

// NamesLvl holds the game's own text for these keys alone, for missions to read.
func NamesLvl(keys []string, game Texts) []byte {
	keys = append([]string(nil), keys...)
	sort.Strings(keys)
	var out []byte
	for _, t := range game {
		var entries [][]byte
		for _, k := range keys {
			if e := t.Entry(FNV(k)); e != nil {
				entries = append(entries, e)
			}
		}
		out = append(out, Locl(t.Language, entries)...)
	}
	return Make("ucfb", out)
}

// Text1 is a text with its key.
type Text1 struct{ Key, Text string }

// Borrowed is a map of another addon whose name and description are taken over.
type Borrowed struct {
	Texts Texts
	Map   string
}

// CoreLvl is an addon's core.lvl: the game's text, with `own` added or in its place, the borrowed map names, and `extra` where the
// game has none (by language; "english" stands in for a language that is missing). The keys in `without` are left out.
func CoreLvl(game Texts, own []Text1, borrowed []Borrowed, extra Texts, without []string) []byte {
	skip := map[uint32]bool{}
	for _, k := range without {
		skip[FNV(k)] = true
	}
	var out []byte
	for _, g := range game {
		all := NewTable(g.Language)
		more := extra.In(g.Language)
		if more == nil {
			more = extra.In("english")
		}
		all.SetAll(more)
		all.SetAll(g)
		for _, t := range own {
			all.Set(FNV(t.Key), Entry(t.Key, t.Text))
		}
		for _, b := range borrowed {
			there := b.Texts.In(g.Language)
			for _, k := range []uint32{FNV("mapname.name." + b.Map), FNV("mapname.description." + b.Map)} {
				if there.Has(k) {
					all.Set(k, there.Entry(k))
				}
			}
		}
		var entries [][]byte
		for _, k := range all.keys {
			if !skip[k] {
				entries = append(entries, all.entries[k])
			}
		}
		out = append(out, Locl(g.Language, entries)...)
	}
	return Make("ucfb", out)
}
