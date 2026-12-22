// Package show looks inside the game's files: `bf2 show`. It never changes the file it reads.
package show

import (
	"errors"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"slices"
	"strings"

	"bf2/internal/classes"
	"bf2/internal/luac"
	"bf2/internal/lvl"
)

// Usage lists the commands.
const Usage = `
  show scripts <file.lvl>...            the scripts in a file (also an addme.script)
  show extract <folder> <file.lvl>...   write each one to <folder>/<name>.luac
  show lua <file> [script]              a script so that it reads almost like Lua. The file is a .luac, or a .lvl and the script's name
  show bytecode <file> [script]         what the game runs exactly, one line for each instruction
  show class <side.lvl> <class>         a unit, gun or shot of a side file, with its parents and their values
  show map <map.lvl> [-a] [type]...     the objects of a map ("vehicle_spawn", "controlzone"); -a: with the properties that have no name here
`

// Run does `bf2 show <args>`. modtools is where the Mod Tools are, for the names of properties.
func Run(args []string, modtools string, out io.Writer) error {
	if len(args) < 2 {
		return errors.New("show what?\n" + Usage)
	}
	what, args := args[0], args[1:]
	switch what {
	case "scripts":
		return scripts(args, "", out)
	case "extract":
		return scripts(args[1:], args[0], out)
	case "lua", "bytecode":
		f, err := script(args)
		if err != nil {
			return err
		}
		text := f.Bytecode()
		if what == "lua" {
			text = f.Readable()
		}
		fmt.Fprint(out, lvl.Text([]byte(text))) // (the texts in scripts are Latin-1)
		return nil
	case "class":
		if len(args) != 2 {
			return errors.New("give a side file and a class")
		}
		side, err := classes.ReadSide(args[0])
		if err != nil {
			return err
		}
		text, err := side.Show(args[1], classes.PropertyNames(modtools))
		fmt.Fprint(out, text)
		return err
	case "map":
		return objects(args, out)
	}
	return fmt.Errorf("show %s: unknown\n%s", what, Usage)
}

// eachScript calls f for every script of a file.
func eachScript(path string, f func(name string, body, info []byte) error) error {
	top, err := lvl.ReadFile(path)
	if err != nil {
		return err
	}
	lvl.Walk(top, func(c lvl.Chunk) {
		if c.Tag == "scr_" && err == nil {
			err = f(lvl.Text(lvl.Get(c.Body, "NAME")), lvl.Get(c.Body, "BODY"), lvl.Get(c.Body, "INFO"))
		}
	})
	return err
}

func scripts(files []string, folder string, out io.Writer) error {
	for _, path := range files {
		st, err := os.Stat(path)
		if err != nil {
			return err
		}
		fmt.Fprintln(out, "==", path, st.Size())
		err = eachScript(path, func(name string, body, info []byte) error {
			fmt.Fprintf(out, "  %-28s %7d  info=%x\n", name, len(body), info)
			if folder == "" {
				return nil
			}
			if err := os.MkdirAll(folder, 0o755); err != nil {
				return err
			}
			return os.WriteFile(filepath.Join(folder, filepath.Base(name)+".luac"), body, 0o644)
		})
		if err != nil {
			return err
		}
	}
	return nil
}

// script reads a .luac, or a script of a .lvl by its name (the only one of the file needs no name).
func script(args []string) (*luac.Function, error) {
	b, err := os.ReadFile(args[0])
	if err != nil {
		return nil, err
	}
	if !strings.HasPrefix(string(b), "ucfb") {
		return luac.Parse(b)
	}
	var names []string
	var found []byte
	err = eachScript(args[0], func(name string, body, _ []byte) error {
		names = append(names, name)
		if found == nil && (len(args) == 1 || strings.EqualFold(name, args[1])) {
			found = body
		}
		return nil
	})
	if err != nil {
		return nil, err
	}
	if found == nil || len(args) == 1 && len(names) > 1 {
		return nil, fmt.Errorf("name one of its scripts: %s", strings.Join(names, ", "))
	}
	return luac.Parse(found)
}

// the properties of a map's objects are kept as numbers: these get their names back
var known = func() map[uint32]string {
	names := []string{"Team", "TeamNumber", "ControlZone", "CaptureRegion", "ControlRegion", "SpawnPath", "Radius", "SpawnTime"}
	for _, side := range []string{"Rep", "CIS", "All", "Imp"} {
		names = append(names, "Class"+side+"ATK", "Class"+side+"DEF")
	}
	out := map[uint32]string{}
	for _, n := range names {
		out[lvl.FNV(n)] = n
	}
	return out
}()

func objects(args []string, out io.Writer) error {
	every := slices.Contains(args, "-a")
	args = slices.DeleteFunc(slices.Clone(args), func(a string) bool { return a == "-a" })
	if len(args) == 0 {
		return errors.New("give a map's .lvl")
	}
	top, err := lvl.ReadFile(args[0])
	if err != nil {
		return err
	}
	lvl.Walk(top, func(c lvl.Chunk) {
		if c.Tag != "wrld" {
			return
		}
		for _, o := range lvl.Whole(c.Body) {
			if o.Tag == "inst" {
				object(o.Body, args[1:], every, out)
			}
		}
	})
	return nil
}

func object(body []byte, types []string, every bool, out io.Writer) {
	info := lvl.Get(body, "INFO")
	name, kind := lvl.Text(lvl.Get(info, "NAME")), lvl.Text(lvl.Get(info, "TYPE"))
	if len(types) > 0 && !slices.ContainsFunc(types, func(t string) bool { return strings.Contains(strings.ToLower(kind), strings.ToLower(t)) }) {
		return
	}
	fmt.Fprintf(out, "%s  %s", name, kind)
	for _, p := range lvl.Whole(body) {
		if p.Tag != "PROP" {
			continue
		}
		key := known[lvl.U32(p.Body, 0)]
		if key == "" {
			if !every {
				continue
			}
			key = fmt.Sprintf("0x%08x", lvl.U32(p.Body, 0))
		}
		fmt.Fprintf(out, "  %s=%s", key, lvl.Text(p.Body[4:]))
	}
	fmt.Fprintln(out)
}
