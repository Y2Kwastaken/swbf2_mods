package bake

import (
	"image"
	"math"
	"slices"
	"strings"

	"bf2/internal/lift"
	"bf2/internal/lvl"
)

// uvs is how a picture lies on a flat surface: its two coordinates at a place are the dot products with these, and the last numbers added.
type uvs [2]struct {
	along v3
	at    float64
}

// mapping is how the picture lies on a triangle with these coordinates at its corners.
func mapping(p [3]v3, uv [3][2]float64) *uvs {
	a, b := p[1].sub(p[0]), p[2].sub(p[0])
	n := a.cross(b)
	k := 1 / n.dot(n)
	x, y := b.cross(n).mul(k), n.cross(a).mul(k)
	m := &uvs{}
	for i := range 2 {
		m[i].along = x.mul(uv[1][i] - uv[0][i]).add(y.mul(uv[2][i] - uv[0][i]))
		m[i].at = uv[0][i] - m[i].along.dot(p[0])
	}
	return m
}

func (m *uvs) of(p v3) (float64, float64) {
	return m[0].along.dot(p) + m[0].at, m[1].along.dot(p) + m[1].at
}

// wide is how often a picture repeats across a surface.
func (m *uvs) wide(p []v3) (w float64) {
	lo, hi := [2]float64{1e9, 1e9}, [2]float64{-1e9, -1e9}
	for _, q := range p {
		u, v := m.of(q)
		lo[0], lo[1], hi[0], hi[1] = min(lo[0], u), min(lo[1], v), max(hi[0], u), max(hi[1], v)
	}
	return max(hi[0]-lo[0], hi[1]-lo[1])
}

// glower is a small piece of something that shines, such as a sign.
type glower struct {
	at, n v3
	power v3 // of the whole piece
	reach float64
}

// shows is the average color of a picture on a surface, from 0 to 1, less where one can see through.
func shows(img *image.NRGBA, m *uvs, p []v3) (c v3) {
	c0, got := middle(p), 0.
	w, h := img.Rect.Dx(), img.Rect.Dy()
	for i := range p {
		a, b := p[i].sub(c0), p[(i+1)%len(p)].sub(c0)
		for x := range 6 {
			for y := range 6 {
				s, t := (float64(x)+.5)/6, (float64(y)+.5)/6
				if s+t > 1 {
					s, t = 1-s, 1-t
				}
				u, v := m.of(c0.add(a.mul(s)).add(b.mul(t)))
				o := img.PixOffset(int((u-math.Floor(u))*float64(w))%w, int((v-math.Floor(v))*float64(h))%h)
				e := img.Pix[o : o+4]
				for k := range 3 {
					c[k] += float64(e[k]) * float64(e[3]) / (255 * 255)
				}
				got++
			}
		}
	}
	return c.mul(1 / got)
}

// pictures are those of the textures that glow.
func (l *Look) pictures(top []lvl.Chunk) (map[string]*image.NRGBA, error) {
	all := map[string]*image.NRGBA{}
	for _, c := range top {
		if c.Tag != "tex_" {
			continue
		}
		n := name(c.Body, "NAME")
		if slices.ContainsFunc(l.glowing(), func(s string) bool { return s == n }) && all[n] == nil {
			img, err := lift.Picture(c.Body)
			if err != nil {
				return nil, err
			}
			all[n] = img
		}
	}
	return all, nil
}

func (l *Look) glowing() (out []string) {
	for n, p := range l.Textures {
		if p.Glow > 0 {
			out = append(out, strings.ToLower(n))
		}
	}
	return out
}

// glowers cuts what glows into pieces that shine like small lamps, each in the color of its part of the picture.
func (l *Look) glowers(tris []tri, pictures map[string]*image.NRGBA) (out []glower) {
	for _, t := range tris {
		u, img := l.Textures[t.tex], pictures[t.tex]
		if u.Glow <= 0 || u.Far || img == nil || t.uv == nil {
			continue
		}
		for _, p := range cut(t.p[:], t.n, 2.5) {
			power := shows(img, t.uv, p).mul(u.Glow * area(p))
			if most := max(power[0], power[1], power[2]); most > .02 {
				out = append(out, glower{middle(p).add(t.n.mul(.05)), t.n, power, math.Sqrt(most / (.012 * math.Pi))})
			}
		}
	}
	return out
}

// glow is the light that a place gets from all of them.
func (l *Look) glow(w *world, p, n v3) (c v3) {
	p = p.add(n.mul(.04))
	for i := range l.glowers_ {
		g := &l.glowers_[i]
		d := g.at.sub(p)
		far := d.dot(d)
		if far > g.reach*g.reach {
			continue
		}
		way := math.Sqrt(far)
		d = d.mul(1 / max(way, 1e-6))
		to, from := d.dot(n), -d.dot(g.n)
		if to <= 0 || from <= 0 {
			continue
		}
		part := to * from / (math.Pi * max(far, .6))
		if max(g.power[0], g.power[1], g.power[2])*part < .004 {
			continue
		}
		if way > .3 {
			if _, _, hit := w.ray(p, d, way-.15, uint32(i)); hit {
				continue
			}
		}
		c = c.add(g.power.mul(part))
	}
	return c
}
