package build

import (
	"bytes"
	_ "embed"
	"errors"
	"fmt"
	"maps"
	"os"
	"path/filepath"
	"regexp"
	"slices"
	"strings"

	"bf2/internal/assets"
	"bf2/internal/lvl"
)

//go:embed addme.lua
var addmeScript string

// the stock scripts that a mission can use
var shared = []string{"setup_teams", "Objective", "MultiObjectiveContainer", "ObjectiveConquest", "ObjectiveCTF", "ObjectiveOneFlagCTF",
	"ObjectiveTDM", "ObjectiveAssault", "SoundEvent_ctf"}

func (j *job) addon(a *addon, check bool) error {
	for i, d := range a.copyFrom {
		a.copyFrom[i] = filepath.Join(j.project, d)
		if !exists(a.copyFrom[i]) {
			return fmt.Errorf("copyFrom: no folder %s", a.copyFrom[i])
		}
	}
	if own, err := j.ownSources(check); err != nil {
		return err
	} else if own != "" {
		a.copyFrom = append([]string{own}, a.copyFrom...)
		a.menu = exists(filepath.Join(own, menuFile))
	}
	for _, m := range a.maps {
		if m.name == "" {
			var err error
			if m.namesFrom, err = j.owner(m.id, a.needs); err != nil {
				return err
			}
		}
	}
	if err := j.missionScripts(a); err != nil {
		return err
	}
	own, err := j.tryOut(a)
	if err != nil || check {
		return err
	}
	return j.packAddon(a, own)
}

// owner is the core.lvl with the name of a map that already exists: "" if the game has it.
func (j *job) owner(id string, needs []string) (string, error) {
	key := lvl.FNV("mapname.name." + id)
	entry := regexp.MustCompile(`(?i)(?:^|[^a-z0-9_])(` + id + `)%s_%s`)
	listed := func(menu string) (bool, error) { // the menu compares ids exactly: "tat2" is not "TAT2"
		b, _ := os.ReadFile(menu)
		m := entry.FindSubmatch(b)
		if m != nil && string(m[1]) != id {
			return false, fmt.Errorf("extendMap: write the map id as %q, not %q", m[1], id)
		}
		return m != nil, nil
	}
	if j.texts.In("english").Has(key) {
		if ok, err := listed(lvl.Find("data/_lvl_pc/shell.lvl", j.Game)); ok || err != nil {
			return "", err
		}
	}
	for _, n := range needs {
		f := lvl.Find("addon/"+n+"/data/_lvl_pc/core.lvl", j.Game)
		if f == "" {
			continue
		}
		t, err := lvl.ReadTexts(f)
		if err != nil {
			return "", err
		}
		if t.In("english").Has(key) {
			if ok, err := listed(lvl.Find("addon/"+n+"/addme.script", j.Game)); ok || err != nil {
				return f, err
			}
		}
	}
	return "", fmt.Errorf("extendMap: neither the game nor %s has a map %s", or(strings.Join(needs, " / "), "a needed addon"), id)
}

// missionScripts writes the addon's script, the stock ones it uses, and a small one for each mission.
func (j *job) missionScripts(a *addon) error {
	common := filepath.Join(j.Tools.Folder, "data", "Common", "scripts")
	if !exists(common) {
		return fmt.Errorf("Mod Tools not found at %s (BF2_MODTOOLS in build.local)", j.Tools.Folder)
	}
	if err := j.write("scripts/"+a.script+".lua", j.code); err != nil {
		return err
	}
	stock := []string{"setup_teams"}
	for i, s := range shared {
		if err := copyTo(filepath.Join(common, s+".lua"), j.path("scripts", s+".lua")); err != nil {
			return err
		}
		if i >= 3 && i < 8 && strings.Contains(j.code, s+":New") {
			stock = append(stock, s)
		}
	}
	for _, n := range a.missions() {
		var b strings.Builder
		for _, s := range append(slices.Clone(stock), a.script) {
			fmt.Fprintf(&b, "ScriptCB_DoFile(%q)\n", s)
		}
		fmt.Fprintf(&b, "BF2HX_start(%q)\n", n)
		if err := j.write("scripts/"+n+".lua", b.String()); err != nil {
			return err
		}
	}
	return nil
}

func quoteList(items []string) string {
	q := make([]string, len(items))
	for i, s := range items {
		q[i] = `"` + s + `"`
	}
	return "{ " + strings.Join(q, ", ") + " }"
}

// addme is the script that tells the game's menus what the addon has.
func (a *addon) addme() string {
	var b strings.Builder
	b.WriteString(strings.ReplaceAll(addmeScript, "@ID@", a.id))
	fmt.Fprintf(&b, "if Installed(%s) then\n", quoteList(a.needs))
	ours := false
	for _, m := range a.maps {
		ours = ours || m.name != ""
		for i, p := range m.parts() {
			if len(p.needs) > 0 {
				fmt.Fprintf(&b, "\tif Installed(%s) then\n\t", quoteList(p.needs))
			}
			var flags, missions []string
			flag := func(f string) {
				if f += " = 1"; !slices.Contains(flags, f) {
					flags = append(flags, f)
				}
			}
			for _, x := range p.missions {
				flag("era_" + x.era)
				missions = append(missions, m.mission(x))
			}
			for _, x := range p.missions {
				mode := x.mode
				if mode == "ass" { // (the one mode with two names)
					mode = "assault"
				}
				flag("mode_" + mode + "_" + x.era)
			}
			for k, c := range m.color {
				flags = append(flags, []string{"red", "green", "blue"}[k]+" = "+c)
			}
			var named []string
			for _, e := range m.eras {
				if slices.ContainsFunc(p.missions, func(x mission) bool { return x.era == e.era }) {
					s := fmt.Sprintf("name = %q", e.name)
					if e.icon != "" {
						s += fmt.Sprintf(", icon2 = %q", e.icon)
					}
					named = append(named, fmt.Sprintf("era_%s = { %s }", e.era, s))
				}
			}
			if len(named) > 0 {
				flags = append(flags, "change = { "+strings.Join(named, ", ")+" }")
			}
			do := "ExtendMap"
			if m.name != "" && i == 0 {
				do = "AddMap"
			}
			fmt.Fprintf(&b, "\t%s(\"%s\", { %s }, %s)\n", do, m.id, strings.Join(flags, ", "), quoteList(missions))
			if len(p.needs) > 0 {
				b.WriteString("\tend\n")
			}
		}
	}
	b.WriteString("end\n")
	if a.menu {
		fmt.Fprintf(&b, `ReadDataFile("..\\..\\addon\\%s\\data\\_LVL_PC\\%s")`+"\n", a.id, menuFile)
	}
	if ours {
		fmt.Fprintf(&b, `ReadDataFile("..\\..\\addon\\%s\\data\\_LVL_PC\\core.lvl")`+"\n", a.id)
	}
	return b.String()
}

func (j *job) folders(names ...string) error {
	for _, n := range names {
		if err := os.MkdirAll(j.path(n), 0o755); err != nil {
			return err
		}
	}
	return nil
}

var clean = regexp.MustCompile(`\b0 Errors\s+0 Warnings`)

// packAddon makes the addon's folder in build/addon.
func (j *job) packAddon(a *addon, own ownFiles) error {
	out := j.path("addon", a.id)
	data := filepath.Join(out, "data", "_LVL_PC")
	if err := j.folders("mission", "munged", "addme", "addon/"+a.id+"/data/_LVL_PC"); err != nil {
		return err
	}
	if err := copyTo(filepath.Join(j.Tools.Folder, "data/Common/mission/ingame_movies.mcfg"), j.path("mission/ingame_movies.mcfg")); err != nil {
		return err
	}
	if err := j.write("addme/addme.lua", a.addme()); err != nil {
		return err
	}
	missions := a.missions()
	for _, n := range missions {
		if err := j.write("mission/"+n+".req", req(section("script", n))); err != nil {
			return err
		}
	}
	if err := j.write("mission.req", req(section("config", "ingame_movies"), section("script", append(slices.Clone(shared), a.script)...), section("lvl", missions...))); err != nil {
		return err
	}
	err := all(
		func() error { return j.Tools.Munge(j.dir, "ScriptMunge.exe", `scripts\*.lua`, "munged") },
		func() error {
			return j.Tools.Munge(j.dir, "ConfigMunge.exe", `mission\*.mcfg`, "munged", "-hashstrings")
		},
		func() error { return j.Tools.Munge(j.path("addme"), "ScriptMunge.exe", "addme.lua", `..\addon\`+a.id) },
	)
	if err == nil {
		err = j.Tools.Pack(j.dir, `mission\*.req`, "munged", "munged")
	}
	if err == nil {
		err = j.Tools.Pack(j.dir, "mission.req", "munged", `addon\`+a.id+`\data\_LVL_PC`)
	}
	if err != nil {
		return err
	}
	logs, _ := filepath.Glob(j.path("*.log"))
	for _, l := range logs {
		if b, _ := os.ReadFile(l); !clean.Match(b) {
			fmt.Fprintln(j.Log, strings.TrimSpace(string(b)))
		}
	}
	junk, _ := filepath.Glob(filepath.Join(out, "*.log"))
	for _, f := range append(junk, filepath.Join(out, "addme.script.req")) {
		os.Remove(f)
	}
	for _, n := range append([]string{a.script}, missions...) {
		if !exists(j.path("munged", n+".script")) {
			return fmt.Errorf("%s.lua did not compile", n)
		}
	}
	for _, f := range []string{filepath.Join(out, "addme.script"), filepath.Join(data, "mission.lvl")} {
		if err := made(f); err != nil {
			return err
		}
	}
	there, err := layerNames(filepath.Join(data, "mission.lvl"))
	if err != nil {
		return err
	}
	for _, n := range missions {
		if !there[lvl.FNV(n)] {
			return fmt.Errorf("mission.lvl is missing %s", n)
		}
	}
	extra, err := j.copyFiles(a, own, data)
	if err != nil {
		return err
	}
	return j.addonTexts(a, extra, data)
}

func (j *job) addonTexts(a *addon, extra lvl.Texts, data string) error {
	texts := slices.Clone(a.texts)
	var borrowed []lvl.Borrowed
	for _, m := range a.maps {
		if m.name != "" {
			texts = append(texts, lvl.Text1{Key: "mapname.name." + m.id, Text: m.name}, lvl.Text1{Key: "mapname.description." + m.id, Text: m.about})
		} else if m.namesFrom != "" {
			t, err := lvl.ReadTexts(m.namesFrom)
			if err != nil {
				return err
			}
			borrowed = append(borrowed, lvl.Borrowed{Texts: t, Map: m.id})
		}
	}
	if len(a.later) > 0 {
		if err := save(filepath.Join(data, "stock_names.lvl"), lvl.NamesLvl(a.later, j.texts)); err != nil {
			return err
		}
	}
	return save(filepath.Join(data, "core.lvl"), lvl.CoreLvl(j.texts, texts, borrowed, extra, a.later))
}

// ownFiles are the files of other mods that the missions read out of the addon, by where they are copied from.
type ownFiles map[string]*ownFile

type ownFile struct {
	path   string // in the addon's _LVL_PC
	layers map[string]bool
	every  bool // the whole file: a mission reads it without naming layers
	sound  bool
}

// copyFiles puts in the files of other mods, with only what the missions read. It gives the names of the units and weapons in them.
func (j *job) copyFiles(a *addon, own ownFiles, data string) (lvl.Texts, error) {
	var before, after, looks int
	known := map[uint32]bool{}
	for _, source := range slices.Sorted(maps.Keys(own)) {
		f := own[source]
		b, err := os.ReadFile(source)
		if err != nil {
			return nil, err
		}
		before += len(b)
		path := strings.ReplaceAll(f.path, "\\", "/")
		kind, _, _ := strings.Cut(strings.ToLower(path), "/")
		switch {
		case kind == "load":
			b, err = assets.LoadingScreen(source, b)
		case !f.sound && !strings.EqualFold(path, menuFile):
			c := assets.Changes{}
			if !f.every {
				c.Layers = slices.Sorted(maps.Keys(f.layers))
			}
			if kind != "side" {
				c.Vehicles, c.Moved = a.vehicles, a.moved[slashes(path)]
			}
			b, err = assets.Trim(source, b, c)
			if look := a.baked[slashes(path)]; err == nil && look != "" {
				looks++
				b, err = j.bake(b, look)
			}
		}
		if err != nil {
			return nil, err
		}
		if kind == "side" {
			top, err := lvl.File(b)
			if err != nil {
				return nil, err
			}
			for n := range classNames(top) {
				first, rest, _ := strings.Cut(n, "_")
				known[lvl.FNV("entity."+first+"."+rest)] = true
				known[lvl.FNV("weapons."+first+"."+strings.Replace(rest, "_", ".", 1))] = true
			}
		}
		after += len(b)
		if err := save(filepath.Join(data, filepath.FromSlash(path)), b); err != nil {
			return nil, err
		}
	}
	if looks < len(a.baked) {
		return nil, fmt.Errorf("a map to bake is not one that a mission reads: %s", strings.Join(slices.Sorted(maps.Keys(a.baked)), ", "))
	}
	if len(own) > 0 {
		j.say("copied %d files, %.0f MB of %.0f MB", len(own), float64(after)/1e6, float64(before)/1e6)
	}
	core := lvl.Find("core.lvl", a.copyFrom...)
	if core == "" || len(known) == 0 {
		return nil, nil
	}
	all, err := lvl.ReadTexts(core)
	if err != nil {
		return nil, err
	}
	var out lvl.Texts
	for _, t := range all {
		some := lvl.NewTable(t.Language)
		for _, k := range t.Keys() {
			if known[k] {
				some.Set(k, t.Entry(k))
			}
		}
		out = append(out, some)
	}
	return out, nil
}

// classNames are the names of the units, weapons and ordnance in a file, in lower case.
func classNames(chunks []lvl.Chunk) map[string]bool {
	out := map[string]bool{}
	lvl.Walk(chunks, func(c lvl.Chunk) {
		if c.Tag == "entc" || c.Tag == "wpnc" || c.Tag == "ordc" {
			out[strings.ToLower(lvl.Text(lvl.Get(c.Body, "TYPE")))] = true
		}
	})
	return out
}

// layerNames are the numbers of the layers of a file, without reading all of it.
func layerNames(path string) (map[uint32]bool, error) {
	f, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer f.Close()
	out := map[uint32]bool{}
	head := make([]byte, 12)
	for p := int64(8); ; {
		if _, err := f.ReadAt(head, p); err != nil {
			return out, nil // (the end)
		}
		if bytes.Equal(head[:4], []byte("lvl_")) {
			out[lvl.U32(head, 8)] = true
		}
		p += 8 + (int64(lvl.U32(head, 4))+3)&^3
	}
}

var errMissions = errors.New("the missions do not run")
