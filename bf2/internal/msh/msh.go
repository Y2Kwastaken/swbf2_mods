// Package msh reads the game's compiled models, skeletons and animations.
package msh

import (
	"bytes"
	"errors"
	"fmt"
	"math"
	"strings"

	"bf2/internal/lvl"
)

// CRC is the number that a .msh keeps for the name of a bone or an animation: CRC-32/BZIP2 of the name in lower case.
func CRC(name string) uint32 {
	c := ^uint32(0)
	for _, b := range []byte(strings.ToLower(name)) {
		c ^= uint32(b) << 24
		for i := 0; i < 8; i++ {
			if c&(1<<31) != 0 {
				c = c<<1 ^ 0x04C11DB7
			} else {
				c <<= 1
			}
		}
	}
	return ^c
}

// Bone is a joint of a skeleton, with its place in its parent. Row vectors: a point p in the bone's space is p @ Rot + Pos in its parent's.
type Bone struct {
	Name, Parent string // no Parent: the first
	Rot          [3][3]float64
	Pos          [3]float64
}

// ReadSkeleton reads the body of a `skel` chunk.
func ReadSkeleton(body []byte) ([]Bone, error) {
	names, parents, place := texts(lvl.Get(body, "NAME")), texts(lvl.Get(body, "PRNT")), lvl.Get(body, "XFRM")
	if len(place) < 48*len(names) || len(parents) < len(names)-1 {
		return nil, errors.New("a skeleton that is cut off")
	}
	var out []Bone
	for i, n := range names {
		b := Bone{Name: n}
		if i > 0 {
			b.Parent = parents[i-1]
		}
		for k := 0; k < 9; k++ {
			b.Rot[k/3][k%3] = float(place, 48*i+4*k)
		}
		for k := 0; k < 3; k++ {
			b.Pos[k] = float(place, 48*i+36+4*k)
		}
		out = append(out, b)
	}
	return out, nil
}

func texts(b []byte) (out []string) {
	for _, s := range bytes.Split(b, []byte{0}) {
		if len(s) > 0 {
			out = append(out, lvl.Text(s))
		}
	}
	return out
}

func float(b []byte, at int) float64 { return float64(math.Float32frombits(lvl.U32(b, at))) }

// Movement is an animation of a bank. A bank keeps only the numbers (CRC) of names.
type Movement struct {
	Name   uint32
	Frames int
	Joints []Joint
}

// Joint is how a bone moves: where it is in each frame.
type Joint struct {
	Bone uint32
	Rot  [][4]float64
	Pos  [][3]float64
}

// ReadMovements reads a zaa_ chunk or a .zaa file. It has MINA (16 bytes for each animation: flags, 0, number of the name, frames,
// joints), TNJA (48 bytes for each joint: the bone, where its 4 rotation and 3 position curves start, the offset of each position, the
// scale of all three) and TADA (the curves).
func ReadMovements(b []byte) (out []Movement, err error) {
	at := bytes.Index(b, []byte("MINA"))
	parts := map[string][]byte{}
	for _, tag := range []string{"MINA", "TNJA", "TADA"} {
		if at < 0 || at+8 > len(b) || string(b[at:at+4]) != tag || at+8+int(lvl.U32(b, at+4)) > len(b) {
			return nil, fmt.Errorf("no %s in the animations", tag)
		}
		n := int(lvl.U32(b, at+4))
		parts[tag] = b[at+8 : at+8+n]
		at += 8 + n
	}
	defer func() { // (a curve that runs out of the file)
		if recover() != nil {
			out, err = nil, errors.New("the animations are damaged")
		}
	}()
	joint := 0
	for i := 0; i+16 <= len(parts["MINA"]); i += 16 {
		row := parts["MINA"][i:]
		m := Movement{Name: lvl.U32(row, 8), Frames: int(row[12]) | int(row[13])<<8}
		for n := int(row[14]) | int(row[15])<<8; n > 0; n-- {
			m.Joints = append(m.Joints, readJoint(parts["TNJA"][48*joint:], parts["TADA"], m.Frames))
			joint++
		}
		out = append(out, m)
	}
	return out, nil
}

func readJoint(row, curves []byte, frames int) Joint {
	j := Joint{Bone: lvl.U32(row, 0), Rot: make([][4]float64, frames), Pos: make([][3]float64, frames)}
	for k := 0; k < 4; k++ {
		for i, v := range curve(curves, int(lvl.U32(row, 4+4*k)), frames, 0, 1.0/2047) {
			j.Rot[i][k] = v
		}
	}
	for k := 0; k < 3; k++ {
		for i, v := range curve(curves, int(lvl.U32(row, 20+4*k)), frames, float(row, 32+4*k), float(row, 44)) {
			j.Pos[i][k] = v
		}
	}
	return j
}

// curve reads one curve: a 16 bit value, then each byte is a step from the last frame, except 0x80 n (stay for n frames) and 0x81 (a new
// 16 bit value follows).
func curve(data []byte, at, frames int, offset, scale float64) []float64 {
	out := make([]float64, 0, frames)
	for len(out) < frames {
		value := int(int16(uint16(data[at]) | uint16(data[at+1])<<8))
		at += 2
		out = append(out, offset+scale*float64(value))
	steps:
		for len(out) < frames {
			step := int(int8(data[at]))
			at++
			switch step {
			case -127:
				break steps
			case -128:
				for n := int(data[at]); n > 0; n-- {
					out = append(out, offset+scale*float64(value))
				}
				at++
			default:
				value += step
				out = append(out, offset+scale*float64(value))
			}
		}
	}
	return out[:frames]
}
