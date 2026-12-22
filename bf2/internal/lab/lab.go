//go:build linux

// Package lab plays maps in a throwaway copy of the installed game, off screen, and takes a picture of each. The copy has its own Wine folder,
// settings and saves, no network and no Steam, so nothing of the player's is touched. For Linux, with gamescope and Proton.
//
// All maps of one call are played in one run of the game: some bugs only show in the second match (the black ground of Raxus Prime).
package lab

import (
	"bytes"
	"context"
	_ "embed"
	"errors"
	"fmt"
	"io"
	"io/fs"
	"os"
	"os/exec"
	"os/signal"
	"path/filepath"
	"strings"
	"syscall"
	"time"

	"bf2/internal/lvl"
	"bf2/internal/modtools"
)

// Lab is the copy. Game is the installed GameData.
type Lab struct {
	Folder string
	Game   string
	Tools  modtools.Tools
	Out    io.Writer

	sockets string // a folder with a short path, for gamescope
}

//go:embed menu.lua
var menuScript string

//go:embed match.lua
var matchScript string

//go:embed run.sh
var runScript string

func (l Lab) data(parts ...string) string {
	return filepath.Join(append([]string{l.Folder, "GameData"}, parts...)...)
}

func (l Lab) Run(args []string) error {
	switch {
	case len(args) == 1 && args[0] == "setup":
		return l.setup()
	case len(args) > 1 && args[0] == "play":
		return l.play(args[1:])
	}
	return errors.New("lab setup, or lab play <mission>...")
}

func (l Lab) setup() error {
	library := filepath.Dir(filepath.Dir(filepath.Dir(filepath.Dir(l.Game)))) // .../steamapps/common/<game>/GameData
	prefix := filepath.Join(library, "steamapps", "compatdata", "6060")
	if _, err := os.Stat(filepath.Join(prefix, "pfx")); err != nil {
		return fmt.Errorf("start the game once with Proton first: %w", err)
	}
	if err := os.RemoveAll(l.Folder); err != nil {
		return err
	}
	if err := os.MkdirAll(l.Folder, 0o755); err != nil {
		return err
	}
	if out, err := exec.Command("cp", "-a", "--reflink=auto", prefix, filepath.Join(l.Folder, "wine")).CombinedOutput(); err != nil {
		return fmt.Errorf("%w: %s", err, out)
	}
	return filepath.WalkDir(l.Game, func(path string, d fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		rel, _ := filepath.Rel(l.Game, path)
		top, _, below := strings.Cut(filepath.ToSlash(rel), "/")
		if d.IsDir() {
			if strings.HasPrefix(top, "_") {
				return fs.SkipDir
			}
			return os.MkdirAll(l.data(rel), 0o755)
		}
		// the game writes only outside these two folders: everything else is a real copy
		if (top == "addon" || top == "data") && below && os.Link(path, l.data(rel)) == nil {
			return nil
		}
		b, err := os.ReadFile(path)
		if err != nil {
			return err
		}
		return os.WriteFile(l.data(rel), b, 0o755)
	})
}

// slot is the file name for a script: the game reads custom_gc_10, 11, 12... until a number is missing, and user_script_N the same way.
func (l Lab) slot(kind string) string {
	for n := 10; ; n++ {
		name := fmt.Sprintf("%s_%d", kind, n)
		b, err := os.ReadFile(l.data("data", "_lvl_pc", name+".lvl"))
		if err != nil || bytes.Contains(b, []byte("LAB: ")) {
			return name
		}
	}
}

// compile makes the .lvl of a script. It takes seconds, too long for the time between two maps.
func (l Lab) compile(name, text string) ([]byte, error) {
	dir := filepath.Join(l.Folder, "scripts")
	if err := os.MkdirAll(dir, 0o755); err != nil {
		return nil, err
	}
	if err := os.WriteFile(filepath.Join(dir, name+".lua"), []byte(text), 0o644); err != nil {
		return nil, err
	}
	os.Remove(filepath.Join(dir, name+".luac"))
	if err := l.Tools.Run(dir, "luac.exe", "-s", "-o", name+".luac", name+".lua"); err != nil {
		return nil, err
	}
	body, err := os.ReadFile(filepath.Join(dir, name+".luac"))
	if err != nil {
		return nil, err
	}
	return lvl.Make("ucfb", lvl.Make("scr_", lvl.Make("NAME", lvl.Z(name)), lvl.Make("INFO", []byte{1}), lvl.Make("BODY", body))), nil
}

// put places a script in the copy. (The game may be reading the old one.)
func (l Lab) put(name string, file []byte) error {
	to := l.data("data", "_lvl_pc", name+".lvl")
	if err := os.WriteFile(to+".new", file, 0o644); err != nil {
		return err
	}
	return os.Rename(to+".new", to)
}

func (l Lab) proton() (string, error) {
	for _, p := range []string{"Proton - Experimental", "Proton 10.0", "Proton 9.0 (Beta)"} {
		dir := filepath.Join(filepath.Dir(filepath.Dir(l.Game)), p)
		if _, err := os.Stat(filepath.Join(dir, "files", "bin", "wine")); err == nil {
			return dir, nil
		}
	}
	return "", errors.New("no Proton next to the game")
}

// limit is how long a map may take, with the end of the one before it.
const limit = 75 * time.Second

func (l Lab) play(missions []string) error {
	if _, err := os.Stat(l.data("BattlefrontII.exe")); err != nil {
		return errors.New("there is no copy of the game yet: lab setup")
	}
	proton, err := l.proton()
	if err != nil {
		return err
	}
	inMatch, inMenus := l.slot("user_script"), l.slot("custom_gc")
	match, err := l.compile(inMatch, matchScript)
	if err != nil {
		return err
	}
	// one script with a place for the mission's name: the same bytes for all but the name
	const place = "MISSION_________"
	menu, err := l.compile(inMenus, strings.ReplaceAll(menuScript, "MISSION", place))
	if err != nil {
		return err
	}
	starts := func(mission string) error {
		if len(mission) > len(place) {
			return fmt.Errorf("%s is too long for the name of a mission", mission)
		}
		padded := append([]byte(mission), make([]byte, len(place)-len(mission))...)
		return l.put(inMenus, bytes.ReplaceAll(menu, []byte(place), padded))
	}
	if err := errors.Join(l.put(inMatch, match), starts(missions[0])); err != nil {
		return err
	}
	log := l.data("Vanilla_Plus_Menus_lua.log") // (dinput8.dll of Vanilla Plus Menus writes what scripts print, when the file is there)
	if err := os.WriteFile(log, nil, 0o644); err != nil {
		return err
	}
	out, err := os.Create(filepath.Join(l.Folder, "run.log"))
	if err != nil {
		return err
	}
	defer out.Close()
	if l.sockets, err = os.MkdirTemp("", "lab"); err != nil {
		return err
	}
	defer os.RemoveAll(l.sockets)
	game := exec.Command("bash", "-c", runScript, "lab", l.Folder, proton, l.sockets)
	game.Stdout, game.Stderr, game.SysProcAttr = out, out, &syscall.SysProcAttr{Setpgid: true}
	stop, done := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM) // (it is off screen: nobody could close it)
	defer done()
	if err := game.Start(); err != nil {
		return err
	}
	ended := make(chan struct{})
	go func() { game.Wait(); close(ended) }()
	defer func() { syscall.Kill(-game.Process.Pid, syscall.SIGKILL); <-ended }()

	for i, m := range missions {
		for start := time.Now(); ; time.Sleep(200 * time.Millisecond) {
			text, _ := os.ReadFile(log)
			if strings.Count(string(text), "LAB: shown") > i {
				break
			}
			select {
			case <-stop.Done():
				return errors.New("stopped")
			case <-ended:
				return fmt.Errorf("the game closed while it loaded %s: %s", m, out.Name())
			default:
			}
			if time.Since(start) > limit {
				return fmt.Errorf("%s did not load in %.0f seconds: %s and %s", m, limit.Seconds(), out.Name(), log)
			}
		}
		shown := time.Now()
		if i+1 < len(missions) { // (first of all: the match ends by itself, and the menus read this then)
			if err := starts(missions[i+1]); err != nil {
				return err
			}
		}
		text, _ := os.ReadFile(log)
		if started := strings.Split(string(text), "LAB: starting "); !strings.HasPrefix(started[len(started)-1], m) {
			return fmt.Errorf("the game did not start %s", m)
		}
		time.Sleep(time.Until(shown.Add(2 * time.Second)))
		picture := filepath.Join(l.Folder, fmt.Sprintf("%02d_%s.png", i+1, m))
		if err := l.shoot(picture); err != nil {
			return err
		}
		fmt.Fprintln(l.Out, picture)
	}
	// (the others are done when the next one starts)
	for start := time.Now(); time.Since(start) < limit; time.Sleep(200 * time.Millisecond) {
		text, _ := os.ReadFile(log)
		if strings.Count(string(text), "LAB: done") >= len(missions) {
			return nil
		}
		select {
		case <-stop.Done():
			return errors.New("stopped")
		case <-ended:
			return fmt.Errorf("the game closed in %s: %s", missions[len(missions)-1], out.Name())
		default:
		}
	}
	return fmt.Errorf("%s did not play every class in %.0f seconds: %s", missions[len(missions)-1], limit.Seconds(), log)
}

func (l Lab) shoot(picture string) error {
	os.Remove(picture)
	cmd := exec.Command("gamescopectl", "screenshot", picture)
	cmd.Env = append(os.Environ(), "XDG_RUNTIME_DIR="+l.sockets, "GAMESCOPE_WAYLAND_DISPLAY=gamescope-0")
	cmd.Run()
	for i := 0; i < 20; i++ {
		if st, err := os.Stat(picture); err == nil && st.Size() > 0 {
			return nil
		}
		time.Sleep(200 * time.Millisecond)
	}
	return fmt.Errorf("no picture %s", picture)
}
