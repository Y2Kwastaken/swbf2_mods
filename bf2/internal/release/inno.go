package release

import (
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"io"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strings"
	"sync"

	"bf2/internal/install"
)

// Inno Setup is a Windows program: it runs under Wine, in a Wine folder of its own.
const (
	innoURL = "https://github.com/jrsoftware/issrc/releases/download/is-6_7_4/innosetup-6.7.4.exe"
	innoSha = "a549929319f9120716677c685535ca4671e4b937b5fdc87e2585f32d8eb30e8c"
	innoDir = `C:\InnoSetup`
)

func home(name string) string {
	h, _ := os.UserHomeDir()
	return filepath.Join(h, name)
}

func innoPrefix() string { return home(".wine-bf2inno") }

func inno(program string, args ...string) *exec.Cmd {
	c := exec.Command("wine", append([]string{program}, args...)...)
	c.Env = append(os.Environ(), "WINEPREFIX="+innoPrefix(), "WINEDEBUG=-all", "WINEDLLOVERRIDES=mscoree,mshtml=")
	return c
}

// ensureInno installs Inno Setup the first time it is needed.
func ensureInno() error {
	compiler := filepath.Join(innoPrefix(), "drive_c", "InnoSetup", "ISCC.exe")
	if exists(compiler) {
		return nil
	}
	fmt.Println("== installing Inno Setup in", innoPrefix(), "(once; a new Wine folder can take several minutes)")
	setup := filepath.Join(os.TempDir(), filepath.Base(innoURL))
	if err := download(innoURL, innoSha, setup); err != nil {
		return err
	}
	defer os.Remove(setup)
	if !exists(filepath.Join(innoPrefix(), "system.reg")) {
		if out, err := inno("wineboot", "--init").CombinedOutput(); err != nil {
			return fmt.Errorf("Wine could not make %s: %w\n%s", innoPrefix(), err, out)
		}
	}
	out, err := inno(setup, "/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART", "/NOICONS", "/CURRENTUSER", "/DIR="+innoDir).CombinedOutput()
	if err != nil || !exists(compiler) {
		return fmt.Errorf("Inno Setup did not install: %v\n%s", err, out)
	}
	return nil
}

func download(url, sha, to string) error {
	resp, err := http.Get(url)
	if err != nil {
		return err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return fmt.Errorf("%s: %s", url, resp.Status)
	}
	f, err := os.Create(to)
	if err != nil {
		return err
	}
	h := sha256.New()
	_, err = io.Copy(io.MultiWriter(f, h), resp.Body)
	if cerr := f.Close(); err == nil {
		err = cerr
	}
	if err == nil && hex.EncodeToString(h.Sum(nil)) != sha {
		err = errors.New(url + " is not the file it should be (its hash is another one)")
	}
	return err
}

var (
	building sync.Mutex
	built    = map[string]bool{}
)

// helper builds the program inside the installers.
func (r Repo) helper(goos, goarch, name string) (string, error) {
	building.Lock() // (several installers are made at the same time)
	defer building.Unlock()
	out := r.build(name)
	if built[out] {
		return out, nil
	}
	c := exec.Command("go", "build", "-trimpath", "-ldflags=-s -w", "-o", out, "./cmd/helper")
	c.Dir = r.Path("bf2")
	c.Env = append(os.Environ(), "CGO_ENABLED=0", "GOOS="+goos, "GOARCH="+goarch)
	if msg, err := c.CombinedOutput(); err != nil {
		return "", fmt.Errorf("the helper did not build: %w\n%s", err, msg)
	}
	built[out] = true
	return out, nil
}

// installer is one .exe to make.
type installer struct {
	kind string // main, patch or single
	name string // the file, without .exe
	out  string // the folder it goes into
}

func windowsPath(p string) string { return "Z:" + strings.ReplaceAll(p, "/", `\`) }

func quoted(s string) string { return `"` + strings.ReplaceAll(s, `"`, `""`) + `"` }

func pascal(s string) string { return "'" + strings.ReplaceAll(s, "'", "''") + "'" }

// script is what modpack/installer.iss needs to know, as an Inno Setup script that ends by including it.
func (r Repo) script(p *install.Payload, in installer, helper string) string {
	var b strings.Builder
	define := func(name, value string) { fmt.Fprintf(&b, "#define %s %s\n", name, quoted(value)) }
	fmt.Fprintln(&b, "; Written by `bf2 release`")
	id, own := fileName(p.Name), "modpack"
	if in.kind == "single" {
		id, own = "BattlefrontMod_"+p.Components[0].ID, "modpack_"+p.Components[0].ID
		define("ModId", p.Components[0].ID)
	}
	method := "lzma2/max"
	if os.Getenv("BF2_FAST") != "" { // for trying the installer: big and quick
		method = "zip/1"
	}
	define("Kind", in.kind)
	define("AppId", id)
	define("AppName", p.Name)
	define("AppVersion", p.Version)
	define("OwnFolder", own)
	define("OutDir", windowsPath(in.out))
	define("OutName", in.name)
	define("Helper", windowsPath(helper))
	define("PayloadDir", windowsPath(p.Dir))
	define("Method", method)
	for _, c := range p.Components {
		if c.ID == "vpm" {
			define("HasSettings", "1")
		}
		if (c.ID == "vpm" || c.ID == "netfix") && in.kind != "patch" {
			fmt.Fprintln(&b, "#ifndef LaunchOptions")
			define("LaunchOptions", "1")
			fmt.Fprintln(&b, "#endif")
		}
	}
	switch in.kind {
	case "main":
		fmt.Fprintln(&b, "\n[Types]\nName: \"all\"; Description: \"Everything\"\nName: \"custom\"; Description: \"Only what I tick\"; Flags: iscustom")
		fmt.Fprintln(&b, "\n[Components]")
		for _, c := range p.Components {
			fmt.Fprintf(&b, "Name: %s; Description: %s; Types: all\n", quoted(c.ID), quoted(c.Title+" "+c.Version))
		}
		fmt.Fprintln(&b, "\n[Files]")
		files := `{app}\` + own + `\files`
		fmt.Fprintf(&b, "Source: %s; DestDir: %s; Flags: ignoreversion deleteafterinstall\n", quoted(windowsPath(p.Dir)+`\payload.json`), quoted(files))
		for _, c := range p.Components {
			fmt.Fprintf(&b, "Source: %s; DestDir: %s; Components: %s; Flags: ignoreversion recursesubdirs deleteafterinstall solidbreak\n",
				quoted(windowsPath(p.Dir)+`\`+c.ID+`\*`), quoted(files+`\`+c.ID), c.ID)
		}
		fmt.Fprintf(&b, "\n[Code]\nconst\n  ModCount = %d;\n\nfunction ModName(I: Integer): String;\nbegin\n  case I of\n", len(p.Components))
		for i, c := range p.Components {
			fmt.Fprintf(&b, "    %d: Result := %s;\n", i, pascal(c.ID))
		}
		fmt.Fprint(&b, "  end;\nend;\n\nfunction AboutMod(I: Integer): String;\nbegin\n  case I of\n")
		for i, c := range p.Components {
			fmt.Fprintf(&b, "    %d: Result := %s;\n", i, pascal(c.About))
		}
		fmt.Fprint(&b, "  end;\nend;\n")
	case "patch":
		fmt.Fprintf(&b, "\n[Files]\nSource: %s; DestDir: \"{tmp}\\payload\"; Flags: dontcopy recursesubdirs\n", quoted(windowsPath(p.Dir)+`\*`))
	}
	// ([Setup]: out of [Code], where the comments at the top of installer.iss would be read as Pascal)
	fmt.Fprintf(&b, "\n[Setup]\n#include %s\n", quoted(windowsPath(r.Path("modpack", "installer.iss"))))
	return b.String()
}

var noise = regexp.MustCompile(`(?m)^(MESA|pci id).*\n`)

func (r Repo) compile(p *install.Payload, in installer) error {
	if err := ensureInno(); err != nil {
		return err
	}
	helper, err := r.helper("windows", "386", "helper.exe") // (32-bit: one program for every PC)
	if err != nil {
		return err
	}
	if err := os.MkdirAll(in.out, 0o755); err != nil {
		return err
	}
	script := r.build(in.kind + "_" + fileName(p.Name) + ".iss")
	// (with a byte order mark, so that Inno Setup reads it as UTF-8)
	if err := os.WriteFile(script, []byte("\ufeff"+r.script(p, in, helper)), 0o644); err != nil {
		return err
	}
	fmt.Printf("== compiling %s.exe\n", in.name)
	out, err := inno(innoDir+`\ISCC.exe`, "/Qp", windowsPath(script)).CombinedOutput()
	exe := filepath.Join(in.out, in.name+".exe")
	if err != nil {
		return fmt.Errorf("Inno Setup: %w\n%s", err, noise.ReplaceAllString(string(out), ""))
	}
	info, err := os.Stat(exe)
	if err != nil {
		return err
	}
	fmt.Printf("== made %s (%.1f MB)\n", exe, float64(info.Size())/1e6)
	return nil
}
