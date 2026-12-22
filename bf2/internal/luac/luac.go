// Package luac reads and writes compiled Lua 5.0 scripts (the game's: little endian, 32-bit floats), and makes the few changes that a
// patch of a mission needs, without the script's source.
package luac

import (
	"encoding/binary"
	"errors"
	"fmt"
	"math"
)

// Function is one function of a script. The main one also has the script's Header and Tail.
type Function struct {
	Source                         *string
	Line                           int32
	NUps, Params, VarArg, MaxStack byte
	Lines                          []int32
	Locals                         []Local
	Ups                            []*string
	K                              []Const
	P                              []*Function // the functions inside
	Code                           []Ins

	Header []byte // the first 18 bytes
	Tail   []byte // what follows the script: the munger leaves a zero there
}

// Local is a local variable, and where it lives.
type Local struct {
	Name     *string
	From, To int32
}

// Const is a constant: a text, a number (as its bytes: it is not changed here), or nil.
type Const struct {
	Kind byte // 's', 'n' or 0
	Text string
	Bits uint32
}

// Number is the value of a number.
func (c Const) Number() float64 { return float64(math.Float32frombits(c.Bits)) }

// Ins is an instruction.
type Ins uint32

// Op is what an instruction does.
type Op byte

const (
	Move Op = iota
	LoadK
	LoadBool
	LoadNil
	GetUpval
	GetGlobal
	GetTable
	SetGlobal
	SetUpval
	SetTable
	NewTable
	Self
	Add
	Sub
	Mul
	Div
	Pow
	Unm
	Not
	Concat
	Jmp
	Eq
	Lt
	Le
	Test
	Call
	TailCall
	Return
	ForLoop
	TForLoop
	TForPrep
	SetList
	SetListO
	Close
	Closure
)

var opNames = []string{"MOVE", "LOADK", "LOADBOOL", "LOADNIL", "GETUPVAL", "GETGLOBAL", "GETTABLE", "SETGLOBAL", "SETUPVAL", "SETTABLE",
	"NEWTABLE", "SELF", "ADD", "SUB", "MUL", "DIV", "POW", "UNM", "NOT", "CONCAT", "JMP", "EQ", "LT", "LE", "TEST",
	"CALL", "TAILCALL", "RETURN", "FORLOOP", "TFORLOOP", "TFORPREP", "SETLIST", "SETLISTO", "CLOSE", "CLOSURE"}

func (o Op) String() string {
	if int(o) < len(opNames) {
		return opNames[o]
	}
	return fmt.Sprintf("OP%d", byte(o))
}

func (i Ins) Op() Op { return Op(i & 0x3f) }
func (i Ins) A() int { return int(i >> 24) }
func (i Ins) B() int { return int(i >> 15 & 0x1ff) }
func (i Ins) C() int { return int(i >> 6 & 0x1ff) }

// Bx is the long argument: the number of a constant or a function.
func (i Ins) Bx() int { return int(i >> 6 & 0x3ffff) }

// Jump is how far a jump goes from the instruction after it.
func (i Ins) Jump() int { return i.Bx() - 131071 }

func (i Ins) withBx(bx int) Ins { return i&^(0x3ffff<<6) | Ins(bx)<<6 }

func ins(op Op, a, b, c int) Ins { return Ins(op) | Ins(c)<<6 | Ins(b)<<15 | Ins(a)<<24 }
func insBx(op Op, a, bx int) Ins { return Ins(op) | Ins(bx)<<6 | Ins(a)<<24 }

type reader struct {
	b []byte
	p int
}

func (r *reader) raw(n int) []byte {
	if n < 0 || r.p+n > len(r.b) {
		panic(errCut)
	}
	v := r.b[r.p : r.p+n]
	r.p += n
	return v
}
func (r *reader) byte() byte  { return r.raw(1)[0] }
func (r *reader) u32() uint32 { return binary.LittleEndian.Uint32(r.raw(4)) }
func (r *reader) int() int32  { return int32(r.u32()) }
func (r *reader) str() *string {
	n := int(r.u32())
	if n == 0 {
		return nil
	}
	s := string(r.raw(n)[:n-1])
	return &s
}

// count is the length of a list; each of its items takes at least one byte.
func (r *reader) count() int {
	n := int(r.int())
	if n < 0 || n > len(r.b)-r.p {
		panic(errCut)
	}
	return n
}

var errCut = errors.New("the compiled script is cut off or damaged")

// Parse reads a script.
func Parse(b []byte) (f *Function, err error) {
	if len(b) < 18 || string(b[:4]) != "\x1bLua" || b[4] != 0x50 {
		return nil, errors.New("not a compiled Lua 5.0 script")
	}
	defer func() {
		if r := recover(); r != nil {
			if e, ok := r.(error); ok && (e == errCut || errors.Is(e, errConst)) {
				f, err = nil, e
				return
			}
			panic(r)
		}
	}()
	r := &reader{b, 18}
	f = r.function()
	f.Header, f.Tail = b[:18], b[r.p:]
	return f, nil
}

var errConst = errors.New("a constant of an unknown type")

func (r *reader) function() *Function {
	f := &Function{Source: r.str(), Line: r.int(), NUps: r.byte(), Params: r.byte(), VarArg: r.byte(), MaxStack: r.byte()}
	for n := r.count(); n > 0; n-- {
		f.Lines = append(f.Lines, r.int())
	}
	for n := r.count(); n > 0; n-- {
		f.Locals = append(f.Locals, Local{r.str(), r.int(), r.int()})
	}
	for n := r.count(); n > 0; n-- {
		f.Ups = append(f.Ups, r.str())
	}
	for n := r.count(); n > 0; n-- {
		switch t := r.byte(); t {
		case 3:
			f.K = append(f.K, Const{Kind: 'n', Bits: r.u32()})
		case 4:
			c := Const{Kind: 's'}
			if s := r.str(); s != nil {
				c.Text = *s
			}
			f.K = append(f.K, c)
		case 0:
			f.K = append(f.K, Const{})
		default:
			panic(fmt.Errorf("%w (%d)", errConst, t))
		}
	}
	for n := r.count(); n > 0; n-- {
		f.P = append(f.P, r.function())
	}
	for n := r.count(); n > 0; n-- {
		f.Code = append(f.Code, Ins(r.u32()))
	}
	return f
}

type writer struct{ b []byte }

func (w *writer) u32(v uint32) { w.b = binary.LittleEndian.AppendUint32(w.b, v) }
func (w *writer) str(s *string) {
	if s == nil {
		w.u32(0)
		return
	}
	w.u32(uint32(len(*s) + 1))
	w.b = append(append(w.b, *s...), 0)
}

// Dump writes a script. A script that was only read comes out as it was, byte for byte.
func (f *Function) Dump() []byte {
	w := &writer{append([]byte(nil), f.Header...)}
	w.function(f)
	return append(w.b, f.Tail...)
}

func (w *writer) function(f *Function) {
	w.str(f.Source)
	w.u32(uint32(f.Line))
	w.b = append(w.b, f.NUps, f.Params, f.VarArg, f.MaxStack)
	w.u32(uint32(len(f.Lines)))
	for _, l := range f.Lines {
		w.u32(uint32(l))
	}
	w.u32(uint32(len(f.Locals)))
	for _, l := range f.Locals {
		w.str(l.Name)
		w.u32(uint32(l.From))
		w.u32(uint32(l.To))
	}
	w.u32(uint32(len(f.Ups)))
	for _, u := range f.Ups {
		w.str(u)
	}
	w.u32(uint32(len(f.K)))
	for _, k := range f.K {
		switch k.Kind {
		case 'n':
			w.b = append(w.b, 3)
			w.u32(k.Bits)
		case 's':
			w.b = append(w.b, 4)
			w.str(&k.Text)
		default:
			w.b = append(w.b, 0)
		}
	}
	w.u32(uint32(len(f.P)))
	for _, p := range f.P {
		w.function(p)
	}
	w.u32(uint32(len(f.Code)))
	for _, i := range f.Code {
		w.u32(uint32(i))
	}
}

// All is every function of the tree, the main one first.
func (f *Function) All() []*Function {
	out := []*Function{f}
	for _, p := range f.P {
		out = append(out, p.All()...)
	}
	return out
}
