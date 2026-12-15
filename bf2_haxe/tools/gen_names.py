"""Writes lib/bf2/names/: the unit, hero and vehicle classes in each side file of
the installed game (stock and BFX), so the editor can complete them and a typo
does not compile.            python3 -I gen_names.py <GameData>
With --posts Name file.lvl layer: prints an enum of a map's command posts."""
import os, re, struct, sys
HERE = os.path.dirname(os.path.abspath(__file__))

def fnv(s):
    h = 0x811c9dc5
    for c in s.encode(): h = ((h ^ (c | 0x20)) * 0x01000193) & 0xffffffff
    return h
def kids(b, s, e):
    while s + 8 <= e:
        n = struct.unpack_from("<I", b, s + 4)[0]
        if s + 8 + n > e: return
        yield b[s:s+4], s + 8, s + 8 + n
        s += 8 + ((n + 3) & ~3)
def walk(b, s, e):
    for t, x, y in kids(b, s, e):
        yield t, x, y
        if t == b"lvl_": yield from walk(b, x + 8, y)
def text(b): return b.split(b"\0")[0].decode("latin1")
def ident(s): return re.fullmatch(r"[A-Za-z_]\w*", s)

def find(g, *parts):
    for p in parts:
        m = [x for x in os.listdir(g) if x.lower() == p.lower()] if os.path.isdir(g) else []
        if not m: return None
        g = os.path.join(g, m[0])
    return g

def words(f): return {w.decode() for w in re.findall(rb"[A-Za-z]\w{3,60}", open(f, "rb").read())}

def side(f, known):
    b = open(f, "rb").read(); out = {}
    for t, s, e in walk(b, 8, len(b)):
        if t != b"lvl_": continue
        h = struct.unpack_from("<I", b, s)[0]
        for t2, x, y in kids(b, s + 8, e):
            if t2 == b"entc":
                n = [text(b[p:q]) for c, p, q in kids(b, x, y) if c == b"TYPE"]
                if n and fnv(n[0]) == h: out[h] = n[0]
        out.setdefault(h, known.get(h))      # (a group of classes, named only in missions)
    return sorted({n.lower() for n in out.values() if n and ident(n)}), sum(n is None for n in out.values())

def main():
    if "--posts" in sys.argv:
        name, f, layer = sys.argv[sys.argv.index("--posts") + 1:][:3]
        b = open(f, "rb").read(); posts = set()
        for t, s, e in walk(b, 8, len(b)):
            if t != b"wrld" or not any(c == b"NAME" and text(b[p:q]).lower() == layer.lower() for c, p, q in kids(b, s, e)): continue
            for c, p, q in kids(b, s, e):
                if c != b"inst": continue
                for c2, p2, q2 in kids(b, p, q):
                    if c2 == b"INFO":
                        i = {k: text(b[u:v]) for k, u, v in kids(b, p2, q2)}
                        if re.search("controlzone|command_?post", i.get(b"TYPE", ""), re.I): posts.add(i[b"NAME"])
        print("/** Command posts of %s, layer %s **/\nenum abstract %s(String) to String {" % (os.path.basename(f), layer, name))
        for p in sorted(posts): print("\tvar %s = \"%s\";" % (re.sub(r"\W", "_", p), p))
        print("}"); return
    g = sys.argv[1]; data = find(g, "data", "_lvl_pc"); known = set(); out = os.path.join(HERE, "../lib/bf2/names")
    for m in [find(data, "mission.lvl")] + [find(g, "addon", a, "data", "_lvl_pc", "mission.lvl") for a in ("BFX",)]:
        if m: known |= words(m)
    known = {fnv(w): w for w in known}
    files = []
    for folder, prefix in (([], ""), (["BFX"], "Bfx")):
        d = find(data, "side", *folder)
        for f in sorted(os.listdir(d)) if d else []:
            if not f.lower().endswith(".lvl"): continue
            names, unknown = side(os.path.join(d, f), known)
            if not names: continue
            base = f[:-4].lower(); cls = prefix + base.capitalize()
            if cls[0].isdigit(): cls = "Side" + cls
            path = "\\\\".join(["SIDE"] + folder + [base + ".lvl"])
            open(os.path.join(out, cls + ".hx"), "w").write(
                "package bf2.names;\n\nimport bf2.Types;\n\n// Written by tools/gen_names.py\n/** Classes in %s **/\nenum abstract %s(String) to String {\n" % (path.replace("\\\\", "\\"), cls)
                + "".join("\tvar %s;\n" % n for n in names)
                + "\n\t@:to inline function toUnitClass():UnitClass return UnitClass.named(this);\n}\n")
            files.append((cls[0].lower() + cls[1:], cls, path)); print("%-12s %3d classes%s" % (cls, len(names), ", %d without a known name" % unknown if unknown else ""))
    open(os.path.join(out, "Sides.hx"), "w").write("package bf2.names;\n\nimport bf2.Types;\n\n// Written by tools/gen_names.py\n/** Side files: `Sides.bfxRep.load([rep_hero_yoda])` **/\nclass Sides {\n"
        + "".join('\tpublic static inline final %s = new SideFile<%s>("%s");\n' % x for x in files) + "}\n")
main()
