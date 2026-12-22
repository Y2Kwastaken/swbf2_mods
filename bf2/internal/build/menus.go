package build

import (
	"debug/pe"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strings"

	"bf2/internal/hud"
	"bf2/internal/repo"
)

// hudSizes are the sizes of the in-game HUD that the menu mod has, in percent.
var hudSizes = []int{100, 85, 70}

// menuMod builds Vanilla Plus Menus: the script with its loaders, the smaller HUDs, and dinput8.dll, which lets the settings be saved.
func (j *job) menuMod(m *menuMod, check bool) error {
	if check {
		return nil
	}
	return all(
		func() error { return j.script(m.id, m.title, "custom_gc", m.variable) },
		func() error { return j.huds(m) },
		func() error { return j.dll(j.mod) },
	)
}

// huds makes the HUDs from the 1.3 patch's own one-player HUD (taken from its ingame.lvl).
func (j *job) huds(m *menuMod) error {
	source, err := os.ReadFile(j.Repo.Path(j.mod.Dir, "src/hud/1playerhud_v13.lvl"))
	if err != nil {
		return err
	}
	for _, size := range hudSizes {
		for suffix, panels := range map[string]bool{"": true, "_nobg": false} {
			b, err := hud.Shrink(source, size, panels)
			if err != nil {
				return err
			}
			if err := save(j.path("out", fmt.Sprintf("%s_hud%d%s.lvl", m.id, size, suffix)), b); err != nil {
				return err
			}
		}
	}
	return nil
}

const compiler = "i686-w64-mingw32-gcc"

// a library of the compiler's that players do not have would keep the DLL from loading
var foreign = regexp.MustCompile(`(?i)^lib|pthread`)

// dll compiles a mod's DLL (mod.json: compile).
func (b *Builder) dll(m repo.Mod) error {
	if m.Compile == nil {
		return fmt.Errorf("%s: mod.json does not say what to compile", m.Title)
	}
	if _, err := exec.LookPath(compiler); err != nil {
		return fmt.Errorf("%s is not installed (Fedora: sudo dnf install mingw32-gcc)", compiler)
	}
	out := b.Repo.Path(m.Dir, m.Output, m.DLL)
	if err := os.MkdirAll(filepath.Dir(out), 0o755); err != nil {
		return err
	}
	// (-mincoming-stack-boundary=2: our code is entered from the game's, whose stack is only 4-byte aligned)
	args := []string{fmt.Sprintf(`-DVERSION="%s"`, m.Version), "-O2", "-Wall", "-Wextra", "-mincoming-stack-boundary=2", "-shared", "-static-libgcc", "-Wl,--no-insert-timestamp", "-s"}
	// (relative paths: what the compiler makes depends on them, and it should be the same in every copy of the repository)
	args = append(append(args, m.Compile.Flags...), "-o", filepath.Join(m.Output, m.DLL))
	args = append(args, m.Compile.Sources...)
	cmd := exec.Command(compiler, args...)
	cmd.Dir = b.Repo.Path(m.Dir)
	cmd.Stdout, cmd.Stderr = b.Log, b.Log
	if err := cmd.Run(); err != nil {
		return fmt.Errorf("%s was not compiled: %w", m.DLL, err)
	}
	f, err := pe.Open(out)
	if err != nil {
		return err
	}
	defer f.Close()
	symbols, err := f.ImportedSymbols() // "function:library"
	if err != nil {
		return err
	}
	for _, s := range symbols {
		if _, library, _ := strings.Cut(s, ":"); foreign.MatchString(library) {
			return fmt.Errorf("%s needs %s, a library that players do not have", m.DLL, library)
		}
	}
	fmt.Fprintf(b.Log, "== built %s\n", out)
	return nil
}
