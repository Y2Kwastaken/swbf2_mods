package release

import (
	"errors"
	"fmt"
	"os"

	"bf2/internal/install"
)

// Local puts built mods into the game on this PC, or takes them out, by the same rules as the installers.
func Local(verb string, names []string) error {
	r, err := findRepo()
	if err != nil {
		return err
	}
	game := r.Setting("SWBF2_GAMEDATA")
	if game == "" {
		return errors.New("set SWBF2_GAMEDATA in build.local to the game's GameData folder")
	}
	if install.GameRunning() {
		return errors.New("the game is running: close it first")
	}
	var p *install.Payload
	var ids []string
	if len(names) == 1 && names[0] == "all" {
		if p, err = r.stagePack(); err != nil {
			return err
		}
	} else if p, err = r.stageSome(names); err != nil {
		return err
	}
	for _, c := range p.Components {
		ids = append(ids, c.ID)
	}
	plan, err := install.Apply(install.Game{Root: game}, p, install.Options{Mode: install.Mode(verb), Components: ids})
	if err != nil {
		return err
	}
	for _, w := range plan.Warnings {
		fmt.Println("Note:", w)
	}
	for _, c := range p.Components {
		fmt.Printf("== %sed %s %s\n", verb, c.Title, c.Version)
	}
	return nil
}

// stageSome gathers a few mods (short names or folders) into a payload of their own.
func (r Repo) stageSome(names []string) (*install.Payload, error) {
	dir := r.build("some")
	if err := os.RemoveAll(dir); err != nil {
		return nil, err
	}
	p := &install.Payload{Name: "Battlefront II mods", Kind: install.KindSingle, Dir: dir}
	for _, n := range names {
		m, err := r.Find(n)
		if err != nil {
			return nil, err
		}
		c, err := r.stage(m, dir)
		if err != nil {
			return nil, err
		}
		p.Components = append(p.Components, c)
	}
	if err := r.knowBFX(p); err != nil {
		return nil, err
	}
	return p, writePayload(p)
}

// knowBFX: how to tell Battlefront Extreme's own mission.lvl from one we patched, for a payload that does not have the whole pack.
func (r Repo) knowBFX(p *install.Payload) error {
	past, err := r.past()
	if err != nil {
		return err
	}
	if bfxPatch(p) != nil {
		knowOlderPatches(p, past)
		return nil
	}
	p.BFX, err = r.bfx(past)
	return err
}
