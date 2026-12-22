package release

import (
	"archive/zip"
	"errors"
	"fmt"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
	"sync"

	"bf2/internal/install"
	"bf2/internal/repo"
)

// raiseVersions gets the numbers ready for a release: the pack's (the one asked for, or the next one when this one was made already), and
// that of each of our mods that changed since the release before and still has the number it had there.
func (r Repo) raiseVersions(want string) error {
	p, err := r.stagePack()
	if err != nil {
		return err
	}
	past, err := r.past()
	if err != nil {
		return err
	}
	version, err := nextVersion(p, past, want)
	if err != nil {
		return err
	}
	if version != p.Version {
		if err := setVersion(r.Path("modpack", "pack.json"), p.Version, version); err != nil {
			return err
		}
		fmt.Printf("== the pack: %s -> %s\n", p.Version, version)
	}
	_, mods, err := r.Pack()
	if err != nil {
		return err
	}
	for _, id := range unraised(p, before(past, version)) {
		for _, m := range mods {
			if m.ID != id {
				continue
			}
			to := raised(m.Version)
			if err := setVersion(r.Path(m.Dir, "mod.json"), m.Version, to); err != nil {
				return err
			}
			fmt.Printf("== %s changed: %s -> %s\n", m.Title, m.Version, to)
		}
	}
	return nil
}

var versionNumber = regexp.MustCompile(`^\d+(\.\d+)+$`)

// nextVersion is the number that a release of p gets. past is oldest first.
func nextVersion(p *install.Payload, past []*install.Payload, want string) (string, error) {
	if want != "" && !versionNumber.MatchString(want) {
		return "", fmt.Errorf("%q is not a version; one looks like 0.2.4", want)
	}
	if len(past) == 0 {
		if want == "" {
			want = p.Version
		}
		return want, nil
	}
	last := past[len(past)-1]
	if want != "" {
		if install.CompareVersions(want, last.Version) < 0 {
			return "", fmt.Errorf("version %s is older than the last release, %s", want, last.Version)
		}
		return want, nil
	}
	switch c := install.CompareVersions(p.Version, last.Version); {
	case c > 0 || c == 0 && sameFiles(p, last):
		return p.Version, nil
	default:
		return raised(last.Version), nil
	}
}

// raised is the next version: 0.2.3 -> 0.2.4, and 1.0 -> 1.0.1.
func raised(version string) string {
	parts := strings.Split(version, ".")
	if len(parts) < 3 {
		return version + ".1"
	}
	n, _ := strconv.Atoi(parts[len(parts)-1])
	parts[len(parts)-1] = strconv.Itoa(n + 1)
	return strings.Join(parts, ".")
}

// before is the last release older than version.
func before(past []*install.Payload, version string) *install.Payload {
	var out *install.Payload
	for _, old := range past {
		if install.CompareVersions(old.Version, version) < 0 {
			out = old
		}
	}
	return out
}

// unraised lists our mods with other files than in the older release, under the same number.
func unraised(p, old *install.Payload) []string {
	if old == nil {
		return nil
	}
	var out []string
	for _, c := range p.Components {
		for _, o := range old.Components {
			if c.ID == o.ID && c.Provides == "" && c.Version == o.Version &&
				!sameFiles(&install.Payload{Components: []install.Component{c}}, &install.Payload{Components: []install.Component{o}}) {
				out = append(out, c.ID)
			}
		}
	}
	return out
}

// setVersion changes the number in a pack.json or mod.json, and nothing else in the file.
func setVersion(path, from, to string) error {
	b, err := os.ReadFile(path)
	if err != nil {
		return err
	}
	line := regexp.MustCompile(`("version"\s*:\s*")` + regexp.QuoteMeta(from) + `"`)
	if len(line.FindAll(b, -1)) != 1 {
		return fmt.Errorf("%s does not have version %s once", path, from)
	}
	return os.WriteFile(path, line.ReplaceAll(b, []byte("${1}"+to+`"`)), 0o644)
}

// everything makes all that is handed out with a version, and tries the installers. The Setup is most of the work, and a small update can
// do without a new one: who does not have the pack installs the last Setup, then the patch.
func (r Repo) everything(withSetup bool) error {
	p, err := r.stagePack()
	if err != nil {
		return err
	}
	past, err := r.past()
	if err != nil {
		return err
	}
	if ids := unraised(p, before(past, p.Version)); len(ids) > 0 {
		return fmt.Errorf("changed, with the version of the last release: %s. Run `bf2 release versions` and build again", strings.Join(ids, ", "))
	}
	if withSetup { // (first: the patch and the zips look at what was released)
		if err := r.record(p); err != nil {
			return err
		}
	}
	patch, err := r.patch(p, "")
	if err != nil {
		return err
	}
	if err := ensureInno(); err != nil {
		return err
	}
	_, mods, err := r.Pack()
	if err != nil {
		return err
	}
	single := filepath.Join(r.dist(), "Single_mods_"+p.Version)
	if err := os.RemoveAll(single); err != nil { // (of an earlier try at this version)
		return err
	}
	jobs := []func() error{
		func() error { return r.compilePatch(patch) },
		func() error { return r.sourceZip(single) },
	}
	if withSetup {
		jobs = append(jobs, func() error { return r.setup(p) })
	}
	for _, m := range mods {
		if m.Provides == "" { // (not other people's)
			jobs = append(jobs, func() error { return r.modZip(m, single) })
		}
	}
	if err := together(4, jobs); err != nil {
		return err
	}
	if err := r.try(p, withSetup); err != nil {
		return err
	}
	fmt.Printf("\n== %s %s is in %s\n   Commit modpack/releases/%s.json and the raised versions.\n", p.Name, p.Version, r.dist(), p.Version)
	return nil
}

// together does jobs, at most n at a time.
func together(n int, jobs []func() error) error {
	var wait sync.WaitGroup
	errs := make([]error, len(jobs))
	free := make(chan struct{}, n)
	for i, job := range jobs {
		wait.Add(1)
		free <- struct{}{}
		go func() {
			defer wait.Done()
			errs[i] = job()
			<-free
		}()
	}
	wait.Wait()
	return errors.Join(errs...)
}

// mainCheckout is the folder of the repository itself when this is a git worktree of it: worktrees come and go, what is handed out stays.
func (r Repo) mainCheckout() Repo {
	out, err := exec.Command("git", "-C", r.Path(), "rev-parse", "--path-format=absolute", "--git-common-dir").Output()
	if err != nil {
		return r
	}
	dir := repo.Repo(filepath.Dir(strings.TrimSpace(string(out))))
	if !exists(dir.Path("modpack", "pack.json")) {
		return r
	}
	return Repo{dir}
}

// sourceZip is the source of Vanilla Plus Menus and of what builds it: the files as they are now, without what git ignores.
func (r Repo) sourceZip(out string) error {
	parts := []string{"Taskfile.yml", "bf2", "bf2_haxe", "vanilla_plus_menus", "modpack/pack.json"}
	args := append([]string{"-C", r.Path(), "ls-files", "-z", "--cached", "--others", "--exclude-standard", "--deduplicate", "--"}, parts...)
	list, err := exec.Command("git", args...).Output()
	if err != nil {
		return fmt.Errorf("git ls-files: %w", err)
	}
	if err := os.MkdirAll(out, 0o755); err != nil {
		return err
	}
	path := filepath.Join(out, "Vanilla_Plus_Menus_source.zip")
	f, err := os.Create(path)
	if err != nil {
		return err
	}
	z := zip.NewWriter(f)
	for _, name := range strings.Split(strings.TrimRight(string(list), "\x00"), "\x00") {
		if !exists(r.Path(name)) {
			continue // (deleted, and not committed yet)
		}
		if err = addToZip(z, r.Path(name), "Vanilla Plus Menus source/"+name); err != nil {
			break
		}
	}
	if err = errors.Join(err, z.Close(), f.Close()); err != nil {
		return err
	}
	fmt.Println("== made", path)
	return nil
}

func addToZip(z *zip.Writer, path, name string) error {
	in, err := os.Open(path)
	if err != nil {
		return err
	}
	defer in.Close()
	info, err := in.Stat()
	if err != nil {
		return err
	}
	h := &zip.FileHeader{Name: name, Method: zip.Deflate, Modified: info.ModTime()}
	h.SetMode(info.Mode())
	w, err := z.CreateHeader(h)
	if err != nil {
		return err
	}
	_, err = io.Copy(w, in)
	return err
}
