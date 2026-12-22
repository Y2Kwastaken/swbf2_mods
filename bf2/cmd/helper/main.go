// The helper inside the installers: Inno Setup is the window, this is what touches the game. On Linux it is also the installer in
// each mod's zip (called with "friendly").
package main

import (
	"os"
	"path/filepath"

	"bf2/internal/installcmd"
)

func main() {
	args := os.Args[1:]
	if len(args) > 0 && args[0] == "friendly" {
		exe, _ := os.Executable()
		os.Exit(installcmd.Friendly(filepath.Dir(exe), args[1:], os.Stdin, os.Stdout, os.Stderr))
	}
	os.Exit(installcmd.Run(args, os.Stdout, os.Stderr))
}
