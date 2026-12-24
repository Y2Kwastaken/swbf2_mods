package assets

import (
	"bytes"
	"math"
	"slices"
	"strings"

	"bf2/internal/lvl"
)

// Two floor plates that overlap at the same height flicker: the graphics card cannot tell which one is in front. floorGap is the
// height between them that ends it, in meters: too little to see or to trip over.
const floorGap = 0.015

type box struct{ lo, hi [3]float64 }

// plate is the flat top of an object: its height and its corners from above, in order around it.
type plate struct {
	name    string
	top     float64
	corners [4][2]float64
}

func float(b []byte, at int) float64 { return float64(math.Float32frombits(lvl.U32(b, at))) }

// apart says how far to move each object of these classes (the starts of their names) up or down, so that no two flat tops that overlap are
// at the same height. The largest plates stay where they are.
func apart(top []lvl.Chunk, kinds []string) map[string]float64 {
	if len(kinds) == 0 {
		return nil
	}
	boxes, models := map[string]box{}, map[string]string{} // by model, and the model of each class
	var infos [][]byte
	lvl.Walk(top, func(c lvl.Chunk) {
		switch c.Tag {
		case "modl":
			if n := strings.ToLower(lvl.Text(lvl.Get(c.Body, "NAME"))); boxes[n] == (box{}) {
				boxes[n] = bounds(c.Body)
			}
		case "entc":
			n := strings.ToLower(lvl.Text(lvl.Get(c.Body, "TYPE")))
			for _, p := range lvl.Whole(c.Body) {
				if p.Tag == "PROP" && lvl.U32(p.Body, 0) == lvl.FNV("GeometryName") {
					models[n] = strings.ToLower(lvl.Text(p.Body[4:]))
				}
			}
		case "wrld":
			for _, p := range lvl.Whole(c.Body) {
				if p.Tag == "inst" {
					infos = append(infos, lvl.Get(p.Body, "INFO"))
				}
			}
		}
	})
	var plates []plate
	for _, info := range infos {
		kind := strings.ToLower(lvl.Text(lvl.Get(info, "TYPE")))
		at := lvl.Get(info, "XFRM")
		if len(at) < 48 || !slices.ContainsFunc(kinds, func(k string) bool { return strings.HasPrefix(kind, strings.ToLower(k)) }) {
			continue
		}
		model := models[kind]
		if model == "" {
			model = kind
		}
		b, ok := boxes[model]
		if !ok {
			continue
		}
		if p, ok := flatTop(b, at); ok {
			p.name = lvl.Text(lvl.Get(info, "NAME"))
			plates = append(plates, p)
		}
	}
	slices.SortStableFunc(plates, func(a, b plate) int {
		switch x, y := a.area(), b.area(); {
		case x > y:
			return -1
		case x < y:
			return 1
		}
		return 0
	})
	moves := map[string]float64{}
	for i := range plates {
		p := &plates[i]
		var near []float64
		ways := []float64{0}
		for _, q := range plates[:i] {
			if math.Abs(q.top-p.top) < 0.5 && p.over(q) {
				near = append(near, q.top)
				ways = append(ways, q.top-p.top+floorGap, q.top-p.top-floorGap)
			}
		}
		slices.SortStableFunc(ways, func(a, b float64) int {
			return int(math.Copysign(1, math.Abs(a)-math.Abs(b)))
		})
		for _, w := range ways {
			if !slices.ContainsFunc(near, func(h float64) bool { return math.Abs(p.top+w-h) < floorGap-1e-6 }) {
				p.top += w
				if w != 0 {
					moves[p.name] = w
				}
				break
			}
		}
	}
	return moves
}

// bounds is the box around the points of a model.
func bounds(model []byte) box {
	b := box{[3]float64{1e9, 1e9, 1e9}, [3]float64{-1e9, -1e9, -1e9}}
	for _, s := range lvl.Whole(model) {
		if s.Tag != "segm" {
			continue
		}
		for _, v := range lvl.Whole(s.Body) {
			if v.Tag != "VBUF" || len(v.Body) < 12 || lvl.U32(v.Body, 8)&0xf000 != 0 { // (those are packed copies of the same points)
				continue
			}
			size := int(lvl.U32(v.Body, 4))
			for i := range int(lvl.U32(v.Body, 0)) {
				for k := range 3 {
					x := float(v.Body, 12+i*size+4*k)
					b.lo[k], b.hi[k] = min(b.lo[k], x), max(b.hi[k], x)
				}
			}
		}
	}
	return b
}

// flatTop is the top side of a box at a place (a matrix of 3 rows, then the position), if it is level.
func flatTop(b box, at []byte) (plate, bool) {
	var points [][3]float64
	for i := range 8 {
		c := b.lo
		for k := range 3 {
			if i>>k&1 == 1 {
				c[k] = b.hi[k]
			}
		}
		var p [3]float64
		for k := range 3 {
			p[k] = float(at, 36+4*k)
			for r := range 3 {
				p[k] += c[r] * float(at, 12*r+4*k)
			}
		}
		points = append(points, p)
	}
	p := plate{top: math.Inf(-1)}
	for _, q := range points {
		p.top = max(p.top, q[1])
	}
	n := 0
	for _, q := range points {
		if p.top-q[1] < 0.05 {
			if n < 4 {
				p.corners[n] = [2]float64{q[0], q[2]}
			}
			n++
		}
	}
	p.corners[2], p.corners[3] = p.corners[3], p.corners[2]
	return p, n == 4
}

func (p plate) area() float64 {
	a, b, d := p.corners[0], p.corners[1], p.corners[3]
	return math.Abs((b[0]-a[0])*(d[1]-a[1]) - (b[1]-a[1])*(d[0]-a[0]))
}

// over says whether two plates share more than their edges, seen from above.
func (p plate) over(q plate) bool {
	for _, c := range [][4][2]float64{p.corners, q.corners} {
		for i := range 2 {
			x, y := c[i+1][1]-c[i][1], c[i][0]-c[i+1][0]
			l := math.Hypot(x, y)
			if l < 1e-6 {
				return false
			}
			along := func(corners [4][2]float64) (lo, hi float64) {
				lo, hi = math.Inf(1), math.Inf(-1)
				for _, k := range corners {
					d := (k[0]*x + k[1]*y) / l
					lo, hi = min(lo, d), max(hi, d)
				}
				return
			}
			a, b := along(p.corners)
			d, e := along(q.corners)
			if min(b, e)-max(a, d) < 0.02 {
				return false
			}
		}
	}
	return true
}

// moved is the body of a wrld chunk with these objects moved up or down.
func moved(body []byte, moves map[string]float64) ([]byte, error) {
	body = bytes.Clone(body) // (the chunks below are parts of it)
	parts, err := lvl.Chunks(body)
	if err != nil {
		return nil, err
	}
	for _, p := range parts {
		if p.Tag != "inst" {
			continue
		}
		info := lvl.Get(p.Body, "INFO")
		at := lvl.Get(info, "XFRM")
		if m := moves[lvl.Text(lvl.Get(info, "NAME"))]; m != 0 && len(at) >= 48 {
			copy(at[40:], lvl.Num(math.Float32bits(float32(float(at, 40)+m))))
		}
	}
	return body, nil
}
