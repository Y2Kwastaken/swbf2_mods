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

// patch brings the components that are installed to the payload's version. The record of the last install says which those are. A file that
// the patch has is put in whatever is there now (changed by hand, deleted, or put back by another installer): only a file that is wrong and
// that the patch does not have takes the main release.
func (x *run) patch() error {
	m, installed := x.r.Manifest, x.r.InstalledVersion // (m's own version is the new one already)
	if m == nil || len(m.Components) == 0 || installed == "" {
		return &NeedMain{"The Battlefront Plus Pack is not installed in this game, and a patch only updates it."}
	}
	if CompareVersions(installed, x.p.Version) > 0 {
		return fmt.Errorf("version %s of the pack is installed, which is newer than this patch (%s): there is nothing to do", installed, x.p.Version)
	}
	var changes []change
	var trouble, tooOld, repaired []string
	next := map[string]ManifestComponent{}
	taken := map[string]bool{}       // the loader files that this patch has given out
	patchedRels := map[string]bool{} // files of one component that another one replaces (BFX's mission.lvl)
	for id := range m.Components {
		if c := x.p.Component(id); c != nil {
			for _, it := range c.Items { // (Dark Times II's menu loader has a fixed number)
				if it.Kind == "file" {
					taken[strings.ToLower(filepath.Base(it.Dest))] = true
				}
			}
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
		if CompareVersions(old.Version, c.Version) > 0 { // (installed by itself, from its own zip)
			x.say(fmt.Sprintf("Leave %s as it is: %s is newer than the %s of this patch", c.Title, old.Version, c.Version))
			for _, l := range old.Loaders {
				taken[strings.ToLower(l)] = true
			}
			continue
		}
		want, theirs, err := x.wanted(&c, old, &changes, taken)
		if err != nil {
			return err
		}
		mc := ManifestComponent{Version: c.Version, Files: map[string]string{}, Patch: old.Patch}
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
			if w.item.Kind == "loader" {
				mc.Loaders = append(mc.Loaders, filepath.Base(w.rel))
			}
			under := w.item.Kind != "patch" && patchedRels[key] // the copy in the game is another component's
			disk := ci(x.g.Root, w.rel)
			has := x.p.carries(w.src) && (x.o.DryRun || exists(x.p.src(w.src)))
			same := rec != "" && old.Files[rec] == w.file.Sha // in both versions
			if same && under {
				continue
			}
			if same && exists(disk) && fileSize(disk) == w.file.Size && !has {
				continue // (its hash is not looked at: these are hundreds of MB)
			}
			if under {
				tooOld = append(tooOld, w.rel) // (its original is not in the game to be replaced, only in mod_backups)
				continue
			}
			changed = changed || !same
			altered := rec != "" // or gone
			if exists(disk) {
				sha, err := sha256File(disk)
				if err != nil {
					return err
				}
				if sha == w.file.Sha {
					continue
				}
				altered = rec == "" || sha != old.Files[rec]
			}
			switch {
			case has:
				if altered && rec != "" {
					repaired = append(repaired, w.rel)
				}
				changes = append(changes, change{Rel: x.rel(disk), Src: x.p.src(w.src), Sha: w.file.Sha})
			case altered:
				trouble = append(trouble, w.rel)
			default:
				tooOld = append(tooOld, w.rel)
			}
		}
		for _, rel := range had { // no longer part of the component
			changed = true
			disk := ci(x.g.Root, rel)
			if !exists(disk) || theirs[strings.ToLower(rel)] {
				continue
			}
			if sha, err := sha256File(disk); (err != nil || sha != old.Files[rel]) && !c.owns(rel) {
				x.warn(rel + " is not the pack's any more: left alone")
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
	}
	if len(trouble) > 0 {
		return &NeedMain{fmt.Sprintf("These files of the pack are missing, or something else changed them: %s.", few(trouble))}
	}
	if len(tooOld) > 0 {
		return &NeedMain{fmt.Sprintf("Version %s of the pack is too old for this patch.", installed)}
	}
	if len(repaired) > 0 {
		x.say("Put right what is missing or was changed: " + few(repaired))
	}
	if _, ok := m.Components[coloredMaps]; ok && x.colorsOff() {
		off := x.g.noColors()
		changes = append(changes, change{Rel: x.rel(x.g.noColorsBackup()), Src: off}, change{Rel: x.rel(off)})
	}
	// (the copies for mod_backups first: they are made from files that are replaced after that)
	first := func(c change) bool { return strings.HasPrefix(c.Rel, "mod_backups/") }
	sort.SliceStable(changes, func(i, j int) bool {
		if a, b := first(changes[i]), first(changes[j]); a != b {
			return a
		}
		return changes[i].Rel < changes[j].Rel
	})
	if len(changes) == 0 && installed == x.p.Version {
		x.say("Everything is up to date already")
		return nil
	}
	if installed != x.p.Version {
		x.plan.Summary = append([]string{fmt.Sprintf("Update the pack from %s to %s", installed, x.p.Version)}, x.plan.Summary...)
	}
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

// owns says whether a path is in a folder that is all the component's.
func (c *Component) owns(rel string) bool {
	for _, it := range c.Items {
		if it.Kind == "tree" && strings.HasPrefix(strings.ToLower(rel), strings.ToLower(it.Dest)+"/") {
			return true
		}
	}
	return false
}

// wanted lists the files a component has in the payload's version, where they are in this game, and the paths (lower case) that another
// mod's file has now. A copy of BFX's own mission.lvl that has to be made goes to the changes, and a loader's number to `taken`: two mods of
// one patch cannot have the same.
func (x *run) wanted(c *Component, old ManifestComponent, changes *[]change, taken map[string]bool) ([]wantedFile, map[string]bool, error) {
	var out []wantedFile
	theirs := map[string]bool{}
	add := func(rel, src string, it Item) error {
		f, ok := x.p.files[src]
		if !ok {
			return fmt.Errorf("payload.json does not list %s", src)
		}
		out = append(out, wantedFile{rel, src, f, it})
		return nil
	}
	for _, it := range c.Items {
		var err error
		switch it.Kind {
		case "file":
			disk := ci(x.g.Root, it.Dest)
			if len(it.Marker) > 0 && exists(disk) && !fileHas(disk, 8<<20, it.Marker...) {
				if !isKnownDLL(it.Dest) { // (there is a warning about those already)
					x.warn(it.Dest + " is another mod's now: left alone, " + c.Title + " is not complete")
				}
				theirs[strings.ToLower(it.Dest)] = true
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
				// (when it is gone, or another mod has taken the number, ours goes to the first one that is free: the 1.3 patch stops at the
				// first number that is missing, so the old one can be out of reach)
				disk := ci(x.g.lvl(), l)
				if strings.HasPrefix(l, it.LoaderKind+"_") && exists(disk) && fileHas(disk, loaderMaxSize, it.Marker...) && !taken[strings.ToLower(l)] {
					name = l
				}
			}
			if name == "" {
				if name, err = freeSlot(x.g, it, taken); err != nil {
					return nil, nil, err
				}
			}
			taken[strings.ToLower(name)] = true
			err = add(x.rel(ci(x.g.lvl(), name)), it.SrcDir+"/"+name, it)
		case "patch":
			rel := x.missionRel(it.Addon)
			if rel == "" {
				return nil, nil, &NeedMain{fmt.Sprintf("addon/%s is not in the game any more.", it.Addon)}
			}
			disk := ci(x.g.Root, rel)
			sha, err := sha256File(disk)
			if err != nil {
				return nil, nil, err
			}
			original := sha == it.OriginalSha // (somebody installed the addon again)
			if !original && !it.isOurs(sha) && recordedPatch(x.g, it.Addon) != sha {
				return nil, nil, &NeedMain{fmt.Sprintf("addon/%s/mission.lvl is not the pack's, and not %s's own either: another mod changed it.", it.Addon, it.Addon)}
			}
			backup := filepath.Join(x.g.backups(), it.Addon+"_mission.lvl")
			if kept, _ := sha256File(backup); kept != it.OriginalSha {
				if original {
					*changes = append(*changes, change{Rel: x.rel(backup), Src: disk, Sha: sha})
				} else {
					x.warn(fmt.Sprintf("The copy of %s's own mission.lvl in mod_backups is gone, so taking the pack out cannot put it back.", it.Addon))
				}
			}
			err = add(rel, it.Src, it)
		}
		if err != nil {
			return nil, nil, err
		}
	}
	return out, theirs, nil
}

// few names some of a list.
func few(list []string) string {
	sort.Strings(list)
	if len(list) > 4 {
		return fmt.Sprintf("%s and %d more", strings.Join(list[:4], ", "), len(list)-4)
	}
	return strings.Join(list, ", ")
}
