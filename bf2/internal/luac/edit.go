package luac

import (
	"fmt"
	"slices"
	"strings"
)

// A call is found by its instructions: the global is loaded, each argument is a constant, the call comes straight after. Only calls like
// that are touched. Names stay in the constants of their function, one constant for each, so a name that is swapped keeps its old
// constant for the places that are left alone (the ReadDataFile calls).

// GlobalCall is a call of a global function that is made straight.
type GlobalCall struct {
	First, Last int // instructions: where the global is loaded, and the call
	Name        string
	Args        []Const
}

// Calls lists the straight calls in one function.
func (f *Function) Calls() []GlobalCall {
	var out []GlobalCall
	for pc, i := range f.Code {
		if i.Op() != GetGlobal {
			continue
		}
		c := GlobalCall{First: pc, Name: f.K[i.Bx()].Text}
		j := pc + 1
		for ; j < len(f.Code); j++ {
			y := f.Code[j]
			if y.Op() != LoadK || y.A() != i.A()+1+len(c.Args) {
				break
			}
			c.Args = append(c.Args, f.K[y.Bx()])
		}
		if j < len(f.Code) && f.Code[j].Op() == Call && f.Code[j].A() == i.A() && f.Code[j].B() == len(c.Args)+1 {
			c.Last = j
			out = append(out, c)
		}
	}
	return out
}

// Texts are the arguments that are texts ("" for others).
func (c GlobalCall) Texts() []string {
	out := make([]string, len(c.Args))
	for i, a := range c.Args {
		out[i] = a.Text
	}
	return out
}

// Reads says whether the call reads this file (ReadDataFile, upper or lower case, / or \).
func (c GlobalCall) Reads(file string) bool {
	return c.Name == "ReadDataFile" && len(c.Args) > 0 && c.Args[0].Kind == 's' && same(c.Args[0].Text, file)
}

func same(a, b string) bool {
	norm := func(s string) string { return strings.ToLower(strings.ReplaceAll(s, "/", "\\")) }
	return norm(a) == norm(b)
}

// constant is the number of a text in the function, added at the end if it is not there.
func (f *Function) constant(s string) int {
	for i, k := range f.K {
		if k.Kind == 's' && k.Text == s {
			return i
		}
	}
	f.K = append(f.K, Const{Kind: 's', Text: s})
	return len(f.K) - 1
}

// SwapNames loads another text wherever the script loads one of these (old to new), except as an argument of a ReadDataFile call. It
// gives back how many places changed, by the old name.
func (f *Function) SwapNames(names map[string]string) map[string]int {
	done := map[string]int{}
	for _, fn := range f.All() {
		skip := map[int]bool{}
		for _, c := range fn.Calls() {
			if c.Name == "ReadDataFile" {
				for pc := c.First; pc <= c.Last; pc++ {
					skip[pc] = true
				}
			}
		}
		for pc, i := range fn.Code {
			if i.Op() != LoadK || skip[pc] {
				continue
			}
			k := fn.K[i.Bx()]
			if to, ok := names[k.Text]; ok && k.Kind == 's' {
				fn.Code[pc] = i.withBx(fn.constant(to))
				done[k.Text]++
			}
		}
	}
	return done
}

// insert puts instructions before instruction `at`; every jump that goes over that place is made longer.
func (f *Function) insert(at int, add ...Ins) {
	n := len(add)
	for pc, i := range f.Code {
		switch i.Op() {
		case Jmp, ForLoop, TForPrep:
			target := pc + 1 + i.Jump()
			if pc < at && at <= target {
				f.Code[pc] = i.withBx(i.Bx() + n)
			} else if target < at && at <= pc {
				f.Code[pc] = i.withBx(i.Bx() - n)
			}
		}
	}
	f.Code = slices.Insert(f.Code, at, add...)
	if len(f.Lines) > 0 {
		f.Lines = slices.Insert(f.Lines, at, slices.Repeat([]int32{f.Lines[max(at-1, 0)]}, n)...)
	}
	for i := range f.Locals {
		l := &f.Locals[i]
		if int(l.From) >= at {
			l.From += int32(n)
		}
		if int(l.To) >= at {
			l.To += int32(n)
		}
	}
}

func (f *Function) findRead(file string) (*Function, GlobalCall, error) {
	for _, fn := range f.All() {
		for _, c := range fn.Calls() {
			if c.Reads(file) {
				return fn, c, nil
			}
		}
	}
	return nil, GlobalCall{}, fmt.Errorf("no ReadDataFile of %s", file)
}

// ReadNames adds names to the ReadDataFile call of a file, the ones it has not got.
func (f *Function) ReadNames(file string, names []string) error {
	fn, c, err := f.findRead(file)
	if err != nil {
		return err
	}
	have := c.Texts()
	base := fn.Code[c.First].A() + 1 + len(c.Args)
	var add []Ins
	for _, n := range names {
		if !slices.Contains(have, n) {
			add = append(add, insBx(LoadK, base+len(add), fn.constant(n)))
		}
	}
	if len(add) == 0 {
		return nil
	}
	fn.insert(c.Last, add...)
	call := &fn.Code[c.Last+len(add)]
	*call = ins(Call, call.A(), call.B()+len(add), call.C())
	fn.needs(base + len(add) + 1)
	return nil
}

// ReadAfter adds a ReadDataFile of another file straight after the call that reads `file`, unless it is there.
func (f *Function) ReadAfter(file, other string) error {
	fn, c, err := f.findRead(file)
	if err != nil {
		return err
	}
	reg := fn.Code[c.First].A()
	global := fn.constant("ReadDataFile")
	for _, c := range fn.Calls() {
		if c.Name == "ReadDataFile" && len(c.Args) == 1 && c.Args[0].Text == other {
			return nil
		}
	}
	fn.insert(c.Last+1, insBx(GetGlobal, reg, global), insBx(LoadK, reg+1, fn.constant(other)), ins(Call, reg, 2, 1))
	fn.needs(reg + 2)
	return nil
}

func (f *Function) needs(registers int) { f.MaxStack = byte(max(int(f.MaxStack), min(registers, 255))) }
