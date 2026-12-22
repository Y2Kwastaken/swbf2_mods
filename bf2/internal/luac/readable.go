package luac

import (
	"fmt"
	"math"
	"regexp"
	"slices"
	"strconv"
	"strings"
)

// Readable lists a script so that it reads almost like Lua: registers are put together into expressions, branches stay as "if ... skip" and
// "goto". It is for reading only, and can be wrong in complicated places: Bytecode is exact.
func (f *Function) Readable() string {
	var out []string
	f.readable(&out, "")
	return strings.Join(out, "\n") + "\n"
}

func (c Const) readable() string {
	switch c.Kind {
	case 's':
		return `"` + strings.NewReplacer(`\`, `\\`, `"`, `\"`, "\n", `\n`).Replace(c.Text) + `"`
	case 'n':
		if v := c.Number(); v != math.Trunc(v) {
			return strconv.FormatFloat(v, 'g', 6, 64)
		} else {
			return strconv.FormatFloat(v, 'f', 0, 64)
		}
	}
	return "nil"
}

var identifier = regexp.MustCompile(`^[A-Za-z_][A-Za-z0-9_]*$`)

func (c Const) isName() bool { return c.Kind == 's' && identifier.MatchString(c.Text) }

const hidden = "\x00self" // the object that a method call hands on

// registers hold what each register stands for, in the order they were first set.
type registers struct {
	order []int
	text  map[int]string
}

func plain(r int) string { return fmt.Sprintf("r%d", r) }

func (r *registers) get(i int) string {
	if s, ok := r.text[i]; ok {
		return s
	}
	return plain(i)
}

func (r *registers) set(i int, s string) {
	if _, ok := r.text[i]; !ok {
		r.order = append(r.order, i)
	}
	r.text[i] = s
}

func (r *registers) drop(is func(int) bool) {
	r.order = slices.DeleteFunc(r.order, func(i int) bool {
		if is(i) {
			delete(r.text, i)
			return true
		}
		return false
	})
}

func (r *registers) list(from, to int) (out []string) {
	for i := from; i < to; i++ {
		out = append(out, r.get(i))
	}
	return out
}

func (f *Function) readable(lines *[]string, pad string) {
	say := func(format string, a ...any) { *lines = append(*lines, pad+fmt.Sprintf(format, a...)) }
	reg := &registers{text: map[int]string{}}
	for i := 0; i < int(f.Params); i++ {
		reg.set(i, fmt.Sprintf("p%d", i))
	}
	flush := func() {
		for _, i := range reg.order {
			if v := reg.text[i]; v != hidden && v != plain(i) && v != fmt.Sprintf("p%d", i) {
				say("  %s = %s", plain(i), v)
				reg.text[i] = plain(i)
			}
		}
	}
	targets := map[int]bool{}
	for pc, i := range f.Code {
		if o := i.Op(); o == Jmp || o == ForLoop || o == TForPrep {
			targets[pc+1+i.Jump()] = true
		}
	}
	val := func(x int) string {
		if x >= firstConst {
			return f.K[x-firstConst].readable()
		}
		return reg.get(x)
	}
	index := func(table string, x int) string {
		if x >= firstConst && f.K[x-firstConst].isName() {
			return table + "." + f.K[x-firstConst].Text
		}
		return table + "[" + val(x) + "]"
	}
	for pc, i := range f.Code {
		a, b, c, op := i.A(), i.B(), i.C(), i.Op()
		if targets[pc] {
			flush()
			say(" %d:", pc)
		}
		switch op {
		case Move:
			reg.set(a, reg.get(b))
		case LoadK:
			reg.set(a, f.K[i.Bx()].readable())
		case LoadBool:
			reg.set(a, strconv.FormatBool(b != 0))
		case LoadNil:
			for r := a; r <= b; r++ {
				reg.set(r, "nil")
			}
		case GetUpval:
			reg.set(a, "up_"+f.upvalue(b))
		case GetGlobal:
			reg.set(a, f.K[i.Bx()].Text)
		case GetTable:
			reg.set(a, index(reg.get(b), c))
		case SetGlobal:
			v := reg.get(a)
			say("%s = %s", f.K[i.Bx()].Text, v)
			if strings.HasPrefix(v, "{") || strings.HasPrefix(v, "function") {
				reg.set(a, f.K[i.Bx()].Text)
			}
		case SetUpval:
			say("up_%s = %s", f.upvalue(b), reg.get(a))
		case SetTable:
			t := reg.get(a)
			if !strings.HasPrefix(t, "{") || !strings.HasSuffix(t, "}") {
				say("%s = %s", index(t, b), val(c))
				break
			}
			key := "[" + val(b) + "]"
			if b >= firstConst && f.K[b-firstConst].isName() {
				key = f.K[b-firstConst].Text
			}
			reg.set(a, addTo(t, key+"="+val(c)))
		case NewTable:
			reg.set(a, "{}")
		case Self:
			method := reg.get(c)
			if c >= firstConst {
				method = f.K[c-firstConst].Text
			}
			reg.set(a, reg.get(b)+":"+method)
			reg.set(a+1, hidden)
		case Add, Sub, Mul, Div, Pow:
			reg.set(a, fmt.Sprintf("(%s %s %s)", val(b), arithmetic[op], val(c)))
		case Unm:
			reg.set(a, "-"+reg.get(b))
		case Not:
			reg.set(a, "not "+reg.get(b))
		case Concat:
			reg.set(a, strings.Join(reg.list(b, c+1), " .. "))
		case Jmp:
			flush()
			say("goto %d", pc+1+i.Jump())
		case Eq, Lt, Le:
			say("if %s(%s %s %s) skip", not(a != 0), val(b), arithmetic[op], val(c))
		case Test:
			say("if %s%s skip", not(c != 0), reg.get(b))
		case Call, TailCall:
			f.call(reg, say, op, a, b, c)
		case Return:
			if b != 1 || pc != len(f.Code)-1 {
				say("return %s", strings.Join(reg.list(a, a+b-1), ", "))
			}
		case ForLoop:
			flush()
			say("forloop r%d -> %d", a, pc+1+i.Jump())
		case TForLoop:
			flush()
			say("tforloop r%d n=%d", a, c+1)
		case TForPrep:
			flush()
			say("tforprep r%d -> %d", a, pc+1+i.Jump())
		case SetList, SetListO:
			n := 0
			if op == SetList {
				n = i.Bx()&31 + 1
			}
			t := reg.get(a)
			if !strings.HasPrefix(t, "{") {
				t = "{}"
			}
			reg.set(a, addTo(t, strings.Join(reg.list(a+1, a+n+1), ", ")))
			reg.drop(func(r int) bool { return r > a && r <= a+n })
		case Closure:
			say("-- function #%d:", i.Bx())
			f.P[i.Bx()].readable(lines, pad+"  ")
			reg.set(a, fmt.Sprintf("function#%d", i.Bx()))
		}
	}
}

func not(no bool) string {
	if no {
		return "not "
	}
	return ""
}

// addTo puts items into a table that is written out.
func addTo(table, items string) string {
	inside := table[1 : len(table)-1]
	if inside != "" && items != "" {
		inside += ", "
	}
	return "{" + inside + items + "}"
}

func (f *Function) call(reg *registers, say func(string, ...any), op Op, a, b, c int) {
	args := reg.list(a+1, a+b)
	if b == 0 {
		more := slices.Sorted(slices.Values(reg.order))
		for _, r := range more {
			if r > a {
				args = append(args, reg.get(r))
			}
		}
	}
	args = slices.DeleteFunc(args, func(s string) bool { return s == hidden })
	call := fmt.Sprintf("%s(%s)", reg.get(a), strings.Join(args, ", "))
	reg.drop(func(r int) bool { return r >= a })
	switch {
	case c == 1:
		say("%s", call)
	case c == 2 && op == Call: // (a value that may be used further down: it gets a name)
		say("r%d = %s", a, call)
		reg.set(a, plain(a))
	case c == 0 || c == 2:
		reg.set(a, call)
	default:
		var names []string
		for r := a; r < a+c-1; r++ {
			names = append(names, plain(r))
			reg.set(r, plain(r))
		}
		say("%s = %s", strings.Join(names, ", "), call)
	}
}
