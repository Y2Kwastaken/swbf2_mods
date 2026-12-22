package lift

import (
	"testing"

	"bf2/internal/lvl"
)

func TestPicture(t *testing.T) {
	tex := func(format string, block []byte) []byte {
		info := append([]byte(format), 4, 0, 4, 0, 1, 0, 3, 0, 0, 0, 0, 0)
		return lvl.Make("FMT_", lvl.Make("INFO", info), lvl.Make("FACE", lvl.Make("LVL_", lvl.Make("INFO", make([]byte, 8)), lvl.Make("BODY", block))))
	}
	red, blue := []byte{0x00, 0xf8}, []byte{0x1f, 0x00}
	colors := append(append(append([]byte{}, red...), blue...), 0b11100100, 0, 0, 0) // the first row: red, blue, and two in between
	p, err := readPicture(tex("DXT1", colors))
	if err != nil {
		t.Fatal(err)
	}
	if p.mips != 3 {
		t.Errorf("%d sizes", p.mips)
	}
	for x, want := range [][4]byte{{255, 0, 0, 255}, {0, 0, 255, 255}, {170, 0, 85, 255}, {85, 0, 170, 255}} {
		if got := [4]byte(p.image.Pix[4*x:]); got != want {
			t.Errorf("DXT1, %d: %v, not %v", x, got, want)
		}
	}
	p, err = readPicture(tex("DXT5", append([]byte{255, 0, 0b00001000, 0, 0, 0, 0, 0}, colors...)))
	if err != nil || p.image.Pix[3] != 255 || p.image.Pix[7] != 0 {
		t.Error("DXT5's see-through part", err)
	}
	for _, bad := range [][]byte{nil, tex("A8R8", colors), tex("DXT1", colors[:4])} {
		if _, err := readPicture(bad); err == nil {
			t.Errorf("%q was read", bad)
		}
	}
}

func TestCombo(t *testing.T) {
	known := map[uint32]string{}
	for _, w := range []string{"Offset", "State", "IDLE", "Damage"} {
		known[lvl.FNV(w)] = w
	}
	command := func(name string, n int, rest ...[]byte) []byte {
		b := append(lvl.Num(lvl.FNV(name)), byte(n))
		for _, r := range rest {
			b = append(b, r...)
		}
		return lvl.Make("DATA", b)
	}
	state := command("State", 1, lvl.Num(4), lvl.Num(5), lvl.Z("IDLE"))
	damage := command("Damage", 1, lvl.Num(0x43960000), lvl.Num(0)) // 300
	got, err := comboText(append(state, lvl.Make("SCOP", damage)...), known)
	if want := "State(\"IDLE\")\n{\n    Damage(300);\n}\n"; err != nil || got != want {
		t.Errorf("%q, not %q (%v)", got, want, err)
	}
	if _, err := comboText(command("Mystery", 0, lvl.Num(0)), known); err == nil {
		t.Error("a command without a name went through")
	}
}
