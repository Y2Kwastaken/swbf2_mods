// Battlefront Plus Pack installer.
//
//	bfplus                                                        (no arguments) the window
//	bfplus scan      [--game <GameData>]                          what is there, and what is ours
//	bfplus plan      <mode> [--only a,b] [--game ...]             what a run would do (nothing is changed)
//	bfplus install   [--only a,b]                                 the chosen components, over what is there
//	bfplus reset     [--only a,b] [--delete-settings]             everything of ours out, then the chosen ones
//	bfplus repair                                                 what the manifest says is wrong, put right
//	bfplus uninstall [--only a,b] [--delete-settings]             ours out (all of it when --only is left out)
//
// The payload (payload.json and its files) is the folder `modpack_files` beside the program, or --payload.
package main

import (
	"encoding/json"
	"flag"
	"fmt"
	"os"
	"path/filepath"
	"strings"

	"bfplus/engine"
	"bfplus/gui"
)

func main() {
	// no arguments (a double-click): the window
	if len(os.Args) < 2 || os.Args[1] == "--window" || os.Args[1] == "--no-window" {
		exe, _ := os.Executable()
		dir := filepath.Join(filepath.Dir(exe), "modpack_files")
		for i, a := range os.Args {
			if a == "--payload" && i+1 < len(os.Args) {
				dir = os.Args[i+1]
			}
		}
		if err := gui.Run(dir, !(len(os.Args) > 1 && os.Args[1] == "--no-window")); err != nil {
			fmt.Fprintln(os.Stderr, err)
			os.Exit(1)
		}
		os.Exit(0) // (not a return: nothing may keep a Windows program alive, or Wine's server, after the window is done)
	}
	cmd, args := os.Args[1], os.Args[2:]
	if cmd == "plan" && len(args) > 0 && !strings.HasPrefix(args[0], "-") {
		cmd, args = "plan:"+args[0], args[1:]
	}
	fs := flag.NewFlagSet(cmd, flag.ExitOnError)
	game := fs.String("game", "", "the GameData folder (the one with BattlefrontII.exe)")
	payloadDir := fs.String("payload", "", "the folder with payload.json (default: modpack_files beside the program)")
	only := fs.String("only", "", "components, separated by commas")
	dry := fs.Bool("dry-run", false, "say what would be done, do nothing")
	asJSON := fs.Bool("json", false, "machine-readable output")
	delSettings := fs.Bool("delete-settings", false, "also remove the menus' settings file")
	fs.Parse(args)

	exe, _ := os.Executable()
	dir := *payloadDir
	if dir == "" {
		dir = filepath.Join(filepath.Dir(exe), "modpack_files")
	}
	p, err := engine.LoadPayload(dir)
	if err != nil {
		die("cannot read the pack's files (%s): %v", dir, err)
	}
	g := engine.Game{Root: *game}
	if g.Root == "" {
		die("say where the game is: --game \"<folder with BattlefrontII.exe>\"")
	}
	var comps []string
	if *only != "" {
		comps = strings.Split(*only, ",")
	}

	switch {
	case cmd == "scan":
		r, err := engine.Scan(g, p)
		if err != nil {
			die("%v", err)
		}
		if *asJSON {
			out, _ := json.MarshalIndent(r, "", "  ")
			fmt.Println(string(out))
			return
		}
		fmt.Printf("Game: %s\n1.3 patch: %v   BFX 2.2: %s   Dark Times II: %v   game running: %v\n", r.Game, r.Patch13, r.BFX, r.DT2, r.Running)
		for _, c := range p.Components {
			state := "not installed"
			if mc, ok := r.Manifest.ComponentVersion(c.ID); ok {
				state = "installed " + mc
			} else if len(r.Installed[c.ID]) > 0 {
				state = "found (older, no record): " + strings.Join(r.Installed[c.ID], ", ")
			}
			miss := r.Missing(&c, nil, false)
			if len(miss) > 0 {
				state += "   [needs " + strings.Join(miss, ", ") + "]"
			}
			fmt.Printf("  %-8s %-22s %s\n", c.ID, c.Title, state)
		}
		if len(r.Installed["msui"]) > 0 {
			fmt.Printf("  %-8s %-22s %s\n", "msui", "Modern Shell UI (old)", strings.Join(r.Installed["msui"], ", "))
		}
		for _, w := range r.Warnings {
			fmt.Println("  !!", w)
		}
	case strings.HasPrefix(cmd, "plan:") || cmd == "install" || cmd == "reset" || cmd == "repair" || cmd == "uninstall":
		mode := engine.Mode(strings.TrimPrefix(cmd, "plan:"))
		o := engine.Options{Mode: mode, Components: comps, DeleteSettings: *delSettings, DryRun: *dry || strings.HasPrefix(cmd, "plan:"),
			Log: func(s string) {
				if !*asJSON {
					fmt.Println(" ", s)
				}
			}}
		plan, err := engine.Apply(g, p, o)
		if plan != nil {
			if *asJSON {
				out, _ := json.MarshalIndent(plan, "", "  ")
				fmt.Println(string(out))
			} else if o.DryRun {
				for i, s := range plan.Steps {
					fmt.Printf("%2d. %s\n", i+1, s)
				}
			}
			if !*asJSON {
				for _, w := range plan.Warnings {
					fmt.Println("  !!", w)
				}
			}
		}
		if err != nil {
			die("%v", err)
		}
	default:
		die("unknown command %q", cmd)
	}
}

func die(f string, a ...any) {
	fmt.Fprintf(os.Stderr, "!! "+f+"\n", a...)
	os.Exit(1)
}
