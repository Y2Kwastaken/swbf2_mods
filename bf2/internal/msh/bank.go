package msh

import (
	"bytes"
	"errors"
	"fmt"
	"math"
	"slices"

	"bf2/internal/lvl"
)

// joint of a bank's skeleton: the rotation is a quaternion here.
type joint struct {
	name, parent string
	rot          Quat
	pos          vec
}

// Skeleton is the bones that an animation bank moves, parents first.
type Skeleton []joint

// ReadBankSkeleton reads the skeleton of a zaf_ chunk (or a .zaf file). It only has the numbers of names: names are those that its joints
// can have, and all of them have to be there. The joints with no known name are the meshes and cameras of the scene that the bank was made
// in; they stand still, so what hangs on them moves to their parent.
func ReadBankSkeleton(b []byte, names []string) (Skeleton, error) {
	type row struct {
		rot Quat
		pos vec
		up  uint32
	}
	start := bytes.Index(b, []byte("LEKS"))
	if start < 0 || start+8+int(lvl.U32(b, start+4)) > len(b) {
		return nil, errors.New("no LEKS in the bank")
	}
	known := map[uint32]string{}
	for _, n := range names {
		known[CRC(n)] = n
	}
	rows, order := map[uint32]row{}, []uint32{}
	for _, c := range lvl.Whole(b[start+8 : start+8+int(lvl.U32(b, start+4))]) {
		if len(c.Body) < 36 {
			return nil, errors.New("a joint that is cut off")
		}
		id := lvl.U32(c.Body, 0)
		rows[id] = row{Quat{float(c.Body, 4), float(c.Body, 8), float(c.Body, 12), float(c.Body, 16)}, vector(c.Body, 20), lvl.U32(c.Body, 32)}
		order = append(order, id)
	}
	by, list := map[string]joint{}, []Bone{}
	for _, id := range order {
		if known[id] == "" {
			continue
		}
		up := rows[id].up
		for up != 0 && known[up] == "" {
			r := rows[up]
			if max(math.Abs(r.rot[0]), math.Abs(r.rot[1]), math.Abs(r.rot[2]), math.Abs(r.pos[0]), math.Abs(r.pos[1]), math.Abs(r.pos[2])) > 1e-5 {
				return nil, fmt.Errorf("%s hangs on an unknown joint that is not at zero", known[id])
			}
			up = r.up
		}
		by[known[id]] = joint{known[id], known[up], rows[id].rot, rows[id].pos}
		list = append(list, Bone{Name: known[id], Parent: known[up]})
	}
	for _, n := range names {
		if by[n].name == "" {
			return nil, fmt.Errorf("the bank has no joint %s", n)
		}
	}
	var out Skeleton
	for _, b := range ordered(list) {
		out = append(out, by[b.Name])
	}
	return out, nil
}

func (s Skeleton) bones() (out []Bone) {
	for _, j := range s {
		out = append(out, Bone{Name: j.name, Parent: j.parent, Rot: matrix(j.rot), Pos: j.pos})
	}
	return out
}

func (s Skeleton) name(number uint32) string {
	if i := slices.IndexFunc(s, func(j joint) bool { return CRC(j.name) == number }); i >= 0 {
		return s[i].name
	}
	return ""
}

// BasePose is the basepose.msh of a bank.
func (s Skeleton) BasePose() []byte {
	m := Movement{Frames: 2}
	for _, j := range s {
		m.Joints = append(m.Joints, Joint{CRC(j.name), []Quat{j.rot, j.rot}, []vec{j.pos, j.pos}})
	}
	return s.source("basepose", m, s.markers())
}

// Source is the .msh of one animation. Joints that the skeleton does not have are left out.
func (s Skeleton) Source(name string, m Movement) []byte { return s.source(name, m, nil) }

func (s Skeleton) source(name string, m Movement, skin []byte) []byte {
	var nodes []byte
	for i, j := range s {
		nodes = append(nodes, piece("MODL", node(kindNode, i+1, j.name, j.parent), notSeen, transform(j.rot, j.pos))...)
	}
	white := append(piece("NAME", text("white")), piece("DATA", floats(1, 1, 1, 1, 1, 1, 1, 1, .3, .3, .3, 1, 50))...)
	white = append(white, piece("ATRB", make([]byte, 4))...)
	head := scene(name, m.Frames-1, 30, piece("BBOX", floats(0, 0, 0, 1, 0, 1, 0, 1, 1, 1, 2)))
	head = append(head, piece("MATL", ints(1), piece("MATD", white))...)
	bones := s.bones()
	skeleton := list("SKL2", bones, func(b Bone) []byte { return append(append(lvl.Num(CRC(b.Name)), ints(0)...), floats(1, 0, 0)...) })
	skeleton = append(skeleton, boneNumbers(bones)...)

	count, moves := 0, []byte(nil)
	for _, j := range m.Joints {
		if s.name(j.Bone) == "" {
			continue
		}
		count++
		moves = append(append(moves, lvl.Num(j.Bone)...), ints(0, len(j.Pos), len(j.Rot))...)
		for i, p := range j.Pos {
			moves = append(append(moves, ints(i)...), floats(p[:]...)...)
		}
		for i, q := range j.Rot {
			moves = append(append(moves, ints(i)...), floats(q[:]...)...)
		}
	}
	title := append([]byte("fullanimation"), make([]byte, 64-len("fullanimation"))...)
	cycle := piece("CYCL", ints(1), title, floats(30), ints(0, 0, m.Frames-1))
	return piece("HEDR", piece("MSH2", head, nodes, skin), skeleton, piece("ANM2", cycle, piece("KFR3", ints(count), moves)), piece("CL1L"))
}

// markers is a skin of one small triangle on each bone: ZenAsset makes an empty bank from a base pose without a skin.
func (s Skeleton) markers() []byte {
	bones := s.bones()
	where := places(bones)
	g := mesh{}
	var strip [][]int
	for i, b := range bones {
		n := 3 * i
		for _, d := range []vec{{}, {.02, 0, 0}, {0, .02, 0}} {
			g.points = append(g.points, add(where[b.Name].pos, turn(d, where[b.Name].rot)))
			g.normals = append(g.normals, vec{0, 0, 1})
			g.skin = append(g.skin, byte(i))
		}
		g.triangles = append(g.triangles, triangle{n, n + 1, n + 2})
		strip = append(strip, []int{n, n + 1, n + 2})
		g.bones = append(g.bones, byte(i))
	}
	threeFloats := func(v vec) []byte { return floats(v[:]...) }
	seg := append(piece("MATI", ints(0)), list("POSL", g.points, threeFloats)...)
	seg = append(append(seg, weights(g.skin)...), list("NRML", g.normals, threeFloats)...)
	seg = append(append(seg, list("UV0L", g.points, func(vec) []byte { return floats(0, 0) })...), faces(g.triangles, strip)...)
	envelope := list("ENVL", g.bones, func(b byte) []byte { return ints(int(b) + 1) })
	return piece("MODL", node(kindSkin, len(s)+1, "markers", s[0].name), still, piece("GEOM", box(g.points), piece("SEGM", seg), envelope))
}

// Faster is the same movement in fewer frames. Rotations keep length 1 and take the short way round.
func (m Movement) Faster(frames int) Movement {
	out := Movement{Name: m.Name, Frames: frames}
	for _, j := range m.Joints {
		k := Joint{Bone: j.Bone}
		for i := 0; i < frames; i++ {
			at := float64(i*(m.Frames-1)) / float64(frames-1)
			n := min(int(at), m.Frames-2)
			t := at - float64(n)
			var p vec
			for c := range p {
				p[c] = j.Pos[n][c] + (j.Pos[n+1][c]-j.Pos[n][c])*t
			}
			a, b := j.Rot[n], j.Rot[n+1]
			if a[0]*b[0]+a[1]*b[1]+a[2]*b[2]+a[3]*b[3] < 0 {
				b = Quat{-b[0], -b[1], -b[2], -b[3]}
			}
			var q Quat
			size := 0.0
			for c := range q {
				q[c] = a[c] + (b[c]-a[c])*t
				size += q[c] * q[c]
			}
			for c := range q {
				q[c] /= math.Sqrt(size)
			}
			k.Pos, k.Rot = append(k.Pos, p), append(k.Rot, q)
		}
		out.Joints = append(out.Joints, k)
	}
	return out
}

// Named gives the movements their names, out of those they can have. Every movement needs one.
func Named(moves []Movement, names []string) (map[string]Movement, error) {
	out := map[string]Movement{}
	for _, m := range moves {
		i := slices.IndexFunc(names, func(n string) bool { return CRC(n) == m.Name })
		if i < 0 {
			return nil, fmt.Errorf("no name is known for animation %08x", m.Name)
		}
		out[names[i]] = m
	}
	return out, nil
}
