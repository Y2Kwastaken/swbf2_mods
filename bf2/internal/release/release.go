package release

import (
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"sort"
	"strings"

	"bf2/internal/install"
	"bf2/internal/repo"
)

// Run does `bf2 release <args>`.
func Run(args []string) error {
	r, err := findRepo()
	if err != nil {
		return err
	}
	cmd, args := args[0], args[1:]
	switch {
	case cmd == "stage" && len(args) == 0:
		_, err := r.stagePack()
		return err
	case cmd == "main" && len(args) == 0:
		return r.mainRelease()
	case cmd == "patch" && len(args) == 0:
		return r.patchRelease("")
	case cmd == "patch" && len(args) == 2 && args[0] == "--from":
		return r.patchRelease(args[1])
	case cmd == "zip" && len(args) == 1:
		m, err := r.Find(args[0])
		if err != nil {
			return err
		}
		return r.modZip(m, r.Path(m.Dir, "dist"))
	case cmd == "source" && len(args) == 0:
		return r.sourceZip(r.Path("vanilla_plus_menus", "dist"))
	case cmd == "versions" && len(args) <= 1:
		return r.raiseVersions(strings.Join(args, ""))
	case cmd == "all" && len(args) == 0:
		return r.everything(true)
	case cmd == "all" && len(args) == 1 && args[0] == "--patch":
		return r.everything(false)
	case cmd == "try" && len(args) == 0:
		p, err := r.stagePack()
		if err != nil {
			return err
		}
		return r.try(p, true)
	}
	return errors.New("unknown release command; run bf2 to see them")
}

func (r Repo) build(parts ...string) string {
	return r.Path(append([]string{"modpack", "build"}, parts...)...)
}

func (r Repo) dist() string { return r.mainCheckout().Path("modpack", "dist") }

// stagePack gathers every mod's files into modpack/build/pack, with payload.json.
func (r Repo) stagePack() (*install.Payload, error) {
	pack, mods, err := r.Pack()
	if err != nil {
		return nil, err
	}
	dir := r.build("pack")
	if err := os.RemoveAll(dir); err != nil {
		return nil, err
	}
	p := &install.Payload{Name: pack.Name, Version: pack.Version, Kind: install.KindMain, Dir: dir}
	for _, m := range mods {
		c, err := r.stage(m, dir)
		if err != nil {
			return nil, err
		}
		p.Components = append(p.Components, c)
	}
	if err := checkBFX(p); err != nil {
		return nil, err
	}
	past, err := r.past()
	if err != nil {
		return nil, err
	}
	knowOlderPatches(p, past)
	fmt.Printf("== %s %s:", p.Name, p.Version)
	for _, c := range p.Components {
		fmt.Printf(" %s %s", c.ID, c.Version)
	}
	fmt.Println()
	return p, writePayload(p)
}

func writePayload(p *install.Payload) error {
	b, err := json.MarshalIndent(p, "", " ")
	if err != nil {
		return err
	}
	return os.WriteFile(filepath.Join(p.Dir, "payload.json"), append(b, '\n'), 0o644)
}

func bfxPatch(p *install.Payload) *install.Item {
	for i := range p.Components {
		for j := range p.Components[i].Items {
			if it := &p.Components[i].Items[j]; it.Kind == "patch" {
				return it
			}
		}
	}
	return nil
}

// checkBFX: the BFX in the pack has to be the one that BFX CIS Plus was made for.
func checkBFX(p *install.Payload) error {
	it := bfxPatch(p)
	if it == nil {
		return nil
	}
	for _, c := range p.Components {
		for _, f := range c.Files {
			if f.Path == "bfx/addon/BFX/data/_LVL_PC/mission.lvl" && f.Sha != it.OriginalSha {
				return fmt.Errorf("the mission.lvl of the BFX in the pack is not the one BFX CIS Plus was made for (%s, %s)", f.Sha, it.OriginalSha)
			}
		}
	}
	return nil
}

// --- what was handed out before

// past reads modpack/releases: the list of files of every release, oldest first.
func (r Repo) past() ([]*install.Payload, error) {
	files, err := filepath.Glob(r.Path("modpack", "releases", "*.json"))
	if err != nil {
		return nil, err
	}
	var out []*install.Payload
	for _, f := range files {
		p := new(install.Payload)
		if err := repo.ReadJSON(f, p); err != nil {
			return nil, err
		}
		out = append(out, p)
	}
	sort.Slice(out, func(i, j int) bool { return install.CompareVersions(out[i].Version, out[j].Version) < 0 })
	return out, nil
}

// knowOlderPatches: a BFX that an older release patched is still ours.
func knowOlderPatches(p *install.Payload, past []*install.Payload) {
	it := bfxPatch(p)
	if it == nil {
		return
	}
	seen := map[string]bool{it.PatchedSha: true}
	for _, old := range past {
		if o := bfxPatch(old); o != nil && !seen[o.PatchedSha] {
			seen[o.PatchedSha] = true
			it.PatchedShas = append(it.PatchedShas, o.PatchedSha)
		}
	}
}

// record writes a release's list of files down, for the patches that come after it. A version that was recorded with other files may
// have been handed out: it needs a new number.
func (r Repo) record(p *install.Payload) error {
	path := r.Path("modpack", "releases", p.Version+".json")
	past, err := r.past()
	if err != nil {
		return err
	}
	for _, old := range past {
		if old.Version == p.Version && !sameFiles(old, p) {
			return fmt.Errorf("version %s was made before, with other files. Raise the version in modpack/pack.json, or delete %s if it never left this PC", p.Version, path)
		}
		if old.Version == p.Version && old.Kind == install.KindMain {
			return nil // (a patch to the same version does not make it less of a main release)
		}
	}
	b, err := json.MarshalIndent(p, "", " ")
	if err != nil {
		return err
	}
	if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
		return err
	}
	return os.WriteFile(path, append(b, '\n'), 0o644)
}

func shas(p *install.Payload) map[string]string {
	out := map[string]string{}
	for _, c := range p.Components {
		for _, f := range c.Files {
			out[f.Path] = f.Sha
		}
	}
	return out
}

func sameFiles(a, b *install.Payload) bool {
	x, y := shas(a), shas(b)
	if len(x) != len(y) {
		return false
	}
	for path, sha := range x {
		if y[path] != sha {
			return false
		}
	}
	return true
}

// carried lists what a patch from version `from` has to bring: every file that is not the same in that release and in all releases
// since (a file may have changed in a patch and changed back). Our files outside our own folders, and our addme.script files (what the
// menus know of our maps), are always in it: they are small, and people copy them by hand, delete them, keep old ones, or have another mod
// put its own there. So a patch puts them right.
func carried(p *install.Payload, past []*install.Payload, from string) []string {
	var since []map[string]string
	for _, old := range past {
		if install.CompareVersions(old.Version, from) >= 0 && install.CompareVersions(old.Version, p.Version) < 0 {
			since = append(since, shas(old))
		}
	}
	loose := map[string]bool{}
	for _, c := range p.Components {
		if c.Provides != "" {
			continue // (other people's mods)
		}
		for _, f := range c.Files {
			loose[f.Path] = true
			for _, it := range c.Items {
				if it.Kind == "tree" && strings.HasPrefix(f.Path, it.Src+"/") && !strings.HasSuffix(f.Path, "/addme.script") {
					delete(loose, f.Path)
				}
			}
		}
	}
	var out []string
	for path, sha := range shas(p) {
		if loose[path] {
			out = append(out, path)
			continue
		}
		for _, old := range since {
			if old[path] != sha {
				out = append(out, path)
				break
			}
		}
	}
	sort.Strings(out)
	return out
}

// --- the two kinds of release

func (r Repo) mainRelease() error {
	p, err := r.stagePack()
	if err != nil {
		return err
	}
	if err := r.record(p); err != nil {
		return err
	}
	return r.setup(p)
}

func (r Repo) setup(p *install.Payload) error {
	return r.compile(p, installer{kind: "main", name: fmt.Sprintf("%s_%s_Setup", fileName(p.Name), p.Version), out: r.dist()})
}

func (r Repo) patchRelease(from string) error {
	p, err := r.stagePack()
	if err != nil {
		return err
	}
	if p, err = r.patch(p, from); err != nil {
		return err
	}
	return r.compilePatch(p)
}

// patch gathers what the patch to a whole pack brings, and writes the release down. It counts from an older main release: the first there was, so that it is for everybody.
func (r Repo) patch(whole *install.Payload, from string) (*install.Payload, error) {
	past, err := r.past()
	if err != nil {
		return nil, err
	}
	var base *install.Payload
	for _, old := range past {
		older := install.CompareVersions(old.Version, whole.Version) < 0
		if base == nil && older && old.Kind == install.KindMain && (from == "" || from == old.Version) {
			base = old
		}
	}
	if base == nil {
		return nil, fmt.Errorf("there is no main release before %s to make a patch from (modpack/releases)", whole.Version)
	}
	patch := *whole // (the whole one may be in use for the Setup)
	p := &patch
	full := p.Dir
	p.Kind, p.Carried, p.Dir = install.KindPatch, carried(p, past, base.Version), r.build("patch")
	if err := os.RemoveAll(p.Dir); err != nil {
		return nil, err
	}
	for _, f := range p.Carried {
		if err := link(filepath.Join(full, f), filepath.Join(p.Dir, f)); err != nil {
			return nil, err
		}
	}
	if err := writePayload(p); err != nil {
		return nil, err
	}
	if err := r.record(p); err != nil {
		return nil, err
	}
	var size int64
	for _, c := range p.Components {
		for _, f := range c.Files {
			for _, carry := range p.Carried {
				if carry == f.Path {
					size += f.Size
				}
			}
		}
	}
	fmt.Printf("== the patch updates %s and every later version: %d files, %.1f MB before compression\n", base.Version, len(p.Carried), float64(size)/1e6)
	return p, nil
}

func (r Repo) compilePatch(p *install.Payload) error {
	return r.compile(p, installer{kind: "patch", name: fmt.Sprintf("%s_%s_Patch", fileName(p.Name), p.Version), out: r.dist()})
}
