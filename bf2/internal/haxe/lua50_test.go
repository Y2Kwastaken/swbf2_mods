package haxe

import (
	"strings"
	"testing"
)

func TestConvert(t *testing.T) {
	for in, want := range map[string]string{
		`x = #list`:                        `x = BF2HX_len(list)`,
		`x = #a.b[c + #d].e(f, g):h() + 1`: `x = BF2HX_len(a.b[c + BF2HX_len(d)].e(f, g):h()) + 1`,
		`x = #{1, 2}`:                      `x = BF2HX_len({1, 2})`,
		`function a.b:c(d, ...) return f(...) end`:   `function a.b:c(d, ...) return f(unpack(arg)) end`,
		`local f = function(...) t = {...} end`:      `local f = function(...) t = {unpack(arg)} end`,
		`x = 0xff + 1.5e+3 + .5`:                     `x = 255 + 1.5e+3 + .5`,
		`s = "#... % 0x10" -- #x ... %`:              `s = "#... % 0x10" -- #x ... %`,
		`s = 'it\'s #x' .. [[ #y ]]`:                 `s = 'it\'s #x' .. [[ #y ]]`,
		`return function() if a then b() end end(1)`: `return (function() if a then b() end end)(1)`,
		"local A = _hx_e()\n\tlocal B = _hx_e()":     "A = _hx_e()\n\tlocal B = _hx_e()",
	} {
		got, err := Convert(in)
		if got = strings.TrimPrefix(got, environment); err != nil || got != want {
			t.Errorf("%s\n  became %s (%v)\n  not    %s", in, got, err, want)
		}
	}
}

func TestCannotConvert(t *testing.T) {
	for _, bad := range []string{"x = a % b", "x = a // b", "x = a & b", "goto done", "::done::", `s = "\x41"`, "s = [=[ a ]=]", "x = #(1",
		"_hx_bit.band(1, 2)", "x = $"} {
		_, err := Convert("\n\n" + bad)
		if err == nil || !strings.HasPrefix(err.Error(), "line 3: ") {
			t.Errorf("%s: %v", bad, err)
		}
	}
}
