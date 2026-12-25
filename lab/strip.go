package main

import (
	"image"
	"image/color"
	"image/draw"
	"image/jpeg"
	"os"
	"strings"
)

// The letters for the pictures, 5 by 7: a line of the letter is one number, its lowest bit is the right end.
var letters = map[rune][7]byte{
	'0': {14, 17, 19, 21, 25, 17, 14}, '1': {4, 12, 4, 4, 4, 4, 14}, '2': {14, 17, 1, 2, 4, 8, 31}, '3': {31, 2, 4, 2, 1, 17, 14}, '4': {2, 6, 10, 18, 31, 2, 2},
	'5': {31, 16, 30, 1, 1, 17, 14}, '6': {6, 8, 16, 30, 17, 17, 14}, '7': {31, 1, 2, 4, 8, 8, 8}, '8': {14, 17, 17, 14, 17, 17, 14}, '9': {14, 17, 17, 15, 1, 2, 12},
	'A': {14, 17, 17, 31, 17, 17, 17}, 'B': {30, 17, 17, 30, 17, 17, 30}, 'C': {14, 17, 16, 16, 16, 17, 14}, 'D': {28, 18, 17, 17, 17, 18, 28}, 'E': {31, 16, 16, 30, 16, 16, 31},
	'F': {31, 16, 16, 30, 16, 16, 16}, 'G': {14, 17, 16, 23, 17, 17, 15}, 'H': {17, 17, 17, 31, 17, 17, 17}, 'I': {14, 4, 4, 4, 4, 4, 14}, 'J': {7, 2, 2, 2, 2, 18, 12},
	'K': {17, 18, 20, 24, 20, 18, 17}, 'L': {16, 16, 16, 16, 16, 16, 31}, 'M': {17, 27, 21, 21, 17, 17, 17}, 'N': {17, 17, 25, 21, 19, 17, 17}, 'O': {14, 17, 17, 17, 17, 17, 14},
	'P': {30, 17, 17, 30, 16, 16, 16}, 'Q': {14, 17, 17, 17, 21, 18, 13}, 'R': {30, 17, 17, 30, 20, 18, 17}, 'S': {15, 16, 16, 14, 1, 1, 30}, 'T': {31, 4, 4, 4, 4, 4, 4},
	'U': {17, 17, 17, 17, 17, 17, 14}, 'V': {17, 17, 17, 17, 17, 10, 4}, 'W': {17, 17, 17, 21, 21, 21, 10}, 'X': {17, 17, 10, 4, 10, 17, 17}, 'Y': {17, 17, 17, 10, 4, 4, 4},
	'Z': {31, 1, 2, 4, 8, 16, 31}, '.': {0, 0, 0, 0, 0, 12, 12}, '-': {0, 0, 0, 31, 0, 0, 0}, '_': {0, 0, 0, 0, 0, 0, 31}, ':': {0, 12, 12, 0, 12, 12, 0},
}

// write puts text in a picture, white on black.
func write(m draw.Image, x, y int, text string) {
	const scale = 2
	text = strings.ToUpper(text)
	draw.Draw(m, image.Rect(x, y, x+(6*len(text)+1)*scale, y+9*scale), image.Black, image.Point{}, draw.Src)
	for i, r := range text {
		for row, bits := range letters[r] {
			for column := range 5 {
				if bits>>(4-column)&1 == 1 {
					at := image.Pt(x+(6*i+column+1)*scale, y+(row+1)*scale)
					draw.Draw(m, image.Rectangle{at, at.Add(image.Pt(scale, scale))}, image.White, image.Point{}, draw.Src)
				}
			}
		}
	}
}

// readRaw reads a picture of dll/player.c: blue, green, red, nothing.
func readRaw(file string, w, h int) (image.Image, error) {
	b, err := os.ReadFile(file)
	if err != nil {
		return nil, err
	}
	m := image.NewRGBA(image.Rect(0, 0, w, h))
	for i := 0; i+3 < len(b) && i+3 < len(m.Pix); i += 4 {
		m.Pix[i], m.Pix[i+1], m.Pix[i+2], m.Pix[i+3] = b[i+2], b[i+1], b[i], 255
	}
	return m, nil
}

// row is a line of pictures with a name.
type row struct {
	name     string
	pictures []image.Image
	labels   []string
}

// thin keeps at most so many pictures, evenly.
func (r row) thin(most int) row {
	n := len(r.pictures)
	if most < 1 || n <= most {
		return r
	}
	kept := row{name: r.name}
	for i := range most {
		at := i * (n - 1) / max(most-1, 1)
		kept.pictures, kept.labels = append(kept.pictures, r.pictures[at]), append(kept.labels, r.labels[at])
	}
	return kept
}

const columns = 8

// strip puts rows of pictures into one, and saves it as a .jpg.
func strip(file string, rows []row, w, h int) error {
	lines := 0
	for _, r := range rows {
		lines += (len(r.pictures) + columns - 1) / columns
	}
	m := image.NewRGBA(image.Rect(0, 0, columns*w, max(lines, 1)*h))
	draw.Draw(m, m.Bounds(), image.NewUniform(color.Gray{40}), image.Point{}, draw.Src)
	y := 0
	for _, r := range rows {
		for i, p := range r.pictures {
			at := image.Pt(i%columns*w, y+i/columns*h)
			draw.Draw(m, image.Rectangle{at, at.Add(image.Pt(w, h))}, p, image.Point{}, draw.Src)
			write(m, at.X+4, at.Y+h-22, r.labels[i])
			if i == 0 {
				write(m, at.X+4, at.Y+4, r.name)
			}
		}
		y += (len(r.pictures) + columns - 1) / columns * h
	}
	f, err := os.Create(file)
	if err != nil {
		return err
	}
	if err := jpeg.Encode(f, m, &jpeg.Options{Quality: 88}); err != nil {
		f.Close()
		return err
	}
	return f.Close()
}
