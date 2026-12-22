package build

import (
	_ "embed"
	"fmt"
	"strings"
)

// The 1.3 patch loads `custom_gc_11.lvl`, 12... in the main menus and `user_script_11.lvl`, 12... in every match, and stops at the first
// missing number, so a mod cannot have a number of its own: another may hold it. The mod's data has a fixed name, and a tiny loader file
// exists for each number. The installer copies the one for the first free number.
//
// If two loaders end up installed, only the first one that runs loads the mod (a variable remembers which; the same one loading again, as
// it does each time the menus are made, is fine).

//go:embed loader.lua
var loaderScript string

const firstSlot, lastSlot = 11, 20

// req is a .req file for LevelPack: sections of a kind and names.
func req(sections ...[]string) string {
	var b strings.Builder
	b.WriteString("ucft\n{\n")
	for _, s := range sections {
		fmt.Fprintf(&b, "\tREQN\n\t{\n")
		for _, n := range s {
			fmt.Fprintf(&b, "\t\t%q\n", n)
		}
		b.WriteString("\t}\n")
	}
	b.WriteString("}\n")
	return b.String()
}

func section(kind string, names ...string) []string { return append([]string{kind}, names...) }

// script munges a script and packs it into out/<id>.lvl, and makes its loaders for every slot in out/slots. kind is "custom_gc" (menus) or
// "user_script" (matches).
func (j *job) script(id, title, kind, variable string) error {
	if err := j.write("data/scripts/"+id+".lua", j.code); err != nil {
		return err
	}
	if err := j.write("data/"+id+".req", req(section("script", id))); err != nil {
		return err
	}
	var names []string
	for n := firstSlot; n <= lastSlot; n++ {
		name := fmt.Sprintf("%s_%d", kind, n)
		names = append(names, name)
		text := strings.NewReplacer("@NAME@", name, "@TITLE@", title, "@DATA@", id, "@SCRIPT@", id, "@VAR@", variable).Replace(loaderScript)
		if err := j.write("stubs/scripts/"+name+".lua", text); err != nil {
			return err
		}
		if err := j.write("stubs/"+name+".req", req(section("script", name))); err != nil {
			return err
		}
	}
	if err := j.folders("munged", "out/slots"); err != nil {
		return err
	}
	pack := func(from, out string) func() error {
		return func() error {
			if err := j.Tools.Munge(j.path(from), "ScriptMunge.exe", `scripts\*.lua`, `..\munged`); err != nil {
				return err
			}
			return j.Tools.Pack(j.path(from), "*.req", `..\munged`, out)
		}
	}
	if err := all(pack("data", `..\out`), pack("stubs", `..\out\slots`)); err != nil {
		return err
	}
	for _, n := range names {
		if err := made(j.path("out/slots", n+".lvl")); err != nil {
			return err
		}
	}
	return made(j.path("out", id+".lvl"))
}
