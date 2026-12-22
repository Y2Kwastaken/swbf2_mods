// Package hud makes smaller copies of the game's one-player HUD. Each corner panel shrinks toward its own corner (weapon and health bottom
// left, minimap, objectives and timers top right, team scores top center). Text keeps its size, only where it sits moves. The crosshair,
// lock-on and center messages are left alone.
//
// The HUD is a `hud_` chunk with a NAME, then DATA and SCOP chunks. A DATA body is the number of a name, how many values, the values
// (4 bytes each), then a table of texts; a SCOP holds the children of the DATA before it.
package hud

import (
	"bytes"
	"errors"
	"math"

	"bf2/internal/lvl"
)

// point is a place on the screen: 0 to 1, from the top left.
type point struct{ x, y float64 }

var bottomLeft, topRight, topCenter = point{0, 1}, point{1, 0}, point{0.5, 0}

// panels are the elements that shrink, and toward which corner.
var panels = map[string]point{
	"player1weaponinformation": bottomLeft, "player1energybar": bottomLeft, "player1jetpackbar": bottomLeft,
	"player1healthbar": bottomLeft, "player1vehiclehealthbar": bottomLeft, "player1herobar": bottomLeft,
	"player1vehicleseatinggroup": bottomLeft,
	"player1map":                 topRight, "player1objectives": topRight,
	"VictoryTimerGroup": topRight, "DefeatTimerGroup": topRight, "player1flags": topRight,
	"player1spaceassaultgroup": topRight,
	"player1teams":             topCenter,
}

// backdrops are the two blue panels: behind the weapons, and the score banner.
var backdrops = map[string]bool{"player1weapon1backdrop": true, "player1weapon2backdrop": true}

var (
	fileInfo      = lvl.FNV("FileInfo")
	model3D       = lvl.FNV("Model3D")
	position      = lvl.FNV("Position")
	positionSmall = lvl.FNV("PositionSmall")
	positionSpawn = lvl.FNV("PositionSpawn")
	scale         = lvl.FNV("Scale")
	bitmapRect    = lvl.FNV("BitmapRect")
	rect          = lvl.FNV("Rect")
)

// node is a chunk; a SCOP has kids in place of a body.
type node struct {
	tag  string
	body []byte
	kids []*node
}

func parse(b []byte) ([]*node, error) {
	chunks, err := lvl.Chunks(b)
	if err != nil {
		return nil, err
	}
	var out []*node
	for _, c := range chunks {
		n := &node{tag: c.Tag, body: c.Body}
		if n.group() {
			if n.kids, err = parse(c.Body); err != nil {
				return nil, err
			}
		}
		out = append(out, n)
	}
	return out, nil
}

func (n *node) group() bool { return n.tag == "SCOP" || n.tag == "hud_" }

func dump(nodes []*node) []byte {
	var out []byte
	for _, n := range nodes {
		b := n.body
		if n.group() {
			b = dump(n.kids)
		}
		out = append(out, lvl.Make(n.tag, b)...)
	}
	return out
}

// is says whether the node is a DATA of this name.
func (n *node) is(name ...uint32) bool {
	if n.tag != "DATA" {
		return false
	}
	for _, x := range name {
		if lvl.U32(n.body, 0) == x {
			return true
		}
	}
	return false
}

// text is the first text of a DATA.
func (n *node) text() string {
	at := 5 + 4*int(n.body[4]) + 4
	if at > len(n.body) {
		return ""
	}
	return lvl.Text(n.body[at:])
}

func (n *node) get(i int) float64 {
	return float64(math.Float32frombits(lvl.U32(n.body, 5+4*i)))
}

func (n *node) set(i int, v float64) {
	n.body = bytes.Clone(n.body)
	copy(n.body[5+4*i:], lvl.Num(math.Float32bits(float32(v))))
}

func (n *node) point() point     { return point{n.get(0), n.get(1)} }
func (n *node) setPoint(p point) { n.set(0, p.x); n.set(1, p.y) }

// scale makes the first values smaller.
func (n *node) scale(values int, k float64) {
	for i := 0; i < values; i++ {
		n.set(i, n.get(i)*k)
	}
}

// toward moves a place toward an anchor.
func (n *node) toward(a point, k float64) {
	p := n.point()
	n.setPoint(point{a.x + (p.x-a.x)*k, a.y + (p.y-a.y)*k})
}

// shrinkParts makes properties and parts smaller: sizes always, the offsets of these nodes only if positions; parts inside parts get
// everything.
func shrinkParts(nodes []*node, k float64, positions bool) {
	for _, n := range nodes {
		switch {
		case n.is(position) && positions:
			n.scale(2, k)
		case n.is(scale):
			n.scale(3, k)
		case n.is(bitmapRect, rect):
			n.scale(2, k)
		}
		shrinkParts(n.kids, k, true)
	}
}

// firstPosition is the first Position inside these parts, depth first.
func firstPosition(nodes []*node) *node {
	for _, n := range nodes {
		if n.tag != "SCOP" {
			continue
		}
		for _, x := range n.kids {
			if x.is(position) {
				return x
			}
		}
		if f := firstPosition(n.kids); f != nil {
			return f
		}
	}
	return nil
}

func nearest(v float64) float64 {
	switch {
	case v < 0.33:
		return 0
	case v > 0.67:
		return 1
	}
	return 0.5
}

func shrinkPanel(props []*node, anchor point, k float64) {
	var place *node
	var old, now point
	ownScale := false
	for _, n := range props {
		if n.is(position) && place == nil {
			place, old = n, n.point()
		}
		ownScale = ownScale || n.is(scale)
	}
	for _, n := range props {
		switch {
		case n.is(position, positionSmall, positionSpawn):
			n.toward(anchor, k)
		case n.is(scale):
			n.scale(3, k)
		case n.is(rect):
			n.scale(2, k)
		}
	}
	if ownScale {
		return // (its own Scale already shrinks what is inside)
	}
	if place != nil {
		now = place.point()
	}
	// Parts shrink toward the panel's corner, except a 3D model drawn far from it, which shrinks toward the edge of the screen nearest to it
	// (the weapon panel also draws the score banner at the top center).
	for i, n := range props {
		if n.tag != "DATA" || i+1 >= len(props) || props[i+1].tag != "SCOP" {
			continue
		}
		kids := props[i+1].kids
		for _, p := range kids {
			if !p.is(position) {
				continue
			}
			off := p.point()
			at := point{old.x + off.x, old.y + off.y}
			// (judge the edge by where it is drawn: a holder can sit mid-screen with what it holds offset back to a corner)
			drawn := at
			if deeper := firstPosition(kids); deeper != nil {
				drawn = point{at.x + deeper.get(0), at.y + deeper.get(1)}
			}
			far := math.Abs(drawn.x-anchor.x) > 0.5 || math.Abs(drawn.y-anchor.y) > 0.5
			if n.is(model3D) && p.text() == "Viewport" && far {
				edge := point{nearest(drawn.x), nearest(drawn.y)}
				p.setPoint(point{edge.x + (at.x-edge.x)*k - now.x, edge.y + (at.y-edge.y)*k - now.y})
			} else {
				p.scale(2, k) // (= toward the panel's corner)
			}
			break
		}
		shrinkParts(kids, k, false)
	}
}

// dropBackdrops takes out the blue panels: each a Model3D and the SCOP after it.
func dropBackdrops(nodes []*node, gone *int) []*node {
	var out []*node
	for i := 0; i < len(nodes); i++ {
		n := nodes[i]
		if n.is(model3D) && backdrops[n.text()] && i+1 < len(nodes) && nodes[i+1].tag == "SCOP" {
			*gone++
			i++
			continue
		}
		n.kids = dropBackdrops(n.kids, gone)
		out = append(out, n)
	}
	return out
}

// Shrink makes a .lvl with the one-player HUD at this size, in percent, with or without the two blue panels. source is a .lvl that has the
// HUD ("1playerhud").
func Shrink(source []byte, percent int, blue bool) ([]byte, error) {
	top, err := lvl.File(source)
	if err != nil {
		return nil, err
	}
	for _, c := range top {
		if c.Tag != "hud_" {
			continue
		}
		kids, err := parse(c.Body)
		if err != nil {
			return nil, err
		}
		for _, n := range kids {
			if n.is(fileInfo) && n.text() == "1playerhud" {
				return shrink(kids, percent, blue)
			}
		}
	}
	return nil, errors.New("the file has no 1playerhud")
}

func shrink(kids []*node, percent int, blue bool) ([]byte, error) {
	if percent != 100 {
		done := 0
		for i, n := range kids {
			if n.tag != "DATA" || i+1 >= len(kids) || kids[i+1].tag != "SCOP" {
				continue
			}
			if anchor, ok := panels[n.text()]; ok {
				shrinkPanel(kids[i+1].kids, anchor, float64(percent)/100)
				done++
			}
		}
		if done < len(panels) {
			return nil, errors.New("panels were not found in the HUD")
		}
	}
	if !blue {
		gone := 0
		if kids = dropBackdrops(kids, &gone); gone != len(backdrops) {
			return nil, errors.New("the blue panels were not found in the HUD")
		}
	}
	return lvl.Make("ucfb", lvl.Make("hud_", dump(kids))), nil
}
