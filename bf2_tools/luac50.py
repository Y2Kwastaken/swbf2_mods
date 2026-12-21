"""Reads and writes compiled Lua 5.0 scripts (the game's: little endian, 32-bit floats), and makes the few changes
that a patch of a mission needs, without the script's source.

    luac50.py <script.luac>            what the missions's ReadDataFile, AddUnitClass... calls say, one line each

In code (see `bfx_cis_plus/src` for what asks for it):

    f = parse(data)                              # the main function, with its functions inside (`f["p"]`)
    swap_names(f, {"cis_inf_recon": "cis_inf_bx_commando"})     # every use except in ReadDataFile calls
    read_names(f, r"side\\bfx\\cis.lvl", ["cis_inf_marine"])    # more names for a ReadDataFile of that file
    read_after(f, r"side\\bfx\\cis.lvl", "bfx_cis_plus_bx.lvl") # a ReadDataFile of another file right after it
    data = dump(f)                               # `dump(parse(x)) == x` for every script of the game

A call is found by its instructions: the global is loaded, each argument is a constant, the call comes straight after.
Only calls like that are touched. Instructions are added with the jumps around them put right. Names stay in the
constants of their function, one constant for each, so a name that is swapped keeps its old constant for the places
that were left alone (the ReadDataFile calls).
"""
import struct, sys

OPS = ["MOVE", "LOADK", "LOADBOOL", "LOADNIL", "GETUPVAL", "GETGLOBAL", "GETTABLE", "SETGLOBAL", "SETUPVAL", "SETTABLE",
       "NEWTABLE", "SELF", "ADD", "SUB", "MUL", "DIV", "POW", "UNM", "NOT", "CONCAT", "JMP", "EQ", "LT", "LE", "TEST",
       "CALL", "TAILCALL", "RETURN", "FORLOOP", "TFORLOOP", "TFORPREP", "SETLIST", "SETLISTO", "CLOSE", "CLOSURE"]
OP = {name: i for i, name in enumerate(OPS)}
JUMPS = (OP["JMP"], OP["FORLOOP"], OP["TFORPREP"])


class Reader:
    def __init__(s, b, p=0): s.b, s.p = b, p
    def byte(s): v = s.b[s.p]; s.p += 1; return v
    def int(s): v = struct.unpack_from("<i", s.b, s.p)[0]; s.p += 4; return v
    def raw(s, n): v = s.b[s.p:s.p + n]; s.p += n; return v
    def str(s):
        n = struct.unpack_from("<I", s.b, s.p)[0]; s.p += 4
        if n == 0: return None
        v = s.b[s.p:s.p + n - 1]; s.p += n; return v.decode("latin1")


def _func(r):
    f = {"source": r.str(), "line": r.int(), "nups": r.byte(), "np": r.byte(), "va": r.byte(), "ms": r.byte()}
    f["lines"] = [r.int() for _ in range(r.int())]
    f["locals"] = [[r.str(), r.int(), r.int()] for _ in range(r.int())]
    f["ups"] = [r.str() for _ in range(r.int())]
    k = []
    for _ in range(r.int()):
        t = r.byte()
        if t == 3: k.append(("n", r.raw(4)))                     # the bytes: a number is not changed here
        elif t == 4: k.append(("s", r.str()))
        elif t == 0: k.append(("nil", None))
        else: raise ValueError("constant of type %d" % t)
    f["k"] = k
    f["p"] = [_func(r) for _ in range(r.int())]
    f["code"] = [struct.unpack_from("<I", r.raw(4))[0] for _ in range(r.int())]
    return f


def parse(b):
    """The script as a tree of functions. `["header"]` is the first 18 bytes, which every function shares, `["tail"]` what follows the script."""
    if b[:4] != b"\x1bLua" or b[4] != 0x50: raise ValueError("not a compiled Lua 5.0 script")
    r = Reader(b, 18)
    f = _func(r)
    f["header"] = b[:18]
    f["tail"] = b[r.p:]                       # the munger leaves a zero byte here
    return f


def _s(v): return struct.pack("<I", 0) if v is None else struct.pack("<I", len(v) + 1) + v.encode("latin1") + b"\0"


def _dump(f, o):
    o.append(_s(f["source"])); o.append(struct.pack("<i", f["line"])); o.append(bytes([f["nups"], f["np"], f["va"], f["ms"]]))
    o.append(struct.pack("<i", len(f["lines"]))); o += [struct.pack("<i", x) for x in f["lines"]]
    o.append(struct.pack("<i", len(f["locals"])))
    for n, a, e in f["locals"]: o += [_s(n), struct.pack("<ii", a, e)]
    o.append(struct.pack("<i", len(f["ups"]))); o += [_s(x) for x in f["ups"]]
    o.append(struct.pack("<i", len(f["k"])))
    for t, v in f["k"]:
        if t == "n": o += [b"\x03", v]
        elif t == "s": o += [b"\x04", _s(v)]
        else: o.append(b"\x00")
    o.append(struct.pack("<i", len(f["p"])))
    for p in f["p"]: _dump(p, o)
    o.append(struct.pack("<i", len(f["code"]))); o += [struct.pack("<I", x) for x in f["code"]]


def dump(f):
    o = [f["header"]]; _dump(f, o); o.append(f["tail"]); return b"".join(o)


def ins(op, a=0, b=0, c=0): return OP[op] | (c << 6) | (b << 15) | (a << 24)
def ins_bx(op, a, bx): return OP[op] | (bx << 6) | (a << 24)
def fields(i): return {"op": i & 0x3f, "c": (i >> 6) & 0x1ff, "b": (i >> 15) & 0x1ff, "a": (i >> 24) & 0xff, "bx": (i >> 6) & 0x3ffff}
def with_bx(i, bx): return (i & ~(0x3ffff << 6)) | (bx << 6)


def functions(f):
    """Each function of the tree, the main one first."""
    yield f
    for p in f["p"]: yield from functions(p)


def const(f, s):
    """The index of the string constant `s` in the function, added at the end if it is not there."""
    for i, (t, v) in enumerate(f["k"]):
        if t == "s" and v == s: return i
    f["k"].append(("s", s)); return len(f["k"]) - 1


def calls(f):
    """(first pc, last pc, global, [argument constants or None]) of each call of a global that is made straight: the global
    is loaded, the arguments are constants in the registers after it, and the call follows with nothing between."""
    code, out = f["code"], []
    for pc, i in enumerate(code):
        x = fields(i)
        if x["op"] != OP["GETGLOBAL"]: continue
        name, reg, args, j = f["k"][x["bx"]][1], x["a"], [], pc + 1
        while j < len(code):
            y = fields(code[j])
            if y["op"] == OP["LOADK"] and y["a"] == reg + 1 + len(args): args.append(f["k"][y["bx"]]); j += 1
            else: break
        if j < len(code):
            y = fields(code[j])
            if y["op"] == OP["CALL"] and y["a"] == reg and y["b"] == len(args) + 1:
                out.append((pc, j, name, [v if t == "s" else None for t, v in args])); continue
    return out


def _spans(f):
    """The places of the ReadDataFile calls: [(first pc, call pc)]."""
    return [(a, b) for a, b, n, args in calls(f) if n == "ReadDataFile"]


def swap_names(f, names):
    """Where a function loads one of the strings in `names` (a dict, old to new) anywhere but as an argument of a ReadDataFile
    call, it loads the new one. Gives back how many places changed, by name."""
    done = {n: 0 for n in names}
    for fn in functions(f):
        skip = {pc for a, b in _spans(fn) for pc in range(a, b + 1)}
        for pc, i in enumerate(fn["code"]):
            x = fields(i)
            if x["op"] != OP["LOADK"] or pc in skip: continue
            t, v = fn["k"][x["bx"]]
            if t == "s" and v in names:
                fn["code"][pc] = with_bx(i, const(fn, names[v])); done[v] += 1
    return done


def _insert(f, at, new):
    """Puts the instructions `new` before instruction `at`; every jump that goes over that place is made longer."""
    n, code = len(new), f["code"]
    for pc, i in enumerate(code):
        x = fields(i)
        if x["op"] in JUMPS:
            target = pc + 1 + x["bx"] - 131071
            if (pc < at <= target) or (target < at <= pc):    # crosses the new instructions
                shift = n if pc < at else -n
                code[pc] = with_bx(i, x["bx"] + shift)
    f["code"] = code[:at] + new + code[at:]
    if f["lines"]: f["lines"] = f["lines"][:at] + [f["lines"][max(at - 1, 0)]] * n + f["lines"][at:]
    for l in f["locals"]:
        if l[1] >= at: l[1] += n
        if l[2] >= at: l[2] += n


def _find_read(f, file):
    for fn in functions(f):
        for a, b, name, args in calls(fn):
            if name == "ReadDataFile" and args and args[0] and args[0].lower().replace("/", "\\") == file.lower():
                return fn, a, b, args
    return None


def read_names(f, file, names):
    """More names in the ReadDataFile call of `file` (`SIDE\\BFX\\cis.lvl`), the ones it has not got. Gives back what it added."""
    found = _find_read(f, file)
    if not found: raise KeyError("no ReadDataFile of %s" % file)
    fn, a, b, args = found
    new = [n for n in names if n not in args]
    if not new: return []
    reg = fields(fn["code"][a])["a"]
    base = reg + 1 + len(args)
    _insert(fn, b, [ins_bx("LOADK", base + i, const(fn, n)) for i, n in enumerate(new)])
    c = b + len(new)
    x = fields(fn["code"][c])
    fn["code"][c] = ins("CALL", x["a"], x["b"] + len(new), x["c"])
    fn["ms"] = max(fn["ms"], base + len(new) + 1)
    return new


def read_after(f, file, other, name_args=()):
    """A `ReadDataFile(other)` straight after the call that reads `file`. Gives back whether it was added (not if it is there)."""
    found = _find_read(f, file)
    if not found: raise KeyError("no ReadDataFile of %s" % file)
    fn, a, b, args = found
    reg = fields(fn["code"][a])["a"]
    glob = const(fn, "ReadDataFile")
    for a2, b2, name, args2 in calls(fn):
        if name == "ReadDataFile" and args2 == [other]: return False
    _insert(fn, b + 1, [ins_bx("GETGLOBAL", reg, glob), ins_bx("LOADK", reg + 1, const(fn, other)), ins("CALL", reg, 2, 1)])
    fn["ms"] = max(fn["ms"], reg + 2)
    return True


def listing(f):
    """Lines of text: each ReadDataFile, SetupTeams, AddUnitClass, SetHeroClass call that is made straight, and the
    unit names that a SetupTeams call loads."""
    out = []
    for fn in functions(f):
        code = fn["code"]
        for pc, i in enumerate(code):
            x = fields(i)
            if x["op"] != OP["GETGLOBAL"]: continue
            name = fn["k"][x["bx"]][1]
            if name not in ("ReadDataFile", "AddUnitClass", "SetHeroClass", "SetupTeams"): continue
            j = pc + 1
            while j < len(code) and fields(code[j])["op"] != OP["CALL"]: j += 1
            strs = [fn["k"][fields(code[q])["bx"]][1] for q in range(pc + 1, j) if fields(code[q])["op"] == OP["LOADK"] and fn["k"][fields(code[q])["bx"]][0] == "s"]
            out.append("%s(%s)" % (name, ", ".join(strs)))
    return out


if __name__ == "__main__":
    print("\n".join(listing(parse(open(sys.argv[1], "rb").read()))))
