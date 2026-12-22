// bf2 is the developer's program: it does the Battlefront II work that the Taskfile's steps ask for.
package main

import (
	"errors"
	"fmt"
	"os"

	"bf2/internal/build"
	"bf2/internal/installcmd"
	"bf2/internal/lab"
	"bf2/internal/lift"
	"bf2/internal/modtools"
	"bf2/internal/names"
	"bf2/internal/release"
	"bf2/internal/repo"
	"bf2/internal/show"
)

const usage = `bf2 <command>    (the Taskfile calls it: "task" lists what there is)

A <mod> is its short name (cisplus) or its folder (bf2_haxe/examples/weapon).

  build <mod>...              Haxe and C to the game's files, tried out in a simulated game first
  check <mod>...              only compile and try out
  install <mod>... | all      put built mods into the game (SWBF2_GAMEDATA in build.local)
  uninstall <mod>... | all    and take them out
  release stage               gather the built mods into modpack/build/pack
  release main                the main release: modpack/dist/..._Setup.exe
  release patch [--from v]    the patch: what changed since the first main release, or since v
  release zip <mod>           one mod by itself: <mod>/dist/<Title>_v<version>.zip
  release source              the source of Vanilla Plus Menus: vanilla_plus_menus/dist/
  release versions [v]        raise the pack's version (to v) and that of every mod that changed
  release all [--patch]       all of it into modpack/dist, and try the installers; --patch: without the big Setup
  release try                 only that: the installers of this version, on made-up game folders
`

const packUsage = `
  pack <command>              the install rules, on a game folder:
`

func usageText() string {
	return usage + show.Usage + names.Usage + lift.Usage + lab.Usage + packUsage + installcmd.Usage
}

func buildMods(names []string, check bool) error {
	r, err := repo.Here()
	if err != nil {
		return err
	}
	b, err := build.New(r, os.Stdout)
	if err != nil {
		return err
	}
	var errs []error
	for _, n := range names {
		m, err := r.Find(n)
		if err == nil {
			err = b.Build(m, check)
		}
		errs = append(errs, err)
	}
	return errors.Join(errs...)
}

// look does the commands that read the game's files, to show something or to write sources from them.
func look(command string, args []string) error {
	r, err := repo.Here()
	if err != nil {
		return err
	}
	switch command {
	case "show":
		return show.Run(args, r.ModTools(), os.Stdout)
	case "lab":
		folder := os.Getenv("BF2_LAB") // (another copy, to play in two or more at the same time)
		if folder == "" {
			folder = r.Path("build", "lab")
		}
		return lab.Lab{Folder: folder, Game: r.Setting("SWBF2_GAMEDATA"), Tools: modtools.Tools{Folder: r.ModTools(), Log: os.Stdout}, Out: os.Stdout}.Run(args)
	case "lift":
		return lift.Run(args, r.ModTools(), r.Setting("SWBF2_GAMEDATA"), os.Stdout)
	}
	return names.Run(args, r.Path("bf2_haxe", "lib"), r.Setting("SWBF2_GAMEDATA"), os.Stdout)
}

func main() {
	if len(os.Args) < 3 {
		fmt.Fprint(os.Stderr, usageText())
		os.Exit(2)
	}
	command, args := os.Args[1], os.Args[2:]
	var err error
	switch command {
	case "build", "check":
		err = buildMods(args, command == "check")
	case "install", "uninstall":
		err = release.Local(command, args)
	case "release":
		err = release.Run(args)
	case "show", "names", "lift", "lab":
		err = look(command, args)
	case "pack":
		os.Exit(installcmd.Run(args, os.Stdout, os.Stderr))
	default:
		err = fmt.Errorf("unknown command %q; run bf2 to see them", command)
	}
	if err != nil {
		fmt.Fprintln(os.Stderr, "!!", err)
		os.Exit(1)
	}
}
