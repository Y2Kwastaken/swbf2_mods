package msh

import (
	"errors"
	"fmt"
	"math"
	"slices"

	"bf2/internal/lvl"
)

// Model is a compiled model (a `modl` chunk of a side file, as the munger makes it for the PC). A segment (`segm`) is one draw call: a
// material, a triangle strip, and two copies of the vertices. The one read here holds floats; the other is packed for other platforms.
type Model struct {
	Name     string
	segments []segment
	shadows  []shadow
}

type segment struct {
	material       []byte // flags, two colors, the rest
	texture, other string // the picture, and the name of a material that the game can put another picture in
	mirror         string // the picture of what is around, on a shiny one
	strip          []int
	vertices       []vertex
	colored        bool
	skin           []byte // for each vertex the bone that it belongs to (a number in bones); nil: not skinned
	bones          []byte // numbers in the skeleton
	bone           string // what an unskinned segment sits on
}

type vertex struct {
	pos, normal vec
	color       []byte
	uv          [2]float64
}

// shadow is the simple mesh that throws the shadow.
type shadow struct {
	bones  []byte
	bone   string // what one without a skin sits on
	points []vec  // in their bone's space
	skin   []byte
	faces  [][]int
}

func vector(b []byte, at int) vec { return vec{float(b, at), float(b, at+4), float(b, at+8)} }

func short(b []byte, at int) int { return int(b[at]) | int(b[at+1])<<8 }

// ReadModel reads the body of a modl chunk.
func ReadModel(body []byte) (m *Model, err error) {
	defer func() {
		if r := recover(); r != nil { // (an index past the end)
			m, err = nil, fmt.Errorf("the model is damaged: %v", r)
		}
	}()
	m = &Model{}
	for _, c := range lvl.Whole(body) {
		switch c.Tag {
		case "NAME":
			m.Name = lvl.Text(c.Body)
		case "segm":
			s, err := readSegment(c.Body)
			if err != nil {
				return nil, err
			}
			m.segments = append(m.segments, s)
		case "shdw":
			m.shadows = append(m.shadows, readShadow(c.Body))
		}
	}
	return m, nil
}

func readSegment(body []byte) (s segment, err error) {
	for _, c := range lvl.Whole(body) {
		b := c.Body
		switch c.Tag {
		case "MTRL":
			s.material = b
		case "MNAM":
			s.other = lvl.Text(b)
		case "TNAM":
			if s.texture == "" {
				s.texture = lvl.Text(b[4:])
			}
			if lvl.U32(b, 0) == 3 {
				s.mirror = lvl.Text(b[4:])
			}
		case "IBUF":
			for i := 0; i < int(lvl.U32(b, 0)); i++ {
				s.strip = append(s.strip, short(b, 4+2*i))
			}
		case "VBUF":
			if s.vertices == nil && lvl.U32(b, 8)&0xF000 == 0 {
				if err := s.readVertices(b); err != nil {
					return s, err
				}
			}
		case "SKIN":
			s.skin = b[8 : 8+lvl.U32(b, 0)]
		case "BMAP":
			s.bones = b[4 : 4+lvl.U32(b, 0)]
		case "BNAM":
			s.bone = lvl.Text(b)
		}
	}
	return s, nil
}

// what a vertex has, in this order
const (
	hasPosition = 0x002 // 3 floats
	hasBones    = 0x004 // 4 bytes
	hasNormal   = 0x020 // 3 floats
	hasTangents = 0x040 // 6 floats, made by the munger for -bump
	hasColor    = 0x080 // 4 bytes, BGRA
	hasTexture  = 0x200 // 2 floats, V upside down
)

func (s *segment) readVertices(b []byte) error {
	count, size, flags := int(lvl.U32(b, 0)), int(lvl.U32(b, 4)), lvl.U32(b, 8)
	s.colored = flags&hasColor != 0
	for i := 0; i < count; i++ {
		at := 12 + i*size
		var v vertex
		if flags&hasPosition != 0 {
			v.pos = vector(b, at)
			at += 12
		}
		if flags&hasBones != 0 {
			at += 4
		}
		if flags&hasNormal != 0 {
			v.normal = vector(b, at)
			at += 12
		}
		if flags&hasTangents != 0 {
			at += 24
		}
		if s.colored {
			v.color = b[at : at+4]
			at += 4
		}
		if flags&hasTexture != 0 {
			v.uv = [2]float64{float(b, at), 1 - float(b, at+4)}
			at += 8
		}
		if at != 12+(i+1)*size {
			return fmt.Errorf("vertices with flags %x are not understood", flags)
		}
		s.vertices = append(s.vertices, v)
	}
	return nil
}

func readShadow(body []byte) (s shadow) {
	for _, c := range lvl.Whole(body) {
		switch c.Tag {
		case "BMAP":
			s.bones = c.Body[4 : 4+lvl.U32(c.Body, 0)]
		case "BNAM":
			s.bone = lvl.Text(c.Body)
		case "CSHD":
			data := lvl.Get(c.Body, "DATA")
			points, skin, edges := lvl.Get(data, "SHDV"), lvl.Get(data, "SKIN"), lvl.Get(data, "SHDI")
			for i := 0; i < int(lvl.U32(lvl.Get(data, "INFO"), 0)); i++ {
				s.points = append(s.points, vector(points, 12*i))
				if skin != nil {
					s.skin = append(s.skin, skin[8+5*i+2])
				}
			}
			// half-edges: a point, the next edge of the face, the edge on the other side, unused
			seen := map[int]bool{}
			for i := 0; i < len(edges)/8; i++ {
				var face []int
				for e := i; !seen[e]; e = short(edges, 8*e+2) {
					seen[e] = true
					face = append(face, short(edges, 8*e))
				}
				if face != nil {
					s.faces = append(s.faces, face)
				}
			}
		}
	}
	return s
}

type triangle = [3]int

// triangles of a strip that starts again at an index that repeats.
func triangles(strip []int) (out []triangle) {
	for i := 0; i+2 < len(strip); i++ {
		a, b, c := strip[i], strip[i+1], strip[i+2]
		if a == b || b == c || a == c {
			continue
		}
		if i%2 == 1 {
			b, c = c, b
		}
		out = append(out, triangle{a, b, c})
	}
	return out
}

// strips puts triangles into strips again, each as long as it gets.
func strips(tris []triangle) (out [][]int) {
	type next struct{ triangle, point int }
	edges := map[[2]int]next{}
	for n, t := range tris {
		for k := 0; k < 3; k++ {
			edges[[2]int{t[k], t[(k+1)%3]}] = next{n, t[(k+2)%3]}
		}
	}
	used := make([]bool, len(tris))
	grow := func(n, turn int) (strip, taken []int) {
		t := tris[n]
		strip, taken = []int{t[turn], t[(turn+1)%3], t[(turn+2)%3]}, []int{n}
		for {
			x, y := strip[len(strip)-2], strip[len(strip)-1]
			if len(strip)%2 == 1 {
				x, y = y, x
			}
			e, ok := edges[[2]int{x, y}]
			if !ok || used[e.triangle] || slices.Contains(taken, e.triangle) {
				return strip, taken
			}
			taken, strip = append(taken, e.triangle), append(strip, e.point)
		}
	}
	for n := range tris {
		if used[n] {
			continue
		}
		var best, taken []int
		for turn := 0; turn < 3; turn++ {
			if s, t := grow(n, turn); len(s) > len(best) {
				best, taken = s, t
			}
		}
		for _, t := range taken {
			used[t] = true
		}
		out = append(out, best)
	}
	return out
}

// mesh is a segment or the shadow, ready to be written.
type mesh struct {
	material    int
	points      []vec
	normals     []vec
	colors      [][]byte
	uv          [][2]float64
	skin, bones []byte // as in a segment
	triangles   []triangle
}

func (m mesh) geometry(number map[string]int, bones []Bone) []byte {
	threeFloats := func(v vec) []byte { return floats(v[:]...) }
	g := append(piece("MATI", ints(m.material)), list("POSL", m.points, threeFloats)...)
	if m.skin != nil {
		g = append(g, weights(m.skin)...)
	}
	g = append(g, list("NRML", m.normals, threeFloats)...)
	if m.colors != nil {
		g = append(g, list("CLRL", m.colors, func(c []byte) []byte { return c })...)
	}
	g = append(g, list("UV0L", m.uv, func(v [2]float64) []byte { return floats(v[:]...) })...)
	g = append(g, faces(m.triangles, strips(m.triangles))...)
	out := append(box(m.points), piece("SEGM", g)...)
	if m.skin != nil {
		out = append(out, list("ENVL", m.bones, func(b byte) []byte { return ints(number[bones[b].Name]) })...)
	}
	return piece("GEOM", out)
}

// weights ties each vertex to one bone.
func weights(skin []byte) []byte {
	return list("WGHT", skin, func(b byte) []byte {
		w := append(ints(int(b)), floats(1)...)
		return append(w, make([]byte, 24)...)
	})
}

func faces(tris []triangle, strips [][]int) []byte {
	b := list("NDXL", tris, func(t triangle) []byte { return shorts(3, t[0], t[1], t[2]) })
	b = append(b, list("NDXT", tris, func(t triangle) []byte { return shorts(t[:]...) })...)
	var flat []int
	for _, s := range strips {
		for k, i := range s {
			if k < 2 { // (the start of a strip)
				i |= 0x8000
			}
			flat = append(flat, i)
		}
	}
	return append(b, list("STRP", flat, func(i int) []byte { return shorts(i) })...)
}

// Source is the .msh that the Mod Tools' pc_ModelMunge makes this model from again. bones is its skeleton (nil for a model without one). A
// segment that sits on a bone becomes a child of it, with its vertices in the bone's space; one that is skinned becomes a skin below the
// root, with its vertices in the model's space.
func (m *Model) Source(bones []Bone) ([]byte, error) {
	where, tree := places(bones), ordered(bones)
	number := map[string]int{}
	var nodes, everything = []byte(nil), []vec(nil)
	for i, b := range tree {
		number[b.Name] = i + 1
		nodes = append(nodes, piece("MODL", node(kindNode, i+1, b.Name, b.Parent), notSeen, transform(quaternion(b.Rot), b.Pos))...)
	}
	count := len(tree)
	put := func(kind int, name, parent string, hide []byte, g mesh) {
		count++
		nodes = append(nodes, piece("MODL", node(kind, count, name, parent), hide, still, g.geometry(number, bones))...)
	}
	var materials []string
	var looks []byte
	for n, s := range m.segments {
		key := fmt.Sprintf("%s|%s|%x", s.texture, s.other, s.material)
		if !slices.Contains(materials, key) {
			look, err := s.look(len(materials))
			if err != nil {
				return nil, err
			}
			materials, looks = append(materials, key), append(looks, look...)
		}
		g := mesh{material: slices.Index(materials, key), skin: s.skin, bones: s.bones, triangles: triangles(s.strip)}
		for i, v := range s.vertices {
			if s.skin != nil {
				p := where[bones[s.bones[s.skin[i]]].Name]
				v.pos, v.normal = p.of(v.pos), turn(v.normal, p.rot)
			}
			g.points, g.normals, g.uv = append(g.points, v.pos), append(g.normals, v.normal), append(g.uv, v.uv)
			if s.colored {
				g.colors = append(g.colors, v.color)
			}
		}
		everything = append(everything, g.points...)
		switch {
		case s.skin != nil:
			put(kindSkin, fmt.Sprintf("%s_skin%d", m.Name, n), tree[0].Name, nil, g)
		case number[s.bone] > 0:
			put(kindPiece, fmt.Sprintf("%s_part%d", m.Name, n), s.bone, nil, g)
		case s.bone != "": // one piece, no skeleton: the piece is the node
			put(kindPiece, s.bone, "", nil, g)
		default:
			put(kindPiece, m.Name, "", nil, g)
		}
	}
	if len(m.shadows) > 0 {
		g, err := m.shadow(where, bones)
		if err != nil {
			return nil, err
		}
		switch bone := m.shadows[0].bone; {
		case g.skin != nil:
			put(kindSkin, "sv_"+m.Name, tree[0].Name, notSeen, g)
		case number[bone] > 0 || bones == nil: // (without a skeleton the piece is the node called bone)
			put(kindPiece, "sv_"+m.Name, bone, notSeen, g)
		default:
			put(kindPiece, "sv_"+m.Name, "", notSeen, g)
		}
	}
	head := append(scene(m.Name, 1, 29.97, box(everything)), piece("MATL", ints(len(materials)), looks)...)
	var skeleton []byte
	if bones != nil { // which nodes are bones and hardpoints
		skeleton = list("SKL2", bones, func(b Bone) []byte { return append(lvl.Num(CRC(b.Name)), floats(0, 1, 0, 0)...) })
		skeleton = append(skeleton, boneNumbers(bones)...)
	}
	return piece("HEDR", piece("MSH2", head, nodes), skeleton, piece("CL1L")), nil
}

// shadow puts the shadow's parts into one hidden skin, whose name starts with sv_: the munger drops a second one.
func (m *Model) shadow(where map[string]place, bones []Bone) (g mesh, err error) {
	for _, h := range m.shadows {
		if h.skin == nil && len(m.shadows) > 1 {
			return g, errors.New("several shadows without a skin are not supported")
		}
		g.bones = append(g.bones, h.bones...)
	}
	slices.Sort(g.bones)
	g.bones = slices.Compact(g.bones)
	for _, h := range m.shadows {
		first := len(g.points)
		for _, f := range h.faces {
			for k := 1; k < len(f)-1; k++ {
				g.triangles = append(g.triangles, triangle{first + f[0], first + f[k], first + f[k+1]})
			}
		}
		if h.skin == nil {
			g.points, g.bones = append(g.points, h.points...), nil
			continue
		}
		for i, q := range h.points {
			b := h.bones[h.skin[i]]
			g.points = append(g.points, where[bones[b].Name].of(q))
			g.skin = append(g.skin, byte(slices.Index(g.bones, b)))
		}
	}
	g.normals, g.uv = make([]vec, len(g.points)), make([][2]float64, len(g.points))
	for _, t := range g.triangles {
		n := cross(sub(g.points[t[1]], g.points[t[0]]), sub(g.points[t[2]], g.points[t[0]]))
		for k, i := range t {
			if !slices.Contains(t[:k], i) {
				g.normals[i] = add(g.normals[i], n)
			}
		}
	}
	for i, n := range g.normals {
		l := math.Max(length(n), 1e-12)
		g.normals[i] = vec{n[0] / l, n[1] / l, n[2] / l}
	}
	return g, nil
}

// look is the MATD of a segment's material.
func (s segment) look(number int) ([]byte, error) {
	if len(s.material) < 16 {
		return nil, errors.New("a segment without a material")
	}
	made, kind := lvl.U32(s.material, 0), byte(0)
	if made&shiny != 0 {
		made, kind = made&^shiny, 6
	}
	flags, err := materialFlags(made)
	if err != nil {
		return nil, err
	}
	color := func(b []byte) []byte {
		return floats(float64(b[2])/255, float64(b[1])/255, float64(b[0])/255, float64(b[3])/255)
	}
	name := s.other
	if name == "" {
		name = fmt.Sprintf("Material%d", number)
	}
	b := append(piece("NAME", text(name)), piece("DATA", color(s.material[4:]), color(s.material[8:]), floats(.3, .3, .3, 1, float64(lvl.U32(s.material, 12))))...)
	b = append(b, piece("ATRB", []byte{flags, kind, 0, 0})...)
	if s.texture != "" {
		b = append(b, piece("TX0D", text(s.texture+".tga"))...)
	}
	if s.mirror != "" {
		b = append(b, piece("TX3D", text(s.mirror+".tga"))...)
	}
	return piece("MATD", b), nil
}

// shiny is what the munger makes of a material that mirrors what is around it (6 in the .msh, "chrome").
const shiny = 0x100

// materialFlags are the ATRB flags that a material had in its .msh, from what the munger made of them (tried out with each bit).
func materialFlags(made uint32) (byte, error) {
	rest, out := made, byte(0)
	for _, f := range []struct {
		bit   byte
		makes uint32
	}{{0x80, 0x88}, {0x40, 0x40}, {0x20, 0x20}, {0x10, 0x2}, {0x08, 0x10004}, {0x04, 0x4}, {0x02, 0x10}} {
		if rest&f.makes == f.makes {
			out |= f.bit
			rest &^= f.makes
		}
	}
	if rest&^1 != 0 {
		return 0, fmt.Errorf("material flags %x: no .msh flags are known for %x", made, rest)
	}
	if made&1 == 0 && out&2 == 0 {
		out |= 1
	}
	return out, nil
}
