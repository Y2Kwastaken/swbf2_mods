package build

import (
	"crypto/sha256"
	"fmt"
	"os"
	"path/filepath"
	"slices"
	"time"

	"bf2/internal/bake"
	"bf2/internal/lvl"
)

// bake gives a map its look (Addon.bake). That takes half a minute, so the result stays in build/baked, under a name made from all that went into it.
func (j *job) bake(file []byte, settings string) ([]byte, error) {
	path := filepath.Join(j.project, filepath.FromSlash(settings))
	look, err := bake.Read(path)
	if err != nil {
		return nil, err
	}
	folder, game := filepath.Dir(path), filepath.Dir(lvl.Find("data/_lvl_pc/core.lvl", j.Game))
	sum := sha256.New()
	sum.Write(file)
	program, err := os.Executable()
	if err != nil {
		return nil, err
	}
	for _, f := range append(look.Files(game, folder), path, program) {
		b, err := os.ReadFile(f)
		if err != nil {
			return nil, err
		}
		fmt.Fprintln(sum, f, len(b))
		sum.Write(b)
	}
	kept := filepath.Join(j.Repo.Path("build"), "baked", fmt.Sprintf("%x.lvl", sum.Sum(nil)[:12]))
	if b, err := os.ReadFile(kept); err == nil {
		return b, nil
	}
	j.say("baking the light of a map: half a minute, only when something about it has changed")
	b, err := look.Map(file, game, folder)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", settings, err)
	}
	if err := save(kept+".part", b); err != nil {
		return nil, err
	}
	old, _ := filepath.Glob(filepath.Join(filepath.Dir(kept), "*.lvl"))
	slices.SortFunc(old, func(a, b string) int { return modified(b).Compare(modified(a)) })
	for _, f := range old[min(8, len(old)):] { // (30 MB each)
		os.Remove(f)
	}
	return b, os.Rename(kept+".part", kept)
}

func modified(path string) time.Time {
	if i, err := os.Stat(path); err == nil {
		return i.ModTime()
	}
	return time.Time{}
}
