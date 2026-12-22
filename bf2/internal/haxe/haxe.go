// Package haxe compiles a Haxe project (a folder with a build.hxml) to one Lua 5.0 script that the game can run, and runs scripts in a
// simulated game.
package haxe

import (
	"bytes"
	_ "embed"
	"errors"
	"fmt"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
)

//go:embed shim.lua
var shim string

//go:embed sim.lua
var sim []byte

//go:embed sim_match.lua
var simMatch []byte

const biggestInt = 1 << 24 // the game rounds whole numbers above this

// Compile gives the script. The compiler's own output goes to dir/haxe.lua, what it says to log.
func Compile(project, dir string, log io.Writer) (string, error) {
	out, err := filepath.Abs(filepath.Join(dir, "haxe.lua"))
	if err != nil {
		return "", err
	}
	args, err := options(filepath.Join(project, "build.hxml"), out)
	if err != nil {
		return "", err
	}
	if err := os.MkdirAll(dir, 0o755); err != nil {
		return "", err
	}
	cmd := exec.Command("haxe", args...)
	cmd.Dir, cmd.Stdout, cmd.Stderr = project, log, log
	if err := cmd.Run(); err != nil {
		return "", fmt.Errorf("haxe could not compile %s: %w", project, err)
	}
	b, err := os.ReadFile(out)
	if err != nil {
		return "", err
	}
	code, err := Convert(string(b))
	if err != nil {
		return "", fmt.Errorf("%s %w", out, err)
	}
	for _, n := range rounded(code) {
		fmt.Fprintf(log, "== note: %s is too big for the game's numbers, it will be rounded\n", n)
	}
	return shim + code, nil
}

// options are those of a build.hxml, with another place for the output: two builds can then compile one project at the same time.
func options(hxml, out string) (args []string, err error) {
	b, err := os.ReadFile(hxml)
	if err != nil {
		return nil, err
	}
	for _, l := range strings.Split(string(b), "\n") {
		l = strings.TrimSpace(l)
		if l == "" || l[0] == '#' {
			continue
		}
		option, value, has := strings.Cut(l, " ")
		if option == "--lua" || option == "-lua" {
			value = out
		}
		args = append(args, option)
		if has {
			args = append(args, strings.TrimSpace(value))
		}
	}
	return args, nil
}

var bigNumber = regexp.MustCompile(`\d{8,}`)

// rounded lists the whole numbers in a script that the game cannot hold, but for the ones that Haxe always writes.
func rounded(code string) (out []string) {
	for _, m := range bigNumber.FindAllStringIndex(code, -1) {
		if m[0] > 0 && (isLetter(code[m[0]-1]) || code[m[0]-1] == '.' || code[m[0]-1] == '"') || m[1] < len(code) && (isLetter(code[m[1]]) || code[m[1]] == '.') {
			continue
		}
		n := code[m[0]:m[1]]
		if v, err := strconv.ParseUint(n, 10, 64); (err != nil || v > biggestInt) && n != "2147483648" && n != "2147483647" && n != "2251798999999999" {
			out = append(out, n)
		}
	}
	return out
}

var place = regexp.MustCompile(`^luajit: (\S+:\d+: )*`)

// lua runs one of our Lua programs and gives what it prints.
func lua(program []byte, env []string, args ...string) (string, error) {
	cmd := exec.Command("luajit", append([]string{"-"}, args...)...)
	var out, errs bytes.Buffer
	cmd.Stdin, cmd.Stdout, cmd.Stderr = bytes.NewReader(program), &out, &errs
	cmd.Env = append(os.Environ(), env...)
	if err := cmd.Run(); err != nil {
		if errors.Is(err, exec.ErrNotFound) {
			return "", errors.New("luajit is not installed")
		}
		text, _, _ := strings.Cut(errs.String(), "\nstack traceback")
		return out.String(), errors.New(strings.TrimSpace(place.ReplaceAllString(text, "")))
	}
	return out.String(), nil
}

// Describe asks a compiled project what it is: rows of a kind and its values (see bf2lib's Addon, ScriptMod and MenuMod).
func Describe(scripts, script string) ([][]string, error) {
	out, err := lua(sim, nil, scripts, script, "describe")
	if err != nil {
		return nil, err
	}
	var rows [][]string
	for _, l := range strings.Split(out, "\x1e") {
		if l != "" {
			rows = append(rows, strings.Split(l, "\x1f"))
		}
	}
	return rows, nil
}

// Call is a call that a simulated script made to the game: the function, then its arguments.
type Call []string

func calls(out string) (list []Call) {
	for _, l := range strings.Split(strings.TrimRight(out, "\n"), "\n") {
		list = append(list, strings.Split(l, "\t"))
	}
	return list
}

// RunMission runs one mission's script. The seed picks what is random; cisPlus says whether BFX CIS Plus is installed.
func RunMission(scripts, mission string, seed int, cisPlus bool) ([]Call, error) {
	plus := "0"
	if cisPlus {
		plus = "1"
	}
	out, err := lua(sim, []string{"SIM_CIS_PLUS=" + plus}, scripts, mission, strconv.Itoa(seed))
	return calls(out), err
}

// RunMatches plays a match for each "file|unit" against scripts that are loaded in this order (see sim_match.lua).
func RunMatches(scripts []string, reads []string) ([][]Call, error) {
	out, err := lua(simMatch, nil, append([]string{strings.Join(scripts, "+")}, reads...)...)
	if err != nil {
		return nil, err
	}
	var matches [][]Call
	for _, part := range strings.Split(out, "== ")[1:] {
		matches = append(matches, calls(strings.TrimSpace(part)))
	}
	return matches, nil
}
