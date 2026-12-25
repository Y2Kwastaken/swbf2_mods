//go:build linux

package main

import (
	"bufio"
	"fmt"
	"os"
	"path/filepath"
	"strings"
)

func main() {
	args := os.Args[1:]
	if len(args) == 0 || args[0] == "help" || args[0] == "-h" || args[0] == "--help" {
		fmt.Print(usage)
		return
	}
	root := repo()
	folder := os.Getenv("BF2_LAB") // (another copy, to play in two or more at the same time)
	if folder == "" {
		folder = filepath.Join(root, "build", "lab")
	}
	folder, _ = filepath.Abs(folder)
	if err := (Lab{Root: root, Folder: folder, Game: setting(root, "SWBF2_GAMEDATA"), Out: os.Stdout}).Run(args); err != nil {
		fmt.Fprintln(os.Stderr, "!!", err)
		os.Exit(1)
	}
}

// repo is the folder above that has a build.local, or else this one.
func repo() string {
	here, _ := os.Getwd()
	for dir := here; ; dir = filepath.Dir(dir) {
		if _, err := os.Stat(filepath.Join(dir, "build.local")); err == nil {
			return dir
		}
		if dir == filepath.Dir(dir) {
			return here
		}
	}
}

// setting is a path from the environment, or from build.local: NAME="$HOME/..."
func setting(root, name string) string {
	if v := os.Getenv(name); v != "" {
		return v
	}
	f, err := os.Open(filepath.Join(root, "build.local"))
	if err != nil {
		return ""
	}
	defer f.Close()
	for lines := bufio.NewScanner(f); lines.Scan(); {
		if k, v, ok := strings.Cut(strings.TrimSpace(lines.Text()), "="); ok && strings.TrimPrefix(k, "export ") == name {
			return os.ExpandEnv(strings.Trim(v, `"'`))
		}
	}
	return ""
}
