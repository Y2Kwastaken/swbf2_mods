package install

import (
	"bufio"
	"net/url"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"runtime"
	"sort"
	"strings"
)

var vdfPath = regexp.MustCompile(`"path"\s+"([^"]+)"`)

// steamLibraries: the Steam folders on this PC (where games are installed), from Steam's own list.
func steamLibraries() []string {
	var roots []string
	home, _ := os.UserHomeDir()
	if runtime.GOOS == "windows" {
		for _, key := range []string{`HKLM\SOFTWARE\WOW6432Node\Valve\Steam`, `HKCU\SOFTWARE\Valve\Steam`} {
			if out, err := hidden(exec.Command("reg", "query", key, "/v", "InstallPath")).Output(); err == nil {
				for _, l := range strings.Split(string(out), "\n") {
					if i := strings.Index(l, "REG_SZ"); i >= 0 {
						roots = append(roots, strings.TrimSpace(l[i+6:]))
					}
				}
			}
		}
		roots = append(roots, `C:\Program Files (x86)\Steam`, `C:\Program Files\Steam`)
		for d := 'C'; d <= 'Z'; d++ { // a library on another drive, in the usual places
			roots = append(roots, string(d)+`:\SteamLibrary`, string(d)+`:\Steam`, string(d)+`:\Games\Steam`)
		}
		if underWine() { // Steam is the Linux one
			if h := os.Getenv("WINEHOMEDIR"); h != "" {
				roots = append(roots, linuxSteam(`Z:`+strings.TrimPrefix(filepath.FromSlash(h), `\??\unix`))...)
			}
		}
	} else {
		roots = append(roots, linuxSteam(home)...)
	}
	seen := map[string]bool{}
	var out []string
	var add func(string)
	add = func(r string) {
		if r == "" || seen[strings.ToLower(r)] || !isDir(r) {
			return
		}
		seen[strings.ToLower(r)] = true
		out = append(out, r)
		// Steam lists its other library folders in steamapps/libraryfolders.vdf
		if f, err := os.Open(ci(r, "steamapps", "libraryfolders.vdf")); err == nil {
			defer f.Close()
			sc := bufio.NewScanner(f)
			for sc.Scan() {
				if m := vdfPath.FindStringSubmatch(sc.Text()); m != nil {
					add(NormalizePath(strings.ReplaceAll(m[1], `\\`, `\`), runtime.GOOS))
				}
			}
		}
	}
	for _, r := range roots {
		add(r)
	}
	return out
}

// linuxSteam: where Steam keeps itself in a Linux home folder.
func linuxSteam(home string) []string {
	return []string{filepath.Join(home, ".steam", "steam"), filepath.Join(home, ".local", "share", "Steam"),
		filepath.Join(home, ".var", "app", "com.valvesoftware.Steam", ".local", "share", "Steam")}
}

// FindGames looks for installs of Star Wars Battlefront II (2005) on this PC: the GameData folders with BattlefrontII.exe.
func FindGames() []string {
	var cands []string
	for _, lib := range steamLibraries() {
		common := ci(lib, "steamapps", "common")
		if entries, err := os.ReadDir(common); err == nil {
			for _, e := range entries {
				if n := strings.ToLower(e.Name()); strings.Contains(n, "battlefront ii") {
					cands = append(cands, ci(common, e.Name(), "GameData"))
				}
			}
		}
	}
	if runtime.GOOS == "windows" { // GOG
		for d := 'C'; d <= 'Z'; d++ {
			for _, rel := range []string{`Program Files (x86)\GOG Galaxy\Games`, `GOG Games`, `Program Files\GOG Galaxy\Games`, `GOG Galaxy\Games`} {
				base := string(d) + `:\` + rel
				if entries, err := os.ReadDir(base); err == nil {
					for _, e := range entries {
						if strings.Contains(strings.ToLower(e.Name()), "battlefront ii") {
							cands = append(cands, ci(base, e.Name(), "GameData"))
						}
					}
				}
			}
		}
	}
	out := []string{} // (never nil: it goes to the page as JSON, and null there is not a list)
	seen := map[string]bool{}
	for _, c := range cands {
		if exists(ci(c, "BattlefrontII.exe")) && (Game{Root: c}).Valid() == nil && !seen[strings.ToLower(c)] {
			seen[strings.ToLower(c)] = true
			out = append(out, c)
		}
	}
	sort.Strings(out)
	return out
}

// NormalizePath turns what the player typed or pasted into a path the program can open. Quotes and a file:// address (what a file
// manager copies) are taken off. Under Wine the program is a Windows one and a Linux path such as /home/me/game means nothing to it:
// it is the same place as Z:\home\me\game, so that is what it becomes ("goos" is "windows" for such a program).
func NormalizePath(p, goos string) string {
	p = strings.TrimSpace(strings.Trim(strings.TrimSpace(p), `"'`))
	if strings.HasPrefix(p, "file://") {
		p = strings.TrimPrefix(p, "file://")
		if u, err := url.PathUnescape(p); err == nil {
			p = u
		}
	}
	if goos == "windows" {
		if len(p) >= 3 && p[0] == '/' && p[2] == ':' { // /C:/Games from a file:///C:/Games
			p = p[1:]
		} else if strings.HasPrefix(p, "/") && !strings.HasPrefix(p, "//") {
			p = "Z:" + p
		}
		p = strings.ReplaceAll(p, "/", `\`)
	}
	if len(p) > 1 {
		p = strings.TrimRight(p, `/\`)
	}
	return p
}

// CheckFolder says whether a folder the player picked is the game's: it may be the folder above GameData, which is accepted too.
func CheckFolder(p string) (string, bool) {
	p = NormalizePath(p, runtime.GOOS)
	for _, c := range []string{p, ci(p, "GameData")} {
		if exists(ci(c, "BattlefrontII.exe")) && (Game{Root: c}).Valid() == nil {
			return c, true
		}
	}
	return p, false
}
