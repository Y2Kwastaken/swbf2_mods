//go:build linux

package main

import (
	"image"
	"image/color"
	"testing"
)

// A patch that changes when the camera is nudged flickers; one that also changes while it stands still moves by itself, and thin lines are edges.
func TestFlicker(t *testing.T) {
	six := make([]*image.RGBA, 6)
	for i := range six {
		six[i] = image.NewRGBA(image.Rect(0, 0, 40, 20))
		for y := range 20 {
			for x := range 40 {
				c := color.RGBA{100, 100, 100, 255}
				switch {
				case x >= 2 && x < 12 && y >= 2 && y < 12 && i == 3: // two surfaces in one place
					c.R = 200
				case x >= 15 && x < 25 && y >= 2 && y < 12 && i > 0: // a flag in the wind
					c.G = 200
				case x == 30 && i >= 2: // an edge
					c.B = 200
				case x >= 32 && x < 39 && y >= 12 && i >= 3: // a message that comes up meanwhile
					c.B = 200
				}
				six[i].SetRGBA(x, y, c)
			}
		}
	}
	m, part := flicker(six)
	red := color.RGBA{255, 0, 0, 255}
	if m.RGBAAt(6, 6) != red || m.RGBAAt(20, 6) == red || m.RGBAAt(30, 10) == red || m.RGBAAt(35, 15) == red {
		t.Error("the wrong pixels are marked")
	}
	if part != 64./800 { // (without the outermost pixels of the patch)
		t.Errorf("%.3f of the picture flickers", part)
	}
	if six[0].RGBAAt(6, 6) == red {
		t.Error("the picture itself was painted over")
	}
}
