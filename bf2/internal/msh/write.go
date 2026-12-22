package msh

import (
	"math"

	"bf2/internal/lvl"
)

// A .msh is the source form that the Mod Tools munge: chunks again, but the size of one counts its padding too. (The munger goes on reading
// right after `size` bytes, and silently loses the mesh when that is not a multiple of 4: an odd number of triangles, say.)
func piece(tag string, body ...[]byte) []byte {
	var all []byte
	for _, b := range body {
		all = append(all, b...)
	}
	return lvl.Make(tag, append(all, make([]byte, -len(all)&3)...))
}

// text is a name: it ends in a zero.
func text(s string) []byte {
	var b []byte
	for _, r := range s { // (Latin-1)
		b = append(b, byte(r))
	}
	b = append(b, 0)
	return append(b, make([]byte, -len(b)&3)...)
}

func ints(v ...int) (b []byte) {
	for _, x := range v {
		b = append(b, lvl.Num(uint32(x))...)
	}
	return b
}

func shorts(v ...int) (b []byte) {
	for _, x := range v {
		b = append(b, byte(x), byte(x>>8))
	}
	return b
}

func floats(v ...float64) (b []byte) {
	for _, x := range v {
		b = append(b, lvl.Num(math.Float32bits(float32(x)))...)
	}
	return b
}

// list is a chunk with a count and its items.
func list[T any](tag string, items []T, bytes func(T) []byte) []byte {
	b := ints(len(items))
	for _, x := range items {
		b = append(b, bytes(x)...)
	}
	return piece(tag, b)
}

// --- places

type vec = [3]float64
type mat = [3][3]float64

func add(a, b vec) vec { return vec{a[0] + b[0], a[1] + b[1], a[2] + b[2]} }
func sub(a, b vec) vec { return vec{a[0] - b[0], a[1] - b[1], a[2] - b[2]} }
func cross(a, b vec) vec {
	return vec{a[1]*b[2] - a[2]*b[1], a[2]*b[0] - a[0]*b[2], a[0]*b[1] - a[1]*b[0]}
}
func length(a vec) float64 { return math.Sqrt(a[0]*a[0] + a[1]*a[1] + a[2]*a[2]) }

// turn is a row vector times a matrix.
func turn(p vec, r mat) (out vec) {
	for j := 0; j < 3; j++ {
		out[j] = p[0]*r[0][j] + p[1]*r[1][j] + p[2]*r[2][j]
	}
	return out
}

func times(a, b mat) mat { return mat{turn(a[0], b), turn(a[1], b), turn(a[2], b)} }

// place is where a bone is in the model's space.
type place struct {
	rot mat
	pos vec
}

func (p place) of(q vec) vec { return add(turn(q, p.rot), p.pos) }

// ordered is the bones with every parent before its children: the munger loses children that come first, and a skeleton lists them in the
// game's own order.
func ordered(bones []Bone) []Bone {
	by := map[string]Bone{}
	for _, b := range bones {
		by[b.Name] = b
	}
	var out []Bone
	seen := map[string]bool{}
	var put func(b Bone)
	put = func(b Bone) {
		if seen[b.Name] {
			return
		}
		seen[b.Name] = true
		if b.Parent != "" {
			put(by[b.Parent])
		}
		out = append(out, b)
	}
	for _, b := range bones {
		put(b)
	}
	return out
}

func places(bones []Bone) map[string]place {
	out := map[string]place{}
	for _, b := range ordered(bones) {
		p := place{b.Rot, b.Pos}
		if up, ok := out[b.Parent]; ok && b.Parent != "" {
			p = place{times(b.Rot, up.rot), add(turn(b.Pos, up.rot), up.pos)}
		}
		out[b.Name] = p
	}
	return out
}

// Quat is a rotation as x, y, z, w.
type Quat = [4]float64

// quaternion of a rotation that is given as rows (the transpose of the usual form).
func quaternion(r mat) Quat {
	m := func(i, j int) float64 { return r[j][i] }
	switch tr := m(0, 0) + m(1, 1) + m(2, 2); {
	case tr > 0:
		s := math.Sqrt(tr+1) * 2
		return Quat{(m(2, 1) - m(1, 2)) / s, (m(0, 2) - m(2, 0)) / s, (m(1, 0) - m(0, 1)) / s, s / 4}
	case m(0, 0) > m(1, 1) && m(0, 0) > m(2, 2):
		s := math.Sqrt(1+m(0, 0)-m(1, 1)-m(2, 2)) * 2
		return Quat{s / 4, (m(0, 1) + m(1, 0)) / s, (m(0, 2) + m(2, 0)) / s, (m(2, 1) - m(1, 2)) / s}
	case m(1, 1) > m(2, 2):
		s := math.Sqrt(1+m(1, 1)-m(0, 0)-m(2, 2)) * 2
		return Quat{(m(0, 1) + m(1, 0)) / s, s / 4, (m(1, 2) + m(2, 1)) / s, (m(0, 2) - m(2, 0)) / s}
	default:
		s := math.Sqrt(1+m(2, 2)-m(0, 0)-m(1, 1)) * 2
		return Quat{(m(0, 2) + m(2, 0)) / s, (m(1, 2) + m(2, 1)) / s, s / 4, (m(1, 0) - m(0, 1)) / s}
	}
}

// matrix is the other way round.
func matrix(q Quat) mat {
	x, y, z, w := q[0], q[1], q[2], q[3]
	return mat{{1 - 2*(y*y+z*z), 2 * (x*y + z*w), 2 * (x*z - y*w)}, {2 * (x*y - z*w), 1 - 2*(x*x+z*z), 2 * (y*z + x*w)},
		{2 * (x*z + y*w), 2 * (y*z - x*w), 1 - 2*(x*x+y*y)}}
}

// box is a BBOX around points: rotation, center, half sizes, radius.
func box(points []vec) []byte {
	lo, hi := points[0], points[0]
	for _, p := range points {
		for k := range p {
			lo[k], hi[k] = min(lo[k], p[k]), max(hi[k], p[k])
		}
	}
	var c, h vec
	for k := range c {
		c[k], h[k] = (lo[k]+hi[k])/2, (hi[k]-lo[k])/2
	}
	return piece("BBOX", floats(0, 0, 0, 1), floats(c[:]...), floats(h[:]...), floats(length(h)))
}

// --- the parts of a .msh

const (
	kindNode  = 0
	kindSkin  = 1
	kindPiece = 4
)

// node is the start of a MODL: its kind, its number (from 1), its name and its parent's.
func node(kind, number int, name, parent string) []byte {
	b := append(piece("MTYP", ints(kind)), piece("MNDX", ints(number))...)
	b = append(b, piece("NAME", text(name))...)
	if parent != "" {
		b = append(b, piece("PRNT", text(parent))...)
	}
	return b
}

func transform(q Quat, pos vec) []byte {
	return piece("TRAN", floats(1, 1, 1), floats(q[:]...), floats(pos[:]...))
}

var (
	still   = transform(Quat{0, 0, 0, 1}, vec{})
	notSeen = piece("FLGS", ints(1)) // bones, hardpoints and shadows are not drawn
)

func scene(name string, last int, fps float64, box []byte) []byte {
	return piece("SINF", piece("NAME", text(name)), piece("FRAM", ints(0, last), floats(fps)), box)
}

func boneNumbers(bones []Bone) []byte {
	return list("BLN2", bones, func(b Bone) []byte { return append(lvl.Num(CRC(b.Name)), ints(0)...) })
}
