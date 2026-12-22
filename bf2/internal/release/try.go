package release

import (
	"fmt"
	"io/fs"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"time"

	"bf2/internal/install"
)

// try runs the finished installers on made-up game folders, under Wine: Setup on a game without the pack, Patch on one with the last main
// release (when its Setup is still in dist).
func (r Repo) try(p *install.Payload, withSetup bool) error {
	exe := func(version, kind string) string {
		return filepath.Join(r.dist(), fmt.Sprintf("%s_%s_%s.exe", fileName(p.Name), version, kind))
	}
	wait := exec.Command("wineserver", "-w") // (until Inno Setup's Wine has written everything down)
	wait.Env = append(os.Environ(), "WINEPREFIX="+innoPrefix())
	wait.Run()
	var jobs []func() error
	if withSetup {
		jobs = append(jobs, func() error {
			game, err := r.madeUpGame("setup")
			if err != nil {
				return err
			}
			return r.tryOne(p, "setup", game, exe(p.Version, "Setup"))
		})
	}
	past, err := r.past()
	if err != nil {
		return err
	}
	older := ""
	for _, old := range past {
		if old.Kind == install.KindMain && install.CompareVersions(old.Version, p.Version) < 0 && exists(exe(old.Version, "Setup")) {
			older = old.Version
		}
	}
	if older == "" {
		fmt.Println("!! the patch was not tried: there is no older Setup in", r.dist())
	} else {
		jobs = append(jobs, func() error {
			with, err := r.gameWith(older, exe(older, "Setup"))
			if err != nil {
				return err
			}
			game := filepath.Join(r.build("try_patch"), "GameData")
			if err := os.RemoveAll(filepath.Dir(game)); err != nil {
				return err
			}
			if err := copyGame(with, game); err != nil {
				return err
			}
			return r.tryOne(p, "patch", game, exe(p.Version, "Patch"))
		})
	}
	return together(2, jobs)
}

// madeUpGame is a folder that the installers take for the game.
func (r Repo) madeUpGame(name string) (string, error) {
	dir := r.build("try_" + name)
	if err := os.RemoveAll(dir); err != nil {
		return "", err
	}
	game := filepath.Join(dir, "GameData")
	for _, f := range []string{"BattlefrontII.exe", "data/_lvl_pc/core.lvl", "addon/AAA-v1.3patch/addme.script"} {
		if err := os.MkdirAll(filepath.Dir(filepath.Join(game, f)), 0o755); err != nil {
			return "", err
		}
		if err := os.WriteFile(filepath.Join(game, f), nil, 0o644); err != nil {
			return "", err
		}
	}
	return game, nil
}

// gameWith is a made-up game with an older release in it, from its Setup. Unpacking that takes most of a minute, so it is kept for the next
// patch, until there is a newer Setup.
func (r Repo) gameWith(version, setup string) (string, error) {
	kept := r.build("game_with_" + version)
	if exists(kept) {
		return kept, nil
	}
	old, err := filepath.Glob(r.build("game_with_*"))
	if err != nil {
		return "", err
	}
	for _, dir := range old {
		if err := os.RemoveAll(dir); err != nil {
			return "", err
		}
	}
	game, err := r.madeUpGame("older")
	if err != nil {
		return "", err
	}
	if err := r.run("older", game, setup); err != nil {
		return "", err
	}
	if err := os.Rename(game, kept); err != nil {
		return "", err
	}
	return kept, os.RemoveAll(filepath.Dir(game))
}

// copyGame copies a game folder. Big files are links, which cost no time and no disk: the installers put another file in the place of those.
// The small ones are copies, because the log and the like are written to in place.
func copyGame(from, to string) error {
	return filepath.WalkDir(from, func(path string, d fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		rel, _ := filepath.Rel(from, path)
		dest := filepath.Join(to, rel)
		if d.IsDir() {
			return os.MkdirAll(dest, 0o755)
		}
		info, err := d.Info()
		if err != nil {
			return err
		}
		if info.Size() > 1e6 {
			return link(path, dest)
		}
		b, err := os.ReadFile(path)
		if err != nil {
			return err
		}
		return os.WriteFile(dest, b, 0o644)
	})
}

// tryOne runs an installer on a game folder and compares what is in there after it with the pack.
func (r Repo) tryOne(p *install.Payload, name, game, exe string) error {
	if err := r.run(name, game, exe); err != nil {
		return err
	}
	n, err := checkInstalled(p, game)
	if err != nil {
		return fmt.Errorf("%s: %w (look in %s)", filepath.Base(exe), err, filepath.Dir(game))
	}
	fmt.Printf("== tried %s: %d files, all as they should be\n", filepath.Base(exe), n)
	return os.RemoveAll(filepath.Dir(game))
}

// run runs an installer on a game folder, without its window. Its log goes next to the game.
func (r Repo) run(name, game, exe string) error {
	prefix, err := wineFolder(name)
	if err != nil {
		return err
	}
	defer os.RemoveAll(prefix)
	env := append(os.Environ(), "WINEPREFIX="+prefix, "WINEDEBUG=-all", "WINEDLLOVERRIDES=mscoree,mshtml=", "BFPLUS_IGNORE_RUNNING=1")
	stop := func() { // what is still running in there
		c := exec.Command("wineserver", "-k")
		c.Env = env
		c.Run()
	}
	defer stop()
	log := filepath.Join(filepath.Dir(game), strings.TrimSuffix(filepath.Base(exe), ".exe")+".log")
	c := exec.Command("wine", exe, "/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART", "/DIR="+windowsPath(game), "/LOG="+windowsPath(log))
	c.Env = env
	tooLong := time.AfterFunc(10*time.Minute, func() {
		fmt.Printf("!! %s took more than 10 minutes: stopped\n", filepath.Base(exe))
		stop()
		c.Process.Kill()
	})
	defer tooLong.Stop()
	if out, err := c.CombinedOutput(); err != nil {
		return fmt.Errorf("%s did not install: %w (%s)\n%s", filepath.Base(exe), err, log, noise.ReplaceAllString(string(out), ""))
	}
	return nil
}

// wineFolder is a copy of Inno Setup's Wine folder, for one try. Not a new one: Wine (11.23) can loop for half an hour or more making those.
func wineFolder(name string) (string, error) {
	cache, err := os.UserCacheDir() // (next to the original, where a copy may cost no disk)
	if err != nil {
		return "", err
	}
	to := filepath.Join(cache, "bf2_try_"+name)
	if err := os.RemoveAll(to); err != nil {
		return "", err
	}
	if out, err := exec.Command("cp", "-a", "--reflink=auto", innoPrefix(), to).CombinedOutput(); err != nil {
		return "", fmt.Errorf("%w\n%s", err, out)
	}
	return to, nil
}

// checkInstalled says how many files of the payload are in the game, or which one is not as it should be.
func checkInstalled(p *install.Payload, game string) (int, error) {
	m, err := install.ReadManifest(install.Game{Root: game})
	if err != nil {
		return 0, err
	}
	if m.Version != p.Version {
		return 0, fmt.Errorf("the game says it has version %s", m.Version)
	}
	sha := shas(p)
	want := map[string]string{} // in the game -> hash
	for _, c := range p.Components {
		for _, it := range c.Items {
			switch it.Kind {
			case "file":
				want[it.Dest] = sha[it.Src]
			case "tree":
				for path, s := range sha {
					if rest, ok := strings.CutPrefix(path, it.Src+"/"); ok {
						want[it.Dest+"/"+rest] = s
					}
				}
			case "loader":
				if len(m.Components[c.ID].Loaders) == 0 {
					return 0, fmt.Errorf("%s has no loader", c.Title)
				}
			}
		}
	}
	if it := bfxPatch(p); it != nil { // (over BFX's own)
		want["addon/"+it.Addon+"/data/_LVL_PC/mission.lvl"] = it.PatchedSha
	}
	for path, s := range want {
		got, err := install.HashFile(filepath.Join(game, path))
		if err != nil {
			return 0, err
		}
		if got != s {
			return 0, fmt.Errorf("%s is another file", path)
		}
	}
	return len(want), nil
}
