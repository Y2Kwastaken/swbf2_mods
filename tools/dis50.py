"""Minimal Lua 5.0 bytecode disassembler (SWBF2: little endian, float numbers).
Prints each function with resolved constants, one line per instruction."""
import sys, struct

OPS = ["MOVE", "LOADK", "LOADBOOL", "LOADNIL", "GETUPVAL", "GETGLOBAL", "GETTABLE",
       "SETGLOBAL", "SETUPVAL", "SETTABLE", "NEWTABLE", "SELF", "ADD", "SUB", "MUL",
       "DIV", "POW", "UNM", "NOT", "CONCAT", "JMP", "EQ", "LT", "LE", "TEST", "CALL",
       "TAILCALL", "RETURN", "FORLOOP", "TFORLOOP", "TFORPREP", "SETLIST", "SETLISTO",
       "CLOSE", "CLOSURE"]
MAXSTACK = 128


class R:
    def __init__(s, b):
        s.b, s.p = b, 0

    def byte(s):
        v = s.b[s.p]; s.p += 1; return v

    def int(s):
        v = struct.unpack_from('<i', s.b, s.p)[0]; s.p += 4; return v

    def num(s):
        v = struct.unpack_from('<f', s.b, s.p)[0]; s.p += 4; return v

    def str(s):
        n = struct.unpack_from('<I', s.b, s.p)[0]; s.p += 4
        if n == 0: return None
        v = s.b[s.p:s.p + n - 1].decode('latin1'); s.p += n; return v


def func(r):
    f = {}
    f['source'] = r.str(); f['line'] = r.int()
    f['nups'] = r.byte(); f['np'] = r.byte(); f['va'] = r.byte(); f['ms'] = r.byte()
    f['lines'] = [r.int() for _ in range(r.int())]
    f['locals'] = [(r.str(), r.int(), r.int()) for _ in range(r.int())]
    f['ups'] = [r.str() for _ in range(r.int())]
    ks = []
    for _ in range(r.int()):
        t = r.byte()
        if t == 3: ks.append(r.num())
        elif t == 4: ks.append(r.str())
        elif t == 0: ks.append(None)
        else: raise ValueError('const type %d' % t)
    f['k'] = ks
    f['p'] = [func(r) for _ in range(r.int())]
    f['code'] = [struct.unpack_from('<I', r.b, r.p + 4 * i)[0] for i in range(r.int())]
    r.p += 4 * len(f['code'])
    return f


def kstr(v):
    if isinstance(v, str): return '"%s"' % v
    if isinstance(v, float) and v == int(v): return str(int(v))
    return repr(v)


def dump(f, path, out):
    out.append('\n== function %s (line %d, params %d%s, %d instrs)' % (
        path, f['line'], f['np'], ', vararg' if f['va'] else '', len(f['code'])))
    names = {}
    for nm, a, b in f['locals']:
        pass
    def loc(reg, pc):
        live = [nm for nm, a, b in f['locals'] if a <= pc < b]
        return 'r%d' % reg if reg >= len(live) else '%s' % live[reg]
    def rk(x, pc):
        return kstr(f['k'][x - MAXSTACK]) if x >= MAXSTACK else loc(x, pc)
    for pc, ins in enumerate(f['code']):
        op = ins & 0x3f; c = (ins >> 6) & 0x1ff; b = (ins >> 15) & 0x1ff; a = (ins >> 24) & 0xff
        bx = (ins >> 6) & 0x3ffff; sbx = bx - 131071
        o = OPS[op] if op < len(OPS) else 'OP%d' % op
        line = f['lines'][pc] if pc < len(f['lines']) else 0
        A = loc(a, pc)
        if o == 'MOVE': s = '%s = %s' % (A, loc(b, pc))
        elif o == 'LOADK': s = '%s = %s' % (A, kstr(f['k'][bx]))
        elif o == 'LOADBOOL': s = '%s = %s%s' % (A, bool(b), ' ; skip' if c else '')
        elif o == 'LOADNIL': s = '%s..r%d = nil' % (A, b)
        elif o == 'GETUPVAL': s = '%s = up[%s]' % (A, f['ups'][b] if b < len(f['ups']) else b)
        elif o == 'SETUPVAL': s = 'up[%s] = %s' % (f['ups'][b] if b < len(f['ups']) else b, A)
        elif o == 'GETGLOBAL': s = '%s = %s' % (A, f['k'][bx])
        elif o == 'SETGLOBAL': s = '%s = %s' % (f['k'][bx], A)
        elif o == 'GETTABLE': s = '%s = %s[%s]' % (A, loc(b, pc), rk(c, pc))
        elif o == 'SETTABLE': s = '%s[%s] = %s' % (A, rk(b, pc), rk(c, pc))
        elif o == 'NEWTABLE': s = '%s = {}' % A
        elif o == 'SELF': s = '%s = %s:%s' % (A, loc(b, pc), rk(c, pc))
        elif o in ('ADD', 'SUB', 'MUL', 'DIV', 'POW'):
            s = '%s = %s %s %s' % (A, rk(b, pc), {'ADD': '+', 'SUB': '-', 'MUL': '*', 'DIV': '/', 'POW': '^'}[o], rk(c, pc))
        elif o in ('UNM', 'NOT'): s = '%s = %s%s' % (A, '-' if o == 'UNM' else 'not ', loc(b, pc))
        elif o == 'CONCAT': s = '%s = concat r%d..r%d' % (A, b, c)
        elif o == 'JMP': s = 'goto %d' % (pc + 1 + sbx)
        elif o in ('EQ', 'LT', 'LE'):
            s = 'if (%s %s %s) ~= %d then skip' % (rk(b, pc), {'EQ': '==', 'LT': '<', 'LE': '<='}[o], rk(c, pc), a)
        elif o == 'TEST': s = 'if %s ~= %d then skip else %s = %s' % (loc(b, pc), c, A, loc(b, pc))
        elif o in ('CALL', 'TAILCALL'):
            s = '%s(%s) -> %s' % (A, 'args r%d..+%d' % (a + 1, b - 1) if b else 'varargs', (c - 1) if c else 'multi')
        elif o == 'RETURN': s = 'return %s' % ('r%d..+%d' % (a, b - 1) if b else 'multi')
        elif o == 'FORLOOP': s = 'forloop %s goto %d' % (A, pc + 1 + sbx)
        elif o == 'TFORPREP': s = 'tforprep %s goto %d' % (A, pc + 1 + sbx)
        elif o == 'TFORLOOP': s = 'tforloop %s nres %d' % (A, c)
        elif o == 'CLOSURE': s = '%s = closure #%d' % (A, bx)
        else: s = '%s a=%d b=%d c=%d' % (o, a, b, c)
        out.append('  %4d [%4d] %-9s %s' % (pc, line, o, s))
    for i, p in enumerate(f['p']):
        dump(p, '%s/%d' % (path, i), out)


def main():
    b = open(sys.argv[1], 'rb').read()
    r = R(b)
    assert b[:4] == b'\x1bLua' and b[4] == 0x50
    r.p = 14
    r.num()
    f = func(r)
    out = []
    dump(f, 'main', out)
    sys.stdout.write('\n'.join(out) + '\n')


main()
