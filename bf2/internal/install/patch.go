package install

import (
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"sort"
	"strings"
)

// NeedMain is why a patch cannot be used on a game: it takes the main release.
type NeedMain struct{ Why string }

func (e *NeedMain) Error() string {
	return e.Why + " Nothing was changed. Use the main release of the pack instead: it installs everything again."
}

// IsNeedMain says whether an error means "get the main release".
func IsNeedMain(err error) bool { var n *NeedMain; return errors.As(err, &n) }

// wantedFile is a file that a component has in this version.
type wantedFile struct {
	rel  string // under GameData, with /
	src  string // in the payload
	file File
	item Item
}

// patch brings the components that are installed to the payload's version. It reads the record of the last install, not the game: what
// differs between the two versions is replaced, and first every such file has to be the one that was installed.
func (x *run) patch() error {
	m, installed := x.r.Manifest, x.r.InstalledVersion // (m's own version is the new one already)
	if m == nil || len(m.Components) == 0 || installed == "" {
		return &NeedMain{"The Battlefront Plus Pack is not installed in this game, and a patch only updates it."}
	}
	if CompareVersions(installed, x.p.Version) > 0 {
		return fmt.Errorf("version %s of the pack is installed, which is newer than this patch (%s): there is nothing to do", installed, x.p.Version)
	}
	var changes []change
	var trouble, tooOld []string
	next := map[string]ManifestComponent{}
	patchedRels := map[string]bool{} // files of one component that another one replaces (BFX's mission.lvl)
	for id := range m.Components {
		if c := x.p.Component(id); c != nil {
			for _, it := range c.Items {
				if it.Kind == "patch" {
					patchedRels[strings.ToLower(x.missionRel(it.Addon))] = true
				}
			}
		}
	}
	for _, c := range x.p.Components {
		old, ok := m.Components[c.ID]
		if !ok {
			continue
		}
		want, warnings, err := x.wanted(&c, old)
		if err != nil {
			return err
		}
		mc := ManifestComponent{Version: c.Version, Files: map[string]string{}, Loaders: old.Loaders, Patch: old.Patch}
		had := map[string]string{} // lower case path -> path in the record
		for rel := range old.Files {
			had[strings.ToLower(rel)] = rel
		}
		changed := false
		for _, w := range want {
			key := strings.ToLower(w.rel)
			rec := had[key]
			delete(had, key)
			mc.Files[w.rel] = w.file.Sha
			if w.item.Kind == "patch" {
				mc.Patch = w.item.Addon
			}
			if w.item.Kind == "loader" && rec == "" {
				mc.Loaders = append(append([]string{}, mc.Loaders...), filepath.Base(w.rel))
			}
			under := w.item.Kind != "patch" && patchedRels[key] // the copy in the game is another component's
			disk := ci(x.g.Root, w.rel)
			if rec != "" && old.Files[rec] == w.file.Sha {
				if !exists(disk) || (!under && fileSize(disk) != w.file.Size) {
					trouble = append(trouble, w.rel)
				}
				continue
			}
			if under {
				tooOld = append(tooOld, w.rel) // (its original is not in the game to be replaced, only in mod_backups)
				continue
			}
			changed = true
			if exists(disk) {
				sha, err := sha256File(disk)
				if err != nil {
					return err
				}
				if sha == w.file.Sha {
					continue
				}
				if rec == "" || sha != old.Files[rec] {
					trouble = append(trouble, w.rel)
					continue
				}
			} else if rec != "" {
				trouble = append(trouble, w.rel)
				continue
			}
			src := x.p.src(w.src)
			if !exists(src) && !x.o.DryRun {
				tooOld = append(tooOld, w.rel)
				continue
			} else if x.o.DryRun && !x.p.carries(w.src) {
				tooOld = append(tooOld, w.rel)
				continue
			}
			changes = append(changes, change{Rel: x.rel(disk), Src: src, Sha: w.file.Sha})
		}
		for _, rel := range had { // no longer part of the component
			changed = true
			disk := ci(x.g.Root, rel)
			if !exists(disk) {
				continue
			}
			if sha, err := sha256File(disk); err != nil || sha != old.Files[rel] {
				trouble = append(trouble, rel)
				continue
			}
			changes = append(changes, change{Rel: x.rel(disk)})
		}
		next[c.ID] = mc
		if changed || old.Version != c.Version {
			if old.Version != c.Version {
				x.say(fmt.Sprintf("Update %s from %s to %s", c.Title, old.Version, c.Version))
			} else {
				x.say("Update " + c.Title)
			}
		}
		x.plan.Warnings = append(x.plan.Warnings, warnings...)
	}
	if len(trouble) > 0 {
		return &NeedMain{fmt.Sprintf("These files of the pack are missing, or something else changed them: %s.", few(trouble))}
	}
	if len(tooOld) > 0 {
		return &NeedMain{fmt.Sprintf("Version %s of the pack is too old for this patch.", installed)}
	}
	sort.SliceStable(changes, func(i, j int) bool { return changes[i].Rel < changes[j].Rel })
	if len(changes) == 0 && installed == x.p.Version {
		x.say("Everything is up to date already")
		return nil
	}
	x.plan.Summary = append([]string{fmt.Sprintf("Update the pack from %s to %s", installed, x.p.Version)}, x.plan.Summary...)
	for id, mc := range next {
		x.m.Components[id] = mc
	}
	var size int64
	for _, c := range changes {
		size += fileSize(c.Src)
		if c.Src == "" {
			x.plan.Details = append(x.plan.Details, "remove "+c.Rel)
		} else {
			x.plan.Details = append(x.plan.Details, "replace "+c.Rel)
		}
	}
	x.addW(fmt.Sprintf("replace or remove %d files, all of them or none", len(changes)), size, func() error {
		record := filepath.Join(x.g.Root, manifestName)
		tmp := record + ".new"
		defer os.Remove(tmp)
		x.m.stamp()
		b, err := json.MarshalIndent(x.m, "", "  ")
		if err != nil {
			return err
		}
		if err := os.WriteFile(tmp, b, 0o644); err != nil {
			return err
		}
		return transact(x.g, append(changes, change{Rel: manifestName, Src: tmp}), x.advance)
	})
	return nil
}

// carries says whether the payload has the file itself, not only its hash. (A plan is made before the files are unpacked.)
func (p *Payload) carries(src string) bool {
	if p.Kind != KindPatch {
		return true
	}
	for _, s := range p.Carried {
		if s == src {
			return true
		}
	}
	return false
}

func (x *run) missionRel(addon string) string {
	path := missionPath(x.g, addon)
	if path == "" {
		return ""
	}
	return x.rel(path)
}

// wanted lists the files a component has in the payload's version, where they are in this game.
func (x *run) wanted(c *Component, old ManifestComponent) ([]wantedFile, []string, error) {
	var out []wantedFile
	var warnings []string
	add := func(rel, src string, it Item) error {
		f, ok := x.p.files[src]
		if !ok {
			return fmt.Errorf("payload.json does not list %s", src)
		}
		out = append(out, wantedFile{rel, src, f, it})
		return nil
	}
	recorded := func(rel string) bool {
		for r := range old.Files {
			if strings.EqualFold(r, rel) {
				return true
			}
		}
		return false
	}
	for _, it := range c.Items {
		var err error
		switch it.Kind {
		case "file":
			disk := ci(x.g.Root, it.Dest)
			if len(it.Marker) > 0 && !recorded(it.Dest) && exists(disk) && !fileHas(disk, 8<<20, it.Marker...) {
				warnings = append(warnings, it.Dest+" is another mod's: left alone, "+c.Title+" is not complete")
				continue
			}
			err = add(it.Dest, it.Src, it)
		case "tree":
			for _, f := range c.Files {
				if rest, ok := strings.CutPrefix(f.Path, it.Src+"/"); ok && err == nil {
					err = add(it.Dest+"/"+rest, f.Path, it)
				}
			}
		case "loader":
			name := ""
			for _, l := range old.Loaders {
				if strings.HasPrefix(l, it.LoaderKind+"_") {
					name = l
				}
			}
			if name == "" {
				if name, err = freeSlot(x.g, it); err != nil {
					return nil, nil, err
				}
			}
			err = add(x.rel(ci(x.g.lvl(), name)), it.SrcDir+"/"+name, it)
		case "patch":
			rel := x.missionRel(it.Addon)
			if rel == "" {
				return nil, nil, &NeedMain{fmt.Sprintf("addon/%s is not in the game any more.", it.Addon)}
			}
			if sha, _ := sha256File(filepath.Join(x.g.backups(), it.Addon+"_mission.lvl")); sha != it.OriginalSha {
				return nil, nil, &NeedMain{fmt.Sprintf("The copy of %s's own mission.lvl in mod_backups is missing or not the right one.", it.Addon)}
			}
			err = add(rel, it.Src, it)
		}
		if err != nil {
			return nil, nil, err
		}
	}
	return out, warnings, nil
}

// few names some of a list.
func few(list []string) string {
	sort.Strings(list)
	if len(list) > 4 {
		return fmt.Sprintf("%s and %d more", strings.Join(list[:4], ", "), len(list)-4)
	}
	return strings.Join(list, ", ")
}
