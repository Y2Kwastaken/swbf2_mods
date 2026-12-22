package luac

import (
	"fmt"
	"math"
	"strconv"
	"strings"
)

// firstConst: an operand from here up is a constant, below it a register.
const firstConst = 128

var arithmetic = map[Op]string{Add: "+", Sub: "-", Mul: "*", Div: "/", Pow: "^", Eq: "==", Lt: "<", Le: "<="}

// exact is a number with all its digits.
func exact(v float64) string {
	if v == math.Trunc(v) && math.Abs(v) < 1e18 {
		return strconv.FormatInt(int64(v), 10)
	}
	if a := math.Abs(v); a < 1e-4 || a >= 1e16 {
		return strconv.FormatFloat(v, 'e', -1, 64)
	}
	return strconv.FormatFloat(v, 'f', -1, 64)
}

func (c Const) exact() string {
	switch c.Kind {
	case 's':
		return `"` + c.Text + `"`
	case 'n':
		return exact(c.Number())
	}
	return "nil"
}

// Bytecode lists what the game runs, one line for each instruction: its number, the line in the original script (0 if that was left out),
// the instruction, and what it does.
func (f *Function) Bytecode() string {
	var b strings.Builder
	f.bytecode(&b, "main")
	return b.String()
}

func (f *Function) bytecode(out *strings.Builder, path string) {
	vararg := ""
	if f.VarArg != 0 {
		vararg = ", vararg"
	}
	fmt.Fprintf(out, "\n== function %s (line %d, params %d%s, %d instrs)\n", path, f.Line, f.Params, vararg, len(f.Code))
	for pc, i := range f.Code {
		line := int32(0)
		if pc < len(f.Lines) {
			line = f.Lines[pc]
		}
		fmt.Fprintf(out, "  %4d [%4d] %-9s %s\n", pc, line, i.Op(), f.explain(pc, i))
	}
	for i, p := range f.P {
		p.bytecode(out, fmt.Sprintf("%s/%d", path, i))
	}
}

// register is a register's name: the local variable's, if the script still has those.
func (f *Function) register(r, pc int) string {
	n := 0
	for _, l := range f.Locals {
		if int(l.From) <= pc && pc < int(l.To) {
			if n == r && l.Name != nil {
				return *l.Name
			}
			n++
		}
	}
	return fmt.Sprintf("r%d", r)
}

func (f *Function) upvalue(n int) string {
	if n < len(f.Ups) && f.Ups[n] != nil {
		return *f.Ups[n]
	}
	return strconv.Itoa(n)
}

func (f *Function) explain(pc int, i Ins) string {
	reg := func(r int) string { return f.register(r, pc) }
	val := func(x int) string {
		if x >= firstConst {
			return f.K[x-firstConst].exact()
		}
		return reg(x)
	}
	a, b, c, op := i.A(), i.B(), i.C(), i.Op()
	switch op {
	case Move:
		return reg(a) + " = " + reg(b)
	case LoadK:
		return reg(a) + " = " + f.K[i.Bx()].exact()
	case LoadBool:
		skip := ""
		if c != 0 {
			skip = " ; skip"
		}
		return fmt.Sprintf("%s = %t%s", reg(a), b != 0, skip)
	case LoadNil:
		return fmt.Sprintf("%s..r%d = nil", reg(a), b)
	case GetUpval:
		return fmt.Sprintf("%s = up[%s]", reg(a), f.upvalue(b))
	case SetUpval:
		return fmt.Sprintf("up[%s] = %s", f.upvalue(b), reg(a))
	case GetGlobal:
		return reg(a) + " = " + f.K[i.Bx()].Text
	case SetGlobal:
		return f.K[i.Bx()].Text + " = " + reg(a)
	case GetTable:
		return fmt.Sprintf("%s = %s[%s]", reg(a), reg(b), val(c))
	case SetTable:
		return fmt.Sprintf("%s[%s] = %s", reg(a), val(b), val(c))
	case NewTable:
		return reg(a) + " = {}"
	case Self:
		return fmt.Sprintf("%s = %s:%s", reg(a), reg(b), val(c))
	case Add, Sub, Mul, Div, Pow:
		return fmt.Sprintf("%s = %s %s %s", reg(a), val(b), arithmetic[op], val(c))
	case Unm:
		return reg(a) + " = -" + reg(b)
	case Not:
		return reg(a) + " = not " + reg(b)
	case Concat:
		return fmt.Sprintf("%s = concat r%d..r%d", reg(a), b, c)
	case Jmp:
		return fmt.Sprintf("goto %d", pc+1+i.Jump())
	case Eq, Lt, Le:
		return fmt.Sprintf("if (%s %s %s) ~= %d then skip", val(b), arithmetic[op], val(c), a)
	case Test:
		return fmt.Sprintf("if %s ~= %d then skip else %s = %s", reg(b), c, reg(a), reg(b))
	case Call, TailCall:
		args, results := "varargs", "multi"
		if b > 0 {
			args = fmt.Sprintf("args r%d..+%d", a+1, b-1)
		}
		if c > 0 {
			results = strconv.Itoa(c - 1)
		}
		return fmt.Sprintf("%s(%s) -> %s", reg(a), args, results)
	case Return:
		if b > 0 {
			return fmt.Sprintf("return r%d..+%d", a, b-1)
		}
		return "return multi"
	case ForLoop:
		return fmt.Sprintf("forloop %s goto %d", reg(a), pc+1+i.Jump())
	case TForPrep:
		return fmt.Sprintf("tforprep %s goto %d", reg(a), pc+1+i.Jump())
	case TForLoop:
		return fmt.Sprintf("tforloop %s nres %d", reg(a), c)
	case Closure:
		return fmt.Sprintf("%s = closure #%d", reg(a), i.Bx())
	}
	return fmt.Sprintf("%s a=%d b=%d c=%d", op, a, b, c)
}
