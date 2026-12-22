package haxe

import (
	"fmt"
	"math/big"
	"regexp"
	"strings"
)

// Lua 5.0 from Haxe's Lua output, which has the syntax of 5.1. It works on tokens, so texts and comments are never touched:
//
//	#x            -> BF2HX_len(x)
//	... (a value) -> unpack(arg)
//	return function() .. end(..)  -> brackets around the function (a Haxe bug)
//
// Anything else that 5.0 cannot read stops the build with its line number. Missing library functions are in shim.lua. The program also
// gets its own environment: its classes cannot clash with the game's globals (both have an "Objective", say), and Lua 5.0's limits of
// 200 locals and 32 outside locals in a function are not hit by having many classes.

const environment = "setfenv(1, setmetatable({}, { __index = _G })); "

type kind int

const (
	none kind = iota
	space
	comment
	long
	str
	num
	name
	op
)

type token struct {
	kind  kind
	text  string
	line  int
	after string // written after it
}

func isDigit(c byte) bool  { return c >= '0' && c <= '9' }
func isLetter(c byte) bool { return c == '_' || c|0x20 >= 'a' && c|0x20 <= 'z' }
func isHex(c byte) bool    { return isDigit(c) || c|0x20 >= 'a' && c|0x20 <= 'f' }
func isSpace(c byte) bool  { return c == ' ' || c >= '\t' && c <= '\r' }

// longBracket is the length of a [[ ]] or [=[ ]=] text at the start of s, or 0.
func longBracket(s string) int {
	n := 1
	for n < len(s) && s[n] == '=' {
		n++
	}
	if s == "" || s[0] != '[' || n >= len(s) || s[n] != '[' {
		return 0
	}
	end := "]" + s[1:n] + "]"
	if i := strings.Index(s[n+1:], end); i >= 0 {
		return n + 1 + i + len(end)
	}
	return 0
}

func while(s string, i int, is func(byte) bool) int {
	for i < len(s) && is(s[i]) {
		i++
	}
	return i
}

// number is the length of a number at the start of s, or 0.
func number(s string) int {
	if len(s) > 2 && s[0] == '0' && s[1]|0x20 == 'x' && isHex(s[2]) {
		return while(s, 2, isHex)
	}
	i := while(s, 0, isDigit)
	switch {
	case i > 0 && i < len(s) && s[i] == '.':
		i = while(s, i+1, isDigit)
	case i == 0 && len(s) > 1 && s[0] == '.' && isDigit(s[1]):
		i = while(s, 1, isDigit)
	}
	if i == 0 {
		return 0
	}
	if i < len(s) && s[i]|0x20 == 'e' {
		j := i + 1
		if j < len(s) && (s[j] == '+' || s[j] == '-') {
			j++
		}
		if j < len(s) && isDigit(s[j]) {
			return while(s, j, isDigit)
		}
	}
	return i
}

func quoted(s string) int {
	for i := 1; i < len(s); i++ {
		switch s[i] {
		case '\\':
			i++
		case s[0]:
			return i + 1
		}
	}
	return 0
}

var longOps = []string{"...", "..", "==", "~=", "<=", ">=", "<<", ">>", "//", "::"}

// next is the kind and the length of the token at the start of s.
func next(s string) (kind, int) {
	c := s[0]
	if isSpace(c) {
		return space, while(s, 0, isSpace)
	}
	if strings.HasPrefix(s, "--") {
		if n := longBracket(s[2:]); n > 0 {
			return comment, 2 + n
		}
		if i := strings.IndexByte(s, '\n'); i >= 0 {
			return comment, i
		}
		return comment, len(s)
	}
	if n := longBracket(s); n > 0 {
		return long, n
	}
	if c == '"' || c == '\'' {
		return str, quoted(s)
	}
	if n := number(s); n > 0 {
		return num, n
	}
	if isLetter(c) {
		return name, while(s, 0, func(c byte) bool { return isLetter(c) || isDigit(c) })
	}
	for _, o := range longOps {
		if strings.HasPrefix(s, o) {
			return op, len(o)
		}
	}
	if strings.IndexByte("+-*/^%#=<>()[]{};:,.&|~", c) >= 0 {
		return op, 1
	}
	return none, 0
}

func tokens(src string) ([]*token, error) {
	var out []*token
	line := 1
	for p := 0; p < len(src); {
		k, n := next(src[p:])
		if n == 0 {
			return nil, fmt.Errorf("line %d: cannot read %q", line, src[p:min(p+20, len(src))])
		}
		t := src[p : p+n]
		out = append(out, &token{kind: k, text: t, line: line})
		line += strings.Count(t, "\n")
		p += n
	}
	return out, nil
}

var end = &token{}

// code is the tokens without spaces and comments.
type code []*token

func (c code) at(n int) *token {
	if n < 0 || n >= len(c) {
		return end
	}
	return c[n]
}

func (c code) is(n int, k kind, texts ...string) bool {
	t := c.at(n)
	if t.kind != k {
		return false
	}
	for _, x := range texts {
		if t.text == x {
			return true
		}
	}
	return len(texts) == 0
}

func (c code) fail(n int, format string, a ...any) error {
	return fmt.Errorf("line %d: "+format, append([]any{c.at(n).line}, a...)...)
}

// closing is the bracket that closes the one at n.
func (c code) closing(n int) (int, error) {
	depth := 0
	for ; n < len(c); n++ {
		if c.is(n, op, "(", "[", "{") {
			depth++
		} else if c.is(n, op, ")", "]", "}") {
			depth--
		}
		if depth == 0 {
			return n, nil
		}
	}
	return 0, c.fail(n-1, "unbalanced bracket")
}

// operandEnd is the last token of the value that starts at n.
func (c code) operandEnd(n int) (e int, err error) {
	e = n
	if c.is(n, op, "(", "{") {
		if e, err = c.closing(n); err != nil {
			return 0, err
		}
	}
	for {
		switch {
		case c.is(e+1, op, ".", ":"):
			e += 2
		case c.is(e+1, op, "(", "[", "{"):
			if e, err = c.closing(e + 1); err != nil {
				return 0, err
			}
		case c.is(e+1, str), c.is(e+1, long):
			e++
		default:
			return e, nil
		}
	}
}

// parameter says whether the ... at n belongs to "function name(a, ...)", where it stays; anywhere else it is a value.
func (c code) parameter(n int) bool {
	b := n - 1
	for c.is(b, name) || c.is(b, op, ",") {
		b--
	}
	f := b - 1
	for !c.is(f, name, "function") && (c.is(f, name) || c.is(f, op, ".", ":")) {
		f--
	}
	return c.is(b, op, "(") && c.is(f, name, "function") && c.is(n+1, op, ")")
}

// newEscape says whether a text has an escape that came after 5.0 (\x, \z, \u).
func newEscape(s string) bool {
	for i := 0; i+1 < len(s); i++ {
		if s[i] == '\\' {
			i++
			if s[i] == 'x' || s[i] == 'z' || s[i] == 'u' {
				return true
			}
		}
	}
	return false
}

var mainLocals = regexp.MustCompile(`(?m)^local (\w+ = _hx_e\(\))`)

// Convert turns Haxe's Lua into Lua 5.0.
func Convert(src string) (string, error) {
	all, err := tokens(src)
	if err != nil {
		return "", err
	}
	var c code
	for _, t := range all {
		if t.kind != space && t.kind != comment {
			c = append(c, t)
		}
	}
	for n, t := range c {
		switch t.kind {
		case op:
			switch t.text {
			case "#":
				e, err := c.operandEnd(n + 1)
				if err != nil {
					return "", err
				}
				t.text = "BF2HX_len("
				c.at(e).after += ")"
			case "...":
				if !c.parameter(n) {
					t.text = "unpack(arg)"
				}
			case "%", "//", "&", "|", "~", "<<", ">>", "::":
				return "", c.fail(n, "Lua 5.0 has no '%s' operator", t.text)
			}
		case name:
			if t.text == "goto" && c.is(n+1, name) {
				return "", c.fail(n, "Lua 5.0 has no goto")
			}
			if t.text == "_hx_bit" && c.is(n+1, op, ".", "=") {
				return "", c.fail(n, "bit operations (& | ^ ~ << >>) are not available in the game")
			}
		case num:
			if len(t.text) > 2 && t.text[1]|0x20 == 'x' {
				v, _ := new(big.Int).SetString(t.text[2:], 16)
				t.text = v.String()
			}
		case long:
			if strings.HasPrefix(t.text, "[=") {
				return "", c.fail(n, "Lua 5.0 has no [=[ strings")
			}
		case str:
			if newEscape(t.text) {
				return "", c.fail(n, "string escape Lua 5.0 cannot read")
			}
		}
	}
	// Haxe can write "return function() ... end(...)", which no Lua reads without brackets
	var blocks []int
	for n, t := range c {
		if c.is(n, name, "function", "if", "do", "repeat") {
			blocks = append(blocks, n)
		} else if c.is(n, name, "end", "until") && len(blocks) > 0 {
			start := blocks[len(blocks)-1]
			blocks = blocks[:len(blocks)-1]
			if c.is(start, name, "function") && c.is(start-1, name, "return") && c.is(n+1, op, "(") {
				c[start].text, t.text = "(function", "end)"
			}
		}
	}
	var b strings.Builder
	for _, t := range all {
		b.WriteString(t.text)
		b.WriteString(t.after)
	}
	out := environment + mainLocals.ReplaceAllString(b.String(), "$1")
	return strings.NewReplacer(
		// StringTools.startsWith and endsWith: texts have no methods in Lua 5.0
		"return s:sub(1, BF2HX_len(start)) == start", "return _G.string.sub(s, 1, BF2HX_len(start)) == start",
		"s:sub(-BF2HX_len(_end)) == _end", "_G.string.sub(s, -BF2HX_len(_end)) == _end",
		// an error from Haxe is a table; the game can only print text
		"if not success then _G.error(err) end", "if not success then _G.error(_G.tostring(err)) end",
	).Replace(out), nil
}
