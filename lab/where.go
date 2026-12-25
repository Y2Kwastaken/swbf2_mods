//go:build linux

package main

import (
	"errors"
	"fmt"
	"io/fs"
	"os"
	"path/filepath"
	"regexp"
	"slices"
	"strconv"
	"strings"
)

// The source of the game that the community wrote from the same program (https://github.com/Gametoast/swbf2decomp), if somebody has
// put it into mods/swbf2decomp. It says of each function where it is in the program: "// FUNCTION: SWBF2 0x00663970".
const decomp = "mods/swbf2decomp"

type function struct {
	at         uint64
	name, file string
}

type functions []function

var (
	marked    = regexp.MustCompile(`^\s*// (?:FUNCTION|STUB|SYNTHETIC|TEMPLATE|LIBRARY): SWBF2 0x([0-9a-fA-F]+)`)
	addresses = regexp.MustCompile(`\b(?:0x)?[0-9a-fA-F]{6,8}\b`)
)

// readFunctions looks through all of the source: a tenth of a second.
func readFunctions(folder string) (functions, error) {
	var all functions
	err := filepath.WalkDir(filepath.Join(folder, "src"), func(path string, d fs.DirEntry, err error) error {
		if err != nil || d.IsDir() || !strings.Contains(".c .cpp .h .hpp .inl ", filepath.Ext(path)+" ") {
			return err
		}
		b, err := os.ReadFile(path)
		if err != nil || !strings.Contains(string(b), ": SWBF2 0x") {
			return err
		}
		lines := strings.Split(string(b), "\n")
		for i, l := range lines {
			m := marked.FindStringSubmatch(l)
			if m == nil {
				continue
			}
			at, _ := strconv.ParseUint(m[1], 16, 32)
			skip := func(l string) bool {
				return strings.HasPrefix(l, "template <") || strings.HasPrefix(strings.TrimSpace(l), "//") && strings.Contains(l, "SWBF2")
			}
			for i++; i < len(lines)-1 && skip(lines[i]); i++ {
			}

			all = append(all, function{at, title(lines[i]), fmt.Sprintf("%s:%d", filepath.Base(path), i+1)})
		}
		return nil
	})
	slices.SortFunc(all, func(a, b function) int { return int(a.at) - int(b.at) })
	return all, err
}

// title leaves "UnitController::UpdateHighLevel" of "void UnitController::UpdateHighLevel(float dt)".
func title(line string) string {
	line = strings.TrimSpace(strings.TrimPrefix(strings.TrimSpace(line), "//"))
	before, _, call := strings.Cut(line, "(")
	depth, from := 0, 0
	for i, c := range before {
		switch c {
		case '<':
			depth++
		case '>':
			depth--
		case ' ':
			if depth == 0 { // (not the one in "Callback<Timer, char>::Trigger")
				from = i + 1
			}
		}
	}
	if call && before[from:] != "" {
		return strings.TrimLeft(before[from:], "*&")
	}
	return line
}

// find is the function that an address is in.
func (all functions) find(at uint64) (function, bool) {
	i, exact := slices.BinarySearchFunc(all, at, func(f function, at uint64) int { return int(f.at) - int(at) })
	if !exact {
		i--
	}
	if i < 0 || at >= 0x76b000 { // (the end of the code)
		return function{}, false
	}
	return all[i], true
}

// explain names the places of the freezes and crashes in a log: that of lab_stopped.txt, or netfix's.
func (all functions) explain(log string) string {
	var out strings.Builder
	last, froze := "", false
	for _, line := range strings.Split(log, "\n") {
		_, stack, isStack := strings.Cut(line, "stack:")
		head := regexp.MustCompile(`(FREEZE: it is|CRASH\?) at (\S+)`).FindStringSubmatch(line)
		switch {
		case head != nil:
			at, _ := strconv.ParseUint(head[2], 16, 32)
			f, ok := all.find(at)
			last = ""
			if !ok {
				fmt.Fprintf(&out, "%s at %s\n", head[1], head[2])
			} else {
				fmt.Fprintf(&out, "%s at %x, %s+%x  (%s)\n", head[1], at, f.name, at-f.at, f.file)
				last = f.name
			}
		case isStack && froze:
			// (a freeze is written several times: where it is each time, but how it got there only once)
		case isStack:
			froze = strings.Contains(out.String(), "FREEZE: it is")
			for _, word := range strings.Fields(stack) {
				at, err := strconv.ParseUint(word, 16, 32)
				f, ok := all.find(at)
				if err != nil || !ok || f.name == last {
					continue // (another file's code, or the same function again)
				}
				if last = f.name; last == "__tmainCRTStartup" {
					break // (the start of the program; what is behind it means nothing)
				}
				fmt.Fprintf(&out, "    from %x %s  (%s)\n", at, f.name, f.file)
			}
		case strings.Contains(line, "FREEZE") || strings.Contains(line, "CRASH?"):
			fmt.Fprintln(&out, strings.TrimSpace(line))
		}
	}
	return out.String()
}

func (l Lab) where(args []string) error {
	if len(args) == 0 {
		return errors.New("lab where <address or log>...: which function of the game that is. A log is swbf2_netfix.log, a friend's too, or lab_stopped.txt")
	}
	all, err := readFunctions(filepath.Join(l.Root, decomp))
	if err != nil {
		return fmt.Errorf("the names are read from the source of https://github.com/Gametoast/swbf2decomp: clone it into %s (%w)", decomp, err)
	}
	for _, a := range args {
		if b, err := os.ReadFile(a); err == nil {
			text := all.explain(string(b))
			if text == "" {
				text = "no freeze and no crash in it\n"
			}
			fmt.Fprintf(l.Out, "%s:\n%s", a, text)
			continue
		}
		at, err := strconv.ParseUint(strings.TrimPrefix(strings.ToLower(a), "0x"), 16, 32)
		if err != nil {
			return fmt.Errorf("%s is no file and no address", a)
		}
		f, ok := all.find(at)
		if !ok {
			return fmt.Errorf("%s is not in the game's code", a)
		}
		fmt.Fprintf(l.Out, "%x  %s+%x  (%s)\n", at, f.name, at-f.at, f.file)
	}
	return nil
}

// stopped tells where the game was when it stopped, for an error's end. Without the source only the addresses.
func (l Lab) stopped() string {
	var log string
	for _, name := range []string{"lab_stopped.txt", "swbf2_netfix.log"} { // (lab play has netfix's)
		b, _ := os.ReadFile(l.data(name))
		log += string(b)
	}
	all, _ := readFunctions(filepath.Join(l.Root, decomp))
	if text := all.explain(log); text != "" {
		return "\n" + strings.TrimSpace(text)
	}
	return ""
}
