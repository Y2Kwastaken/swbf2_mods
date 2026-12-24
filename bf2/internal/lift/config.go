package lift

import (
	"fmt"
	"io/fs"
	"math"
	"os"
	"path/filepath"
	"strconv"
	"strings"

	"bf2/internal/lvl"
)

// Effects (`fx__`), from the compiled form back to the text of a .fx. ConfigMunge makes them like the combos (combo.go): commands with
// arguments, and { } blocks.

// effectWords are the names of an effect's commands by their number, from the effects in the Mod Tools.
func effectWords(modtools string) map[uint32]string {
	out := map[uint32]string{}
	for _, w := range []string{"TotalFrames", "FrameSize", "TimePerFrame", "Looping"} { // (for a picture with several frames; only ParticleEditor.exe says them)
		out[lvl.FNV(w)] = w
	}
	filepath.WalkDir(filepath.Join(modtools, "assets"), func(p string, d fs.DirEntry, err error) error {
		if err == nil && !d.IsDir() && strings.EqualFold(filepath.Ext(p), ".fx") {
			b, _ := os.ReadFile(p)
			for _, w := range comboWord.FindAll(b, -1) {
				out[lvl.FNV(string(w))] = string(w)
			}
		}
		return nil
	})
	return out
}

func effectText(body []byte, known map[uint32]string) (string, error) {
	var b strings.Builder
	var block func(body []byte, pad string) error
	block = func(body []byte, pad string) error {
		open := false // a command that still needs its ;
		for _, c := range lvl.Whole(body) {
			switch c.Tag {
			case "DATA":
				if open {
					b.WriteString(";\n")
				}
				name := known[lvl.U32(c.Body, 0)]
				if name == "" {
					return fmt.Errorf("no name is known for command %08x", lvl.U32(c.Body, 0))
				}
				fmt.Fprintf(&b, "%s%s(%s)", pad, name, strings.Join(effectArguments(c.Body), ", "))
				open = true
			case "SCOP":
				b.WriteString("\n" + pad + "{\n")
				if err := block(c.Body, pad+"\t"); err != nil {
					return err
				}
				b.WriteString(pad + "}\n")
				open = false
			}
		}
		if open {
			b.WriteString(";\n")
		}
		return nil
	}
	err := block(body, "")
	return b.String(), err
}

func effectArguments(b []byte) (out []string) {
	n := int(b[4])
	texts := b[9+4*n:]
	for i := 0; i < n; i++ {
		v := lvl.U32(b, 5+4*i)
		if at := int(v) - 4*n; at >= 0 && at < len(texts) {
			out = append(out, `"`+lvl.Text(texts[at:])+`"`)
		} else {
			out = append(out, strconv.FormatFloat(float64(math.Float32frombits(v)), 'f', -1, 32))
		}
	}
	return out
}
