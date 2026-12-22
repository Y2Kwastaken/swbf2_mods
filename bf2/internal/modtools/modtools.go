// Package modtools runs Pandemic's Mod Tools (Windows programs) under Wine.
package modtools

import (
	"errors"
	"fmt"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strings"
	"sync"
)

// Tools is an installation of the Mod Tools.
type Tools struct {
	Folder string    // BF2_ModTools
	Log    io.Writer // what the programs have to say: their errors and warnings
}

// the Wine folder of the Mod Tools: not ~/.wine, they never touch that
func prefix() string { return filepath.Join(os.Getenv("HOME"), ".wine-bf2modtools") }

func env() []string {
	return append(os.Environ(), "WINEPREFIX="+prefix(), "WINEDEBUG=-all",
		// no Mono/Gecko prompts, and no graphics driver: these are console programs
		"WINEDLLOVERRIDES=mscoree,mshtml=;winex11.drv,winewayland.drv=")
}

var once sync.Mutex

// prepare makes the Wine folder on first use. (The tools are 32-bit, so it needs syswow64.)
func (t Tools) prepare() error {
	once.Lock()
	defer once.Unlock()
	kernel := filepath.Join(prefix(), "drive_c", "windows", "syswow64", "kernel32.dll")
	if exists(kernel) {
		return nil
	}
	if exists(prefix()) {
		return fmt.Errorf("%s exists but is incomplete (no 32-bit syswow64). Delete it and run this again", prefix())
	}
	fmt.Fprintf(t.Log, "== creating Wine prefix %s\n   first run only: this can take several minutes of high CPU, let it finish\n", prefix())
	cmd := exec.Command("wine", "wineboot", "--init") // (Fedora has no wineboot command by itself)
	cmd.Env = env()
	out, err := cmd.CombinedOutput()
	wait := exec.Command("wineserver", "-w")
	wait.Env = env()
	wait.Run()
	if err != nil || !exists(kernel) {
		return fmt.Errorf("the Wine prefix could not be made: %v\n%s", err, out)
	}
	return nil
}

var (
	worth = regexp.MustCompile(`(?i)error|warning`)
	noise = regexp.MustCompile(`(?i)\b0 errors|^MESA|egl`)
)

// Run runs a program of the Mod Tools in a folder. The programs return 0 even when they fail: check that the file was made.
func (t Tools) Run(dir, program string, args ...string) error {
	bin := filepath.Join(t.Folder, "ToolsFL", "bin")
	if !exists(bin) {
		return fmt.Errorf("Mod Tools not found at %s (BF2_MODTOOLS in build.local)", t.Folder)
	}
	if err := t.prepare(); err != nil {
		return err
	}
	cmd := exec.Command("wine", append([]string{filepath.Join(bin, program)}, args...)...)
	cmd.Dir, cmd.Env = dir, env()
	out, err := cmd.CombinedOutput()
	if errors.Is(err, exec.ErrNotFound) {
		return errors.New("wine is not installed")
	}
	for _, l := range strings.Split(strings.ReplaceAll(string(out), "\r", ""), "\n") {
		if worth.MatchString(l) && !noise.MatchString(l) {
			fmt.Fprintln(t.Log, l)
		}
	}
	return nil
}

// Munge runs one of the munge programs (ScriptMunge.exe, ConfigMunge.exe...) on files of a folder.
func (t Tools) Munge(dir, program, files, out string, more ...string) error {
	return t.Run(dir, program, append([]string{"-inputfile", files, "-sourcedir", ".", "-outputdir", out, "-platform", "PC"}, more...)...)
}

// Pack runs LevelPack: the .req files in dir, with what is munged, into out (paths as the tool wants them).
func (t Tools) Pack(dir, reqs, munged, out string) error {
	return t.Run(dir, "LevelPack.exe", "-inputfile", reqs, "-sourcedir", ".", "-inputdir", munged, "-outputdir", out, "-platform", "PC")
}

func exists(p string) bool { _, err := os.Stat(p); return err == nil }
