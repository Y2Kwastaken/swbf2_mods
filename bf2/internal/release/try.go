package release

import (
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"time"

	"bf2/internal/install"
)

// try runs the finished installers on made-up game folders, under Wine: Setup on a game without the pack, Patch on one with the last main
// release (when its Setup is still in dist).
func (r Repo) try(p *install.Payload) error {
	exe := func(version, kind string) string {
		return filepath.Join(r.dist(), fmt.Sprintf("%s_%s_%s.exe", fileName(p.Name), version, kind))
	}
	wait := exec.Command("wineserver", "-w") // (until Inno Setup's Wine has written everything down)
	wait.Env = append(os.Environ(), "WINEPREFIX="+innoPrefix())
	wait.Run()
	jobs := []func() error{func() error { return r.tryOne(p, "setup", exe(p.Version, "Setup")) }}
	past, err := r.past()
	if err != nil {
		return err
	}
	older := ""
	for _, old := range past {
		if old.Kind == install.KindMain && install.CompareVersions(old.Version, p.Version) < 0 && exists(exe(old.Version, "Setup")) {
			older = exe(old.Version, "Setup")
		}
	}
	if older == "" {
		fmt.Println("!! the patch was not tried: there is no older Setup in", r.dist())
	} else {
		jobs = append(jobs, func() error { return r.tryOne(p, "patch", older, exe(p.Version, "Patch")) })
	}
	return together(2, jobs)
}

func (r Repo) tryOne(p *install.Payload, name string, exes ...string) error {
	dir := r.build("try_" + name)
	if err := os.RemoveAll(dir); err != nil {
		return err
	}
	game := filepath.Join(dir, "GameData")
	for _, f := range []string{"BattlefrontII.exe", "data/_lvl_pc/core.lvl", "addon/AAA-v1.3patch/addme.script"} {
		if err := os.MkdirAll(filepath.Dir(filepath.Join(game, f)), 0o755); err != nil {
			return err
		}
		if err := os.WriteFile(filepath.Join(game, f), nil, 0o644); err != nil {
			return err
		}
	}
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
	for _, exe := range exes {
		log := filepath.Join(dir, strings.TrimSuffix(filepath.Base(exe), ".exe")+".log")
		c := exec.Command("wine", exe, "/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART", "/DIR="+windowsPath(game), "/LOG="+windowsPath(log))
		c.Env = env
		tooLong := time.AfterFunc(10*time.Minute, func() {
			fmt.Printf("!! %s took more than 10 minutes: stopped\n", filepath.Base(exe))
			stop()
			c.Process.Kill()
		})
		out, err := c.CombinedOutput()
		tooLong.Stop()
		if err != nil {
			return fmt.Errorf("%s did not install: %w (%s)\n%s", filepath.Base(exe), err, log, noise.ReplaceAllString(string(out), ""))
		}
	}
	n, err := checkInstalled(p, game)
	if err != nil {
		return fmt.Errorf("%s: %w (look in %s)", filepath.Base(exes[len(exes)-1]), err, dir)
	}
	fmt.Printf("== tried %s: %d files, all as they should be\n", filepath.Base(exes[len(exes)-1]), n)
	return os.RemoveAll(dir)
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
