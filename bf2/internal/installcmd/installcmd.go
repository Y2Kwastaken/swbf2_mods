// Package installcmd is the command line of the install rules. The Inno Setup installer calls it (cmd/helper), and so does the
// developer's program (`bf2 pack ...`).
package installcmd

import (
	"bufio"
	"encoding/json"
	"flag"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"sort"
	"strings"

	"bf2/internal/install"
)

const Usage = `  find                          the game folders on this PC
  check     --game <folder>     is this the game's folder (GameData), and is the game closed
  scan      --game <folder>     what is installed (describe: the same, in a sentence)
  plan      <mode> [options]    what a run would do; nothing is changed
  install   [options]           the chosen mods, over what is there
  reset     [options]           everything of ours out, then the chosen mods
  repair    [options]           what the record says is wrong, put right
  patch     [options]           what is installed, brought to this version
  uninstall [options]           the chosen mods out (all of ours when none is chosen)
Options:
  --game <folder>     the GameData folder, the one with BattlefrontII.exe
  --payload <folder>  the folder with payload.json
  --only a,b          mods, by their short names
  --delete-settings   also remove the menus' settings
  --move              move the payload's files instead of copying them (they are a temporary copy)
  --out <file>        write the answer to a file, for the installer
`

// answer is what a command says. The installer reads it from a file: the first line is the status, the rest is text for the player.
type answer struct {
	status string // ok, error, or main: a patch that cannot be used, get the main release
	lines  []string
}

func failed(err error) answer {
	if install.IsNeedMain(err) {
		return answer{"main", []string{err.Error()}}
	}
	return answer{"error", []string{sentence(err.Error())}}
}

func sentence(s string) string {
	if s == "" {
		return s
	}
	return strings.ToUpper(s[:1]) + s[1:]
}

type options struct {
	game, payload, only, out     string
	deleteSettings, move, asJSON bool
}

// Run does one command and gives back the program's exit code.
func Run(args []string, stdout, stderr io.Writer) int {
	if len(args) == 0 {
		fmt.Fprint(stderr, Usage)
		return 2
	}
	cmd, args := args[0], args[1:]
	mode := install.Mode(cmd)
	if cmd == "plan" {
		if len(args) == 0 {
			fmt.Fprint(stderr, Usage)
			return 2
		}
		mode, args = install.Mode(args[0]), args[1:]
	}
	exe, _ := os.Executable()
	var o options
	fs := flag.NewFlagSet(cmd, flag.ContinueOnError)
	fs.SetOutput(stderr)
	fs.Usage = func() { fmt.Fprint(stderr, Usage) }
	fs.StringVar(&o.game, "game", "", "")
	fs.StringVar(&o.payload, "payload", filepath.Dir(exe), "")
	fs.StringVar(&o.only, "only", "", "")
	fs.StringVar(&o.out, "out", "", "")
	fs.BoolVar(&o.deleteSettings, "delete-settings", false, "")
	fs.BoolVar(&o.move, "move", false, "")
	fs.BoolVar(&o.asJSON, "json", false, "")
	if fs.Parse(args) != nil {
		return 2
	}
	a := do(cmd, mode, o, stdout)
	if o.out != "" {
		// (with a byte order mark: Inno Setup then reads it as UTF-8)
		if err := os.WriteFile(o.out, []byte("\ufeff"+a.status+"\r\n"+strings.Join(a.lines, "\r\n")+"\r\n"), 0o644); err != nil {
			fmt.Fprintln(stderr, "!!", err)
			return 1
		}
	} else if a.status == "ok" {
		for _, l := range a.lines {
			fmt.Fprintln(stdout, l)
		}
	} else {
		fmt.Fprintln(stderr, "!!", strings.Join(a.lines, "\n"))
	}
	if a.status != "ok" {
		return 1
	}
	return 0
}

func do(cmd string, mode install.Mode, o options, stdout io.Writer) answer {
	if cmd == "find" {
		return answer{"ok", install.FindGames()}
	}
	if o.game == "" {
		return failed(fmt.Errorf("say where the game is: --game <the folder with BattlefrontII.exe>"))
	}
	root, ok := install.CheckFolder(o.game)
	if !ok {
		return answer{"error", []string{"This is not the game's folder: " + root, "Choose the folder named GameData, the one with BattlefrontII.exe in it."}}
	}
	g := install.Game{Root: root}
	if cmd == "check" {
		if install.GameRunning() {
			return failed(fmt.Errorf("the game is running: close it first"))
		}
		return answer{"ok", []string{root, install.System()}}
	}
	p, err := install.LoadPayload(o.payload)
	if err != nil {
		return failed(fmt.Errorf("the pack's files cannot be read: %w", err))
	}
	switch cmd {
	case "scan":
		return scan(g, p, o)
	case "describe":
		return describe(g, p)
	}
	var only []string
	if o.only != "" {
		only = strings.Split(o.only, ",")
	}
	opts := install.Options{Mode: mode, Components: only, DeleteSettings: o.deleteSettings, Move: o.move, DryRun: cmd == "plan"}
	if o.out == "" && cmd != "plan" {
		opts.Log = func(s string) { fmt.Fprintln(stdout, " ", s) }
	}
	plan, err := install.Apply(g, p, opts)
	if err != nil {
		return failed(err)
	}
	a := answer{status: "ok"}
	if o.out != "" || cmd == "plan" {
		a.lines = append(a.lines, plan.Summary...)
	}
	if cmd == "plan" && o.out == "" {
		a.lines = append(append(a.lines, "Steps:"), plan.Steps...)
		a.lines = append(a.lines, plan.Details...)
	}
	for _, w := range plan.Warnings {
		a.lines = append(a.lines, "Note: "+w)
	}
	return a
}

// describe is the scan for the installer: the short names of the mods that are in the game, then a sentence or two.
func describe(g install.Game, p *install.Payload) answer {
	r, err := install.Scan(g, p)
	if err != nil {
		return failed(err)
	}
	var ids, titles []string
	for _, c := range p.Components {
		if len(r.Installed[c.ID]) > 0 {
			ids, titles = append(ids, c.ID), append(titles, c.Title)
		}
	}
	text := "In the game now: " + strings.Join(titles, ", ") + "."
	if r.InstalledVersion != "" {
		text += " Version " + r.InstalledVersion + " of the pack was installed last."
	}
	return answer{"ok", []string{strings.Join(ids, ","), text}}
}

func scan(g install.Game, p *install.Payload, o options) answer {
	r, err := install.Scan(g, p)
	if err != nil {
		return failed(err)
	}
	if o.asJSON {
		b, _ := json.MarshalIndent(r, "", "  ")
		return answer{"ok", []string{string(b)}}
	}
	lines := []string{"Game: " + r.Game, "Pack: " + orNone(r.InstalledVersion),
		fmt.Sprintf("1.3 patch: %v   BFX 2.2: %s   Dark Times II: %v   game running: %v", r.Patch13, r.BFX, r.DT2, r.Running)}
	for _, c := range p.Components {
		state := "not installed"
		if v, ok := r.Manifest.ComponentVersion(c.ID); ok {
			state = "installed " + v
		} else if len(r.Installed[c.ID]) > 0 {
			state = "found, with no record: " + strings.Join(r.Installed[c.ID], ", ")
		}
		if miss := r.Missing(&c, nil, false); len(miss) > 0 {
			state += "   (needs " + strings.Join(miss, ", ") + ")"
		}
		lines = append(lines, fmt.Sprintf("  %-10s %-26s %s", c.ID, c.Title, state))
	}
	for _, w := range r.Warnings {
		lines = append(lines, "Note: "+w)
	}
	return answer{"ok", lines}
}

func orNone(s string) string {
	if s == "" {
		return "none"
	}
	return s
}

// Friendly is the program in a mod's zip on Linux: no commands to learn, only the game's folder, and that is found when it can be.
func Friendly(payload string, args []string, in io.Reader, stdout, stderr io.Writer) int {
	mode, verb := install.ModeInstall, "Install"
	if len(args) > 0 && args[0] == "--uninstall" {
		mode, verb, args = install.ModeUninstall, "Uninstall", args[1:]
	}
	p, err := install.LoadPayload(payload)
	if err != nil {
		fmt.Fprintln(stderr, "!! The mod's files are missing: unzip the whole folder first.", err)
		return 1
	}
	c := p.Components[0]
	var root string
	if len(args) > 0 {
		var ok bool
		if root, ok = install.CheckFolder(args[0]); !ok {
			fmt.Fprintln(stderr, "!! This is not the game's folder:", root, "\n   Give the folder named GameData, the one with BattlefrontII.exe in it.")
			return 1
		}
	} else {
		found := install.FindGames()
		if len(found) != 1 {
			fmt.Fprintf(stderr, "Say where the game is:  ./install-linux.sh \"<game folder>/GameData\"\n%s", strings.Join(found, "\n"))
			fmt.Fprintln(stderr)
			return 1
		}
		root = found[0]
		fmt.Fprintf(stdout, "%s %s %s\nGame: %s\nGo on? [y/N] ", verb, c.Title, c.Version, root)
		line, _ := bufio.NewReader(in).ReadString('\n')
		if l := strings.ToLower(strings.TrimSpace(line)); l != "y" && l != "yes" {
			fmt.Fprintln(stdout, "Nothing was changed.")
			return 0
		}
	}
	plan, err := install.Apply(install.Game{Root: root}, p, install.Options{Mode: mode, Components: []string{c.ID}})
	if err != nil {
		fmt.Fprintln(stderr, "!!", sentence(err.Error()))
		return 1
	}
	sort.Strings(plan.Warnings)
	for _, w := range plan.Warnings {
		fmt.Fprintln(stdout, "Note:", w)
	}
	fmt.Fprintf(stdout, "%sed %s %s.\n", verb, c.Title, c.Version)
	return 0
}
