// Package bake gives a map of somebody else the look of one of the game's own: every surface once, the game's textures, and light worked out
// ahead and stored in the points of the models, as in the stock maps. A settings file (Look) says how.
//
//   - Surfaces of different objects in one plane flicker. All but one are cut away there, exactly (cover).
//   - What the blocks showed is drawn by new meshes, one for each area and texture. The blocks stay for bullets and feet, with nothing to see.
//   - Objects of the game's own maps can be put in, and others taken out (props.go).
package bake

import (
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"slices"
	"strings"

	"bf2/internal/lvl"
)

// Look is a settings file. Places are in meters, light and colors from 0 to 1: a surface at 0.5 is half as bright as its texture.
type Look struct {
	About    any              // for the reader
	Bake     []string         // the classes whose surfaces are baked, as the starts of their names. None: the map keeps its models and gets only Units and Terrain
	Clear    bool             // what one can see through is not baked but stays as it is
	Textures map[string]Paint // by the texture in the map
	Street   Street
	Terrain  Terrain
	Add      []string          // textures that the map names and does not have, for From
	Swap     map[string]string // textures of the map that get the picture of another one
	Fog      v3                // its color, up to 255. None: as it is
	From     []string          // the game's files that these textures are in
	Props    Props
	Remove   []Remove
	Place    []Place
	Move     map[string]v3          // objects of the map that stand in the wrong place, by name: how many meters along x, y and z
	Fine     []string               // objects whose tops may cut through others' (see walked): looked at, and it cannot be seen
	Sun      struct{ To, Color v3 } // where it shines to
	Sky      v3                     // light from straight above
	Horizon  v3
	Ground   v3 // light from below, and off what is around
	Lamps    Lamps
	Units    struct{ Sun, Above, Below v3 } // the light on soldiers and all else that is not baked. Above and Below up to 255
	Pieces   Pieces

	lamps    []v3
	glowers_ []glower
}

// Paint is what a texture of the map becomes.
type Paint struct {
	Wall, Floor string     // Floor: on what is flat, if it differs
	Size        [2]float64 // of one tile, in meters
	FloorSize   [2]float64
	Far         bool // scenery that nobody gets near
	// Keep: the picture lies as in the map, only light is added. Wall is then another picture for it, or nothing.
	Keep bool
	// Leave: these surfaces are not baked.
	Leave bool
	// Glow: a sign or a lamp. It is as bright as its picture, and lights what is around in the colors that it shows, this strongly.
	Glow float64
}

// Street is what the terrain becomes within Pieces.Zone, if it is flat: a floor with baked light. Units is how much light soldiers get above it, from 0 to 1.
type Street struct {
	Paint
	Units float64
}

// Terrain changes a terrain that stays as it is otherwise. Its light is stored in its points.
type Terrain struct {
	Detail   string            // the fine texture over all of it
	Textures map[string]string // other textures for its own
	Least    float64           // the darkest that a point gets, from 0 to 1: what is stored goes from there to 1
	Gray     float64           // how much of the color in the light goes: 1 is all
}

// Props are classes of one of the game's files that the map gets, with all that they are made of. What the map has under the same names goes: some maps bring worse
// copies of the game's own things. Pictures are other pictures for their textures, by name, beside the settings. Apart moves the surfaces with a texture that many
// meters the way they face, such as both sides of a banner away from its pole.
type Props struct {
	From     string
	Classes  []string
	Pictures map[string]string
	Apart    map[string]float64
}

// Remove takes out the objects near a place whose class has one of these words in its name.
type Remove struct {
	At      [2]float64 // x, z
	Reach   float64
	Classes []string
}

// Place is a new object.
type Place struct {
	Class string
	At    v3
	Turn  float64 // degrees
}

// Lamps are the objects of one class that shine.
type Lamps struct {
	Class  string
	Height float64
	Color  v3
	Reach  float64
}

// Pieces says how finely surfaces are cut, for light that changes: down to Near within Zone (x, z, x, z), Else outside and Far for scenery, and only where the
// light changes by more than Change.
type Pieces struct {
	Zone                    [4]float64
	Near, Else, Far, Change float64
}

// Read reads a settings file.
func Read(path string) (*Look, error) {
	b, err := os.ReadFile(path)
	if err != nil {
		return nil, err
	}
	l := &Look{}
	d := json.NewDecoder(strings.NewReader(string(b)))
	d.DisallowUnknownFields()
	if err := d.Decode(l); err != nil {
		return nil, fmt.Errorf("%s: %w", path, err)
	}
	if p := l.Pieces; len(l.Bake) > 0 && (p.Near <= 0 || p.Else <= 0 || p.Far <= 0 || p.Change <= 0) {
		return nil, fmt.Errorf("%s: Pieces needs Near, Else, Far and Change", path)
	}
	if len(l.Bake) == 0 && (l.Units.Above == v3{} || l.Sun.To == v3{}) {
		return nil, fmt.Errorf("%s: without Bake it needs Units and where the Sun shines to, or all is black", path)
	}
	for n, p := range l.Textures {
		if !p.Keep && !p.Leave && (p.Wall == "" || p.Size[0] <= 0 || p.Size[1] <= 0) {
			return nil, fmt.Errorf("%s: %s needs a Wall and a Size", path, n)
		}
	}
	if l.Street.Wall != "" && (l.Street.Size[0] <= 0 || l.Street.Size[1] <= 0) {
		return nil, fmt.Errorf("%s: Street needs a Size", path)
	}
	for _, p := range l.Place {
		if p.Class == l.Lamps.Class {
			l.lamps = append(l.lamps, p.At.add(v3{0, l.Lamps.Height, 0}))
		}
	}
	return l, nil
}

// Files are what Map reads besides the map: files of the game (in its _lvl_pc) and pictures.
func (l *Look) Files(game, folder string) (out []string) {
	for _, f := range append(slices.Clone(l.From), l.Props.From) {
		if f != "" {
			out = append(out, filepath.Join(game, filepath.FromSlash(f)))
		}
	}
	for _, p := range l.Props.Pictures {
		out = append(out, filepath.Join(folder, p))
	}
	slices.Sort(out)
	return slices.Compact(out)
}

// Map is a map file with this look. game is the game's _lvl_pc, folder the one with the pictures.
func (l *Look) Map(file []byte, game, folder string) ([]byte, error) {
	top, err := lvl.File(file)
	if err != nil {
		return nil, err
	}
	if !slices.ContainsFunc(top, func(c lvl.Chunk) bool { return c.Tag == "wrld" }) {
		return nil, fmt.Errorf("no world outside of its layers")
	}
	extra, err := l.textures(top, game)
	if err != nil {
		return nil, err
	}
	props, err := l.props(game, folder)
	if err != nil {
		return nil, err
	}
	top = instead(top, props)
	extra = append(extra, props...)
	for i, c := range top {
		switch c.Tag {
		case "wrld":
			if top[i].Body, err = l.furnish(c.Body); err != nil {
				return nil, err
			}
		case "lght":
			top[i].Body = l.relight(c.Body)
		case "sky_":
			top[i].Body = l.haze(c.Body)
		case "tern":
			if top[i].Body, err = l.Terrain.change(c.Body); err != nil {
				return nil, err
			}
		}
	}
	// (the world comes after what it is made of)
	at := slices.IndexFunc(top, func(c lvl.Chunk) bool { return c.Tag == "wrld" })
	top = slices.Insert(top, at, extra...)
	at += len(extra)
	if err := l.swap(top); err != nil {
		return nil, err
	}
	if len(l.Bake) == 0 {
		var out []byte
		for _, c := range top {
			out = append(out, lvl.Make(c.Tag, c.Body)...)
		}
		return lvl.Make("ucfb", out), nil
	}

	tris, hollow, err := l.surfaces(top)
	if err != nil {
		return nil, err
	}
	if err := l.walked(top[at].Body, tris); err != nil {
		return nil, err
	}
	if l.Street.Wall != "" {
		l.Textures[street] = l.Street.Paint
		for i, c := range top {
			if c.Tag == "tern" {
				ground := 1 // (after the last object)
				for _, p := range kids(top[at].Body) {
					if p.Tag == "inst" {
						ground++
					}
				}
				var more []tri
				if top[i].Body, more, err = l.terrain(c.Body, ground); err != nil {
					return nil, err
				}
				tris = append(tris, more...)
			}
		}
	}
	pictures, err := l.pictures(top)
	if err != nil {
		return nil, err
	}
	l.glowers_ = l.glowers(tris, pictures)
	cover(tris)
	models, objects := l.meshes(l.pieces(tris, pictures))
	var out []byte
	for i, c := range top {
		if c.Tag == "modl" && hollow[strings.TrimSuffix(name(c.Body, "NAME"), "lowd")] {
			c.Body = empty(c.Body, l.leaves)
		}
		if i == at {
			out = append(out, models...)
			c.Body = withObjects(c.Body, objects)
		}
		out = append(out, lvl.Make(c.Tag, c.Body)...)
	}
	return lvl.Make("ucfb", out), nil
}

// name is a name in a chunk, in lower case.
func name(b []byte, tag string) string { return strings.ToLower(lvl.Text(lvl.Get(b, tag))) }

// kids are the chunks in a body, as far as it has any.
func kids(b []byte) []lvl.Chunk { return lvl.Whole(b) }

// withObjects adds objects to a world, after its last one.
func withObjects(world, objects []byte) (out []byte) {
	parts := kids(world)
	last := -1
	for i, p := range parts {
		if p.Tag == "inst" {
			last = i
		}
	}
	for i, p := range parts {
		out = append(out, lvl.Make(p.Tag, p.Body)...)
		if i == last {
			out = append(out, objects...)
		}
	}
	return out
}
