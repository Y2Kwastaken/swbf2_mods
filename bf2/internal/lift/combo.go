package lift

import (
	"fmt"
	"io/fs"
	"math"
	"os"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"

	"bf2/internal/lvl"
)

// Melee combos, from the compiled form (a `comb` chunk) back to the text of a .combo, which the Mod Tools' ConfigMunge makes it from. A
// command is a DATA chunk: number of its name, how many arguments, the arguments (a number, or where a text starts), the length of the texts,
// the texts. A SCOP chunk after it is its { } block.

var comboWord = regexp.MustCompile(`[A-Za-z_]\w+`)

// comboWords are the names of commands by their number, from the combos in the Mod Tools.
func comboWords(modtools string) map[uint32]string {
	out := map[uint32]string{}
	filepath.WalkDir(filepath.Join(modtools, "assets"), func(p string, d fs.DirEntry, err error) error {
		if err == nil && !d.IsDir() && filepath.Ext(p) == ".combo" {
			b, _ := os.ReadFile(p)
			for _, w := range comboWord.FindAll(b, -1) {
				if n := lvl.FNV(string(w)); out[n] == "" {
					out[n] = string(w)
				}
			}
		}
		return nil
	})
	return out
}

func comboText(body []byte, known map[uint32]string) (string, error) {
	var lines []string
	var block func(b []byte, pad string) error
	block = func(b []byte, pad string) error {
		for _, c := range lvl.Whole(b) {
			switch c.Tag {
			case "DATA":
				name := known[lvl.U32(c.Body, 0)]
				if name == "" {
					return fmt.Errorf("no name is known for command %08x", lvl.U32(c.Body, 0))
				}
				lines = append(lines, fmt.Sprintf("%s%s(%s);", pad, name, comboArguments(c.Body, known)))
			case "SCOP":
				last := &lines[len(lines)-1]
				*last = strings.TrimSuffix(*last, ";")
				lines = append(lines, pad+"{")
				if err := block(c.Body, pad+"    "); err != nil {
					return err
				}
				lines = append(lines, pad+"}")
			}
		}
		return nil
	}
	err := block(body, "")
	return strings.Join(lines, "\n") + "\n", err
}

func comboArguments(b []byte, known map[uint32]string) string {
	n := int(b[4])
	words, first := 0, n
	var out []string
	texts := b[9+4*n:]
	for i := 0; i < n; i++ {
		v := lvl.U32(b, 5+4*i)
		if x := math.Abs(float64(math.Float32frombits(v))); known[v] != "" || int(v) > 4*n+len(texts) && (x < 1e-6 || x > 1e6) { // (no number that means anything)
			words++
			first = min(first, i)
		}
		if at := int(v) - 4*n; at >= 0 && at < len(texts) {
			out = append(out, `"`+lvl.Text(texts[at:])+`"`)
		} else {
			out = append(out, strconv.FormatFloat(float64(math.Float32frombits(v)), 'g', 6, 64))
		}
	}
	if words > 1 { // (in "AnimatedMove() // Animation controls velocity" without a ; the munger took the words of the comment for arguments)
		out = out[:first]
	}
	return strings.Join(out, ", ")
}
