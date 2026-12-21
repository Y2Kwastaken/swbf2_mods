package engine

import (
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
)

// Needs: things a component stands on. Some the pack brings (a component with `provides`), the 1.3 patch it does not.
const (
	NeedPatch13 = "patch13" // the unofficial 1.3 patch
	NeedBFX     = "bfx"     // Battlefront Extreme 2.2
	NeedDT2     = "dt2"     // Dark Times II
)

// Payload is what the pack carries: `payload.json` and the files it names, in the folder beside the program.
type Payload struct {
	Name       string      `json:"name"`
	Version    string      `json:"version"`
	Components []Component `json:"components"`

	Dir string `json:"-"` // where payload.json is
}

type Component struct {
	ID      string   `json:"id"`
	Title   string   `json:"title"`
	Version string   `json:"version"`
	About   string   `json:"about,omitempty"`
	Needs   []string `json:"needs,omitempty"`
	// Provides: the need this component satisfies (Battlefront Extreme provides "bfx"). Removing it removes what needs it.
	Provides string `json:"provides,omitempty"`
	Size     int64  `json:"size,omitempty"` // bytes on disk, for the page
	// Soft needs: it works without them, with less (Conversion Lite without BFX has its stock eras only).
	Wants []string `json:"wants,omitempty"`
	Items []Item   `json:"items"`
}

// Item kinds:
//
//	file    Src (in the payload) to Dest (under GameData). Marker: strings that say an installed copy is ours (a DLL another mod may use too).
//	tree    the folder Src to the folder Dest (an addon).
//	loader  one of the files of the folder SrcDir (`custom_gc_11.lvl`...), in the first free number of Kind (`custom_gc` or `user_script`)
//	        from 11 up, or the number that is ours already (Marker).
//	patch   the mission.lvl of addon Addon, replaced by Src when it is the original (OriginalSha) or ours (PatchedShas).
type Item struct {
	Kind   string   `json:"kind"`
	Src    string   `json:"src,omitempty"`
	Dest   string   `json:"dest,omitempty"`
	Marker []string `json:"marker,omitempty"`

	LoaderKind string `json:"loaderKind,omitempty"`
	SrcDir     string `json:"srcDir,omitempty"`

	Addon       string   `json:"addon,omitempty"`
	OriginalSha string   `json:"originalSha,omitempty"`
	PatchedShas []string `json:"patchedShas,omitempty"`
	PatchedSha  string   `json:"patchedSha,omitempty"`
}

func LoadPayload(dir string) (*Payload, error) {
	b, err := os.ReadFile(filepath.Join(dir, "payload.json"))
	if err != nil {
		return nil, err
	}
	var p Payload
	if err := json.Unmarshal(b, &p); err != nil {
		return nil, fmt.Errorf("payload.json: %w", err)
	}
	p.Dir = dir
	for _, c := range p.Components {
		for _, it := range c.Items {
			switch it.Kind {
			case "file", "tree", "loader", "patch":
			default:
				return nil, fmt.Errorf("payload.json: %s has an item of kind %q", c.ID, it.Kind)
			}
		}
	}
	return &p, nil
}

func (p *Payload) Component(id string) *Component {
	for i := range p.Components {
		if p.Components[i].ID == id {
			return &p.Components[i]
		}
	}
	return nil
}

func (p *Payload) src(rel string) string { return filepath.Join(p.Dir, filepath.FromSlash(rel)) }
