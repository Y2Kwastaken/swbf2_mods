package lift

import (
	"errors"
	"fmt"
	"image"

	"bf2/internal/lvl"
)

// picture is the first and largest picture of a texture.
type picture struct {
	format string // DXT1, DXT3, DXT5, A8L8 or L8
	mips   int
	image  *image.NRGBA
}

func readPicture(body []byte) (*picture, error) {
	format := lvl.Get(body, "FMT_")
	info := lvl.Get(format, "INFO")
	pixels := lvl.Get(lvl.Get(lvl.Get(format, "FACE"), "LVL_"), "BODY")
	if len(info) < 16 || pixels == nil {
		return nil, errors.New("no picture in the texture")
	}
	short := func(at int) int { return int(info[at]) | int(info[at+1])<<8 }
	p := &picture{format: string(info[:4]), mips: short(10)}
	w, h := short(4), short(6)
	if lvl.U32(info, 0) == 51 { // two bytes a pixel: how light, how solid
		p.format, p.image = "A8L8", image.NewNRGBA(image.Rect(0, 0, w, h))
		if len(pixels) < 2*w*h {
			return nil, errors.New("the texture is cut off")
		}
		for i := 0; i < w*h; i++ {
			l, a := pixels[2*i], pixels[2*i+1]
			copy(p.image.Pix[4*i:], []byte{l, l, l, a})
		}
		return p, nil
	}
	if lvl.U32(info, 0) == 50 { // only how light
		p.format, p.image = "L8", image.NewNRGBA(image.Rect(0, 0, w, h))
		if len(pixels) < w*h {
			return nil, errors.New("the texture is cut off")
		}
		for i, l := range pixels[:w*h] {
			copy(p.image.Pix[4*i:], []byte{l, l, l, 255})
		}
		return p, nil
	}
	size := map[string]int{"DXT1": 8, "DXT3": 16, "DXT5": 16}[p.format]
	if size == 0 {
		return nil, fmt.Errorf("a texture of format %q cannot be read", p.format)
	}
	if len(pixels) < (w+3)/4*((h+3)/4)*size {
		return nil, errors.New("the texture is cut off")
	}
	p.image = image.NewNRGBA(image.Rect(0, 0, w, h))
	for y := 0; y < h; y += 4 {
		for x := 0; x < w; x += 4 {
			block(p.image, x, y, p.format, pixels[:size])
			pixels = pixels[size:]
		}
	}
	return p, nil
}

type rgba = [4]int

func rgb(c int) rgba { // 5, 6 and 5 bits
	r, g, b := c>>11, c>>5&63, c&31
	return rgba{r<<3 | r>>2, g<<2 | g>>4, b<<3 | b>>2, 255}
}

func mix(a, b rgba, wa, wb int) (out rgba) {
	for k := range out {
		out[k] = (a[k]*wa + b[k]*wb) / (wa + wb)
	}
	return out
}

// block draws 4 by 4 pixels.
func block(img *image.NRGBA, x, y int, format string, b []byte) {
	var alpha [16]int
	switch format {
	case "DXT3":
		for i := range alpha {
			alpha[i] = int(b[i/2]>>(4*(i%2))&15) * 17
		}
		b = b[8:]
	case "DXT5":
		a, bits := alphas(int(b[0]), int(b[1])), uint64(0)
		for i := 7; i >= 2; i-- {
			bits = bits<<8 | uint64(b[i])
		}
		for i := range alpha {
			alpha[i] = a[bits>>(3*i)&7]
		}
		b = b[8:]
	}
	c0, c1 := int(b[0])|int(b[1])<<8, int(b[2])|int(b[3])<<8
	colors := [4]rgba{rgb(c0), rgb(c1)}
	if c0 > c1 || format != "DXT1" {
		colors[2], colors[3] = mix(colors[0], colors[1], 2, 1), mix(colors[0], colors[1], 1, 2)
	} else {
		colors[2] = mix(colors[0], colors[1], 1, 1) // (the fourth is see-through)
	}
	for i := 0; i < 16; i++ {
		px, py := x+i%4, y+i/4
		if !(image.Point{X: px, Y: py}).In(img.Rect) {
			continue
		}
		c := colors[b[4+i/4]>>(2*(i%4))&3]
		if format != "DXT1" {
			c[3] = alpha[i]
		}
		for k, v := range c {
			img.Pix[img.PixOffset(px, py)+k] = byte(v)
		}
	}
}

func alphas(a, b int) (out [8]int) {
	out[0], out[1], out[7] = a, b, 255
	n := 7
	if a <= b {
		n = 5
	}
	for i := 1; i < n; i++ {
		out[i+1] = ((n-i)*a + i*b) / n
	}
	return out
}

// Picture is what a tex_ chunk shows.
func Picture(body []byte) (*image.NRGBA, error) {
	p, err := readPicture(body)
	if err != nil {
		return nil, err
	}
	return p.image, nil
}
