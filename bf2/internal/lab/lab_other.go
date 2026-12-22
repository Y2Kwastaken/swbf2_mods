//go:build !linux

package lab

import (
	"errors"
	"io"

	"bf2/internal/modtools"
)

// Lab needs gamescope and Proton.
type Lab struct {
	Folder string
	Game   string
	Tools  modtools.Tools
	Out    io.Writer
}

func (l Lab) Run([]string) error {
	return errors.New("the lab is for Linux: it runs the game with gamescope and Proton")
}
