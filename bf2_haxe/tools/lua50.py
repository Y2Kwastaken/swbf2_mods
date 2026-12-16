"""Turn Haxe's Lua output (5.1 syntax) into Lua 5.0, which the game runs.
Works on tokens, so strings and comments are never touched:
    #x            -> BF2HX_len(x)
    ... (a value) -> unpack(arg)
    return function() .. end(..)  -> brackets around the function (a Haxe bug)
Anything else 5.0 cannot read stops the build with its line number.
Missing library functions are in shim.lua. The program also gets its own
environment: its classes cannot clash with the game's globals (both have e.g.
"Objective"), and Lua 5.0's limits of 200 locals and 32 outside locals per
function are not hit by having many classes.    lua50.py in.lua out.lua"""
import re, sys

TOKEN = re.compile(r"""
  (?P<space>\s+)
 |(?P<comment>--\[(?P<c>=*)\[.*?\](?P=c)\]|--[^\n]*)
 |(?P<long>\[(?P<l>=*)\[.*?\](?P=l)\])
 |(?P<str>"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*')
 |(?P<num>0[xX][0-9a-fA-F]+|(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?)
 |(?P<name>[A-Za-z_]\w*)
 |(?P<op>\.\.\.|\.\.|==|~=|<=|>=|<<|>>|//|::|[-+*/^%\#=<>()\[\]{};:,.&|~])
""", re.X | re.S)

ENVIRONMENT = "setfenv(1, setmetatable({}, { __index = _G })); "

class Unsupported(Exception): pass

def convert(src):
    toks, p = [], 0
    while p < len(src):
        m = TOKEN.match(src, p)
        if not m: raise Unsupported("line %d: cannot read %r" % (src.count("\n", 0, p) + 1, src[p:p+20]))
        toks.append([m.lastgroup if m.lastgroup not in "cl" else ("comment" if m["comment"] else "long"), m[0], src.count("\n", 0, p) + 1]); p = m.end()
    code = [i for i, t in enumerate(toks) if t[0] not in ("space", "comment")]
    at = {i: n for n, i in enumerate(code)}
    def tok(n): return toks[code[n]] if 0 <= n < len(code) else ["end", "", 0]
    def fail(n, what): raise Unsupported("line %d: %s" % (tok(n)[2], what))

    def operand_end(n):                # last token of the value that starts at n
        def close(n):
            depth = 0
            while n < len(code):
                v = tok(n)[1] if tok(n)[0] == "op" else ""
                depth += v in ("(", "[", "{") and v != ""
                depth -= v in (")", "]", "}") and v != ""
                if depth == 0: return n
                n += 1
            fail(n - 1, "unbalanced bracket")
        e = close(n) if tok(n)[1] in ("(", "{") else n
        while True:
            k, v, _ = tok(e + 1)
            if k == "op" and v in (".", ":"): e += 2
            elif k == "op" and v in ("(", "[", "{"): e = close(e + 1)
            elif k in ("str", "long"): e += 1
            else: return e

    before, after = {}, {}
    for n, i in enumerate(code):
        kind, v, _ = toks[i]
        if kind == "op":
            if v == "#":
                e = operand_end(n + 1)
                toks[i][1] = "BF2HX_len("; after[code[e]] = after.get(code[e], "") + ")"
            elif v == "...":
                # in "function name(a, ...)" it stays; anywhere else it is a value
                b = n - 1
                while tok(b)[0] == "name" or tok(b)[1] == ",": b -= 1
                f = b - 1
                while tok(f)[1] != "function" and (tok(f)[0] == "name" or tok(f)[1] in (".", ":")): f -= 1
                if not (tok(b)[1] == "(" and tok(f)[1] == "function" and tok(n + 1)[1] == ")"):
                    toks[i][1] = "unpack(arg)"
            elif v in ("%", "//", "&", "|", "~", "<<", ">>", "::"): fail(n, "Lua 5.0 has no %r operator" % v)
        elif kind == "name":
            if v == "goto" and tok(n + 1)[0] == "name": fail(n, "Lua 5.0 has no goto")
            if v == "_hx_bit" and tok(n + 1)[1] in (".", "="):
                fail(n, "bit operations (& | ^ ~ << >>) are not available in the game")
        elif kind == "num" and v[:2] in ("0x", "0X"): toks[i][1] = str(int(v, 16))
        elif kind == "long" and v.startswith("[="): fail(n, "Lua 5.0 has no [=[ strings")
        elif kind == "str" and re.search(r"(?<!\\)(?:\\\\)*\\[xzu]", v): fail(n, "string escape Lua 5.0 cannot read")
    # Haxe can write "return function() ... end(...)", which no Lua reads without brackets
    blocks = []
    for n, i in enumerate(code):
        v = toks[i][1] if toks[i][0] == "name" else ""
        if v in ("function", "if", "do", "repeat"): blocks.append(n)
        elif v in ("end", "until") and blocks:
            start = blocks.pop()
            if tok(start)[1] == "function" and tok(start - 1)[1] == "return" and tok(n + 1)[1] == "(":
                toks[code[start]][1] = "(function"; toks[i][1] = "end)"
    out = "".join(t[1] + after.get(i, "") for i, t in enumerate(toks))
    out = ENVIRONMENT + re.sub(r"^local (?=\w+ = _hx_e\(\))", "", out, flags=re.M)
    # StringTools.startsWith and endsWith: strings have no methods in Lua 5.0
    out = out.replace("return s:sub(1, BF2HX_len(start)) == start", "return _G.string.sub(s, 1, BF2HX_len(start)) == start")
    out = out.replace("s:sub(-BF2HX_len(_end)) == _end", "_G.string.sub(s, -BF2HX_len(_end)) == _end")
    # an error from Haxe is a table; the game can only print text
    return out.replace("if not success then _G.error(err) end", "if not success then _G.error(_G.tostring(err)) end")

if __name__ == "__main__":
    try: open(sys.argv[2], "w").write(convert(open(sys.argv[1]).read()))
    except Unsupported as e: sys.exit("!! %s: %s" % (sys.argv[1], e))
