package release

import (
	"archive/zip"
	"bf2/internal/repo"
	"fmt"
	"io"
	"io/fs"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"time"

	"bf2/internal/install"
)

const linuxScript = `#!/bin/sh
# Installs the mod on Linux and Steam Deck, without Wine.
#   ./install-linux.sh                                it looks for the game itself
#   ./install-linux.sh "<game folder>/GameData"
#   ./install-linux.sh --uninstall ["<game folder>/GameData"]
exec "$(dirname "$0")/files/helper-linux" friendly "$@"
`

// modZip makes the zip of one mod by itself. The files are in it once: Install.exe and install-linux.sh both read them from files/.
func (r Repo) modZip(name string) error {
	m, err := r.Find(name)
	if err != nil {
		return err
	}
	work := r.build("zip_" + m.ID)
	if err := os.RemoveAll(work); err != nil {
		return err
	}
	files := filepath.Join(work, "files")
	c, err := r.stage(m, files)
	if err != nil {
		return err
	}
	p := &install.Payload{Name: m.Title, Version: m.Version, Kind: install.KindSingle, Components: []install.Component{c}, Dir: files}
	if err := r.knowBFX(p); err != nil {
		return err
	}
	if err := writePayload(p); err != nil {
		return err
	}
	if err := r.compile(p, installer{kind: "single", name: "Install", out: work}); err != nil {
		return err
	}
	linux, err := r.helper("linux", "amd64", "helper-linux")
	if err != nil {
		return err
	}
	if err := link(linux, filepath.Join(files, "helper-linux")); err != nil {
		return err
	}
	if err := os.WriteFile(filepath.Join(work, "install-linux.sh"), []byte(linuxScript), 0o755); err != nil {
		return err
	}
	readme, err := r.readme(m, c)
	if err != nil {
		return err
	}
	if err := os.WriteFile(filepath.Join(work, "README.txt"), []byte(strings.ReplaceAll(readme, "\n", "\r\n")), 0o644); err != nil {
		return err
	}
	out := r.Path(m.Dir, "dist", fmt.Sprintf("%s_v%s.zip", fileName(m.Title), m.Version))
	return zipFolder(work, strings.ReplaceAll(m.Title, ":", ""), out)
}

// bfx: how to know Battlefront Extreme's mission.lvl, for a mod that needs BFX and does not patch it.
func (r Repo) bfx(past []*install.Payload) (*install.Item, error) {
	_, mods, err := r.Pack()
	if err != nil {
		return nil, err
	}
	var it *install.Item
	for _, old := range past { // the newest release that patched it knows the original
		if o := bfxPatch(old); o != nil {
			known := *o
			if it != nil {
				known.PatchedShas = append(append([]string{}, it.PatchedShas...), it.PatchedSha)
			}
			it = &known
		}
	}
	for _, m := range mods { // and what is built now, when it is there
		if m.Kind != "match" {
			continue
		}
		b, err := os.ReadFile(r.Path(m.Dir, m.Output, "patches/BFX/patched.sha256"))
		if err != nil {
			continue
		}
		if sha := strings.TrimSpace(string(b)); it != nil && sha != it.PatchedSha {
			it.PatchedShas = append(it.PatchedShas, sha)
		}
	}
	return it, nil
}

var (
	readmeTitle  = regexp.MustCompile(`\A.*\n=+\n+`)
	development  = regexp.MustCompile(`(?m)^DEVELOPMENT`)
	installLines = regexp.MustCompile(`(?m)^(Install|Uninstall): .*\n(?:[ \t]+\S.*\n|\S.*\n)*`)
)

func (r Repo) readme(m repo.Mod, c install.Component) (string, error) {
	var b strings.Builder
	fmt.Fprintf(&b, "%s %s\n%s\n\n", m.Title, m.Version, strings.Repeat("=", len(m.Title)+1+len(m.Version)))
	fmt.Fprint(&b, `INSTALL (close the game first, and unzip the whole folder)
  Windows:             Install.exe
  Linux, Steam Deck:   ./install-linux.sh    or ./install-linux.sh "<game folder>/GameData"
  To update, install the new version over the old one.

UNINSTALL
  Windows:             in Windows' list of installed programs
  Linux, Steam Deck:   ./install-linux.sh --uninstall

`)
	fmt.Fprint(&b, "BY HAND (GameData is the folder with BattlefrontII.exe)\n")
	for _, it := range c.Items {
		switch it.Kind {
		case "tree":
			fmt.Fprintf(&b, "  Copy the folder files/%s to GameData/%s\n", it.Src, it.Dest)
		case "file":
			fmt.Fprintf(&b, "  Copy files/%s to GameData/%s\n", it.Src, it.Dest)
		case "loader":
			fmt.Fprintf(&b, "  Copy one of files/%s/ to GameData/data/_lvl_pc/: %s_<N>.lvl, where N is the first number\n  from 11 up that the folder does not have yet\n", it.SrcDir, it.LoaderKind)
		case "patch":
			fmt.Fprintf(&b, "  Keep a copy of GameData/addon/%s/data/_LVL_PC/mission.lvl, outside the addon folder, then replace it with files/%s\n", it.Addon, it.Src)
		}
	}
	text, err := os.ReadFile(r.Path(m.Dir, "README.txt"))
	if err != nil {
		return "", err
	}
	about := readmeTitle.ReplaceAllString(string(text), "")
	about = development.Split(about, 2)[0]
	about = installLines.ReplaceAllString(about, "")
	fmt.Fprintf(&b, "\n%s\n", strings.TrimSpace(about))
	return b.String(), nil
}

func zipFolder(folder, top, out string) error {
	if err := os.MkdirAll(filepath.Dir(out), 0o755); err != nil {
		return err
	}
	f, err := os.Create(out)
	if err != nil {
		return err
	}
	z := zip.NewWriter(f)
	err = filepath.WalkDir(folder, func(p string, d fs.DirEntry, err error) error {
		if err != nil || d.IsDir() {
			return err
		}
		rel, _ := filepath.Rel(folder, p)
		h := &zip.FileHeader{Name: top + "/" + filepath.ToSlash(rel), Method: zip.Deflate, Modified: time.Now()}
		h.SetMode(0o644)
		if strings.HasSuffix(p, ".sh") || strings.HasSuffix(p, "-linux") {
			h.SetMode(0o755)
		}
		w, err := z.CreateHeader(h)
		if err != nil {
			return err
		}
		in, err := os.Open(p)
		if err != nil {
			return err
		}
		defer in.Close()
		_, err = io.Copy(w, in)
		return err
	})
	if cerr := z.Close(); err == nil {
		err = cerr
	}
	if cerr := f.Close(); err == nil {
		err = cerr
	}
	if err != nil {
		return err
	}
	info, _ := os.Stat(out)
	fmt.Printf("== made %s (%.1f MB)\n", out, float64(info.Size())/1e6)
	return nil
}
