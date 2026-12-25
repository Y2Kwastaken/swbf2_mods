package main

import (
	"encoding/binary"
	"math"
	"os"
)

// sound is what was heard, from dll/sound.c: 48000 a second, of each moment effects left and right, everything left and right.
type sound struct {
	start   float64 // milliseconds on the clock of the trace
	samples []int16
}

const rate = 48000

func readSound(file string, start float64) sound {
	b, _ := os.ReadFile(file) // (no file: no sound)
	s := sound{start, make([]int16, len(b)/8*4)}
	for i := range s.samples {
		s.samples[i] = int16(binary.LittleEndian.Uint16(b[2*i:]))
	}
	return s
}

// part is the piece between two times, channel 0 the effects alone, 2 everything: both ears, one after the other.
func (s sound) part(from, to float64, channel int) []int16 {
	at := func(ms float64) int { return min(max(int((ms-s.start)*rate/1000), 0), len(s.samples)/4) }
	var out []int16
	for i := at(from); i < at(to); i++ {
		out = append(out, s.samples[4*i+channel], s.samples[4*i+channel+1])
	}
	return out
}

const silent = -90.0

// loudness is the loudest 50 ms of a piece in decibels: 0 is as loud as it goes, -90 is nothing.
func loudness(part []int16) float64 {
	const window = rate / 20 * 2
	// (without the deep hum of a map: a filter that lets through what is above 300 Hz)
	const keep = 0.962
	filtered, was := make([]float64, len(part)), [2]float64{}
	for i, v := range part {
		before := 0.0
		if i > 1 {
			before = filtered[i-2]
		}
		filtered[i] = keep * (before + float64(v) - was[i%2])
		was[i%2] = float64(v)
	}
	loudest := 0.0
	for i := 0; i < len(part); i += window {
		sum, piece := 0.0, filtered[i:min(i+window, len(part))]
		for _, v := range piece {
			sum += v * v
		}
		if len(piece) > window/4 {
			loudest = max(loudest, sum/float64(len(piece)))
		}
	}
	return max(silent, 10*math.Log10(loudest/(32768*32768)+1e-12))
}

// saveWav writes a .wav with two channels.
func saveWav(file string, part []int16) error {
	n := uint32(2 * len(part))
	b := []byte("RIFF")
	b = binary.LittleEndian.AppendUint32(b, 36+n)
	b = append(b, "WAVEfmt "...)
	b = binary.LittleEndian.AppendUint32(b, 16)
	for _, v := range []uint16{1, 2} {
		b = binary.LittleEndian.AppendUint16(b, v)
	}
	b = binary.LittleEndian.AppendUint32(b, rate)
	b = binary.LittleEndian.AppendUint32(b, rate*4)
	b = binary.LittleEndian.AppendUint16(b, 4)
	b = binary.LittleEndian.AppendUint16(b, 16)
	b = append(b, "data"...)
	b = binary.LittleEndian.AppendUint32(b, n)
	for _, v := range part {
		b = binary.LittleEndian.AppendUint16(b, uint16(v))
	}
	return os.WriteFile(file, b, 0o644)
}
