"""Writes lib/bf2lib/names/ (stock) and lib/bfxlib/names/ (BFX): the unit, hero and vehicle classes in each side file of
the installed game, so the editor can complete them and a typo
does not compile. Each one carries its in-game name for the editor to show.
Entries that are no unit themselves (BFX's repaints are only textures) go in a
separate ...Parts list, which the game functions do not accept.            python3 -I gen_names.py <GameData>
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
    """units, and parts as {name: what it is}"""
    b = open(f, "rb").read(); layers = {}; made = set()
    for t, s, e in walk(b, 8, len(b)):
        if t != b"lvl_": continue
        h = struct.unpack_from("<I", b, s)[0]; inside = []; kinds = set()
        for t2, x, y in kids(b, s + 8, e):
            kinds.add(t2)
            if t2 == b"entc": inside += [text(b[p:q]).lower() for c, p, q in kids(b, x, y) if c == b"TYPE"]
        made |= set(inside); layers[h] = (next((n for n in inside if fnv(n) == h), known.get(h)), inside, kinds)
    units, parts, unknown = [], {}, 0
    for name, inside, kinds in layers.values():
        if not name or not ident(name): unknown += 1; continue
        name = name.lower()
        if name in made: units.append(name)
        elif inside: parts[name] = "a pack with " + ", ".join(sorted(n for n in inside if re.match(r"\w{3}_(inf|hero|fly|hover|walk|tread|bldg)_", n) and "default" not in n))
        else: parts[name] = "repaint, only textures" if kinds == {b"tex_"} else "only a model"
    return sorted(units), dict(sorted(parts.items())), unknown

def texts(f):                          # the English text of a core.lvl, by key hash
    out = {}
    if not f: return out
    b = open(f, "rb").read()
    for t, s, e in kids(b, 8, len(b)):
        if t != b"Locl": continue
        c = {k: (x, y) for k, x, y in kids(b, s, e)}
        if text(b[c[b"NAME"][0]:c[b"NAME"][1]]) != "english": continue
        x, y = c[b"BODY"]
        while x + 6 <= y:
            h, n = struct.unpack_from("<IH", b, x)
            if not n: break
            out.setdefault(h, b[x+6:x+n].decode("utf-16-le", "replace").split("\0")[0].strip()); x += n
    return out

def bases(d):                          # class -> the class it is made from, in a folder's files
    out = {}
    for f in os.listdir(d) if d else []:
        if not f.lower().endswith(".lvl"): continue
        b = open(os.path.join(d, f), "rb").read()
        for t, s, e in walk(b, 8, len(b)):
            if t != b"entc": continue
            c = {k: text(b[x:y]).lower() for k, x, y in kids(b, s, e) if k in (b"BASE", b"TYPE")}
            if len(c) == 2: out.setdefault(c[b"TYPE"], c[b"BASE"])
    return out

def member(name, names, base):         # cis_inf_officer is called entity.cis.inf_officer
    n, shown = name, ""
    while n and not shown:             # (a reskin has no name of its own: use its base's)
        shown = names.get(fnv("entity." + n.replace("_", ".", 1)), "").replace("*/", ""); n = base.pop(n, None)
    return ("\t/** %s **/\n" % shown if shown else "") + "\tvar %s;\n" % name, bool(shown)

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
    g = sys.argv[1]; data = find(g, "data", "_lvl_pc"); known = set()
    for m in [find(data, "mission.lvl")] + [find(g, "addon", a, "data", "_lvl_pc", "mission.lvl") for a in ("BFX",)]:
        if m: known |= words(m)
    known = {fnv(w): w for w in known}
    stock = texts(find(data, "core.lvl"))
    bfx = {**stock, **texts(find(g, "addon", "BFX", "data", "_lvl_pc", "core.lvl"))}
    for folder, prefix, package in (([], "", "bf2lib"), (["BFX"], "Bfx", "bfxlib")):
        out = os.path.join(HERE, "../lib", package, "names"); files = []
        if folder and not find(data, "side", *folder): print("== BFX is not installed, its lists stay as they are"); continue
        for old in os.listdir(out): os.remove(os.path.join(out, old))
        d = find(data, "side", *folder)
        made_from = bases(d)
        for f in sorted(os.listdir(d)) if d else []:
            if not f.lower().endswith(".lvl"): continue
            units, parts, unknown = side(os.path.join(d, f), known)
            if not units and not parts: continue
            name = f[:-4].lower(); cls = prefix + name.capitalize()
            if cls[0].isdigit(): cls = "Side" + cls
            path = "\\\\".join(["SIDE"] + folder + [name + ".lvl"]); types = ["NoUnits", "NoParts"]
            def write(cls, what, body):
                open(os.path.join(out, cls + ".hx"), "w").write("package %s.names;\n\nimport bf2lib.Types;\n\n// Written by tools/gen_names.py\n/** %s %s **/\nenum abstract %s(String) to String {\n%s}\n" % (package, what, path.replace("\\\\", "\\"), cls, body))
            members = [member(n, bfx if folder else stock, dict(made_from)) for n in units]
            if units:
                write(cls, "Units in", "".join(m for m, _ in members) + "\n\t@:to inline function toUnitClass():UnitClass return UnitClass.named(this);\n\n\t@:to inline function toProperty():PropertyValue return this;\n"); types[0] = cls
            if parts:
                write(cls + "Parts", "Not units themselves, only for `load`:", "".join("\t/** %s **/\n\tvar %s;\n" % (w, n) for n, w in parts.items())); types[1] = cls + "Parts"
            files.append((("clones" if name[0].isdigit() else "") + name, types[0], types[1], path))
            print("%-10s %3d units, %d with an in-game name; %d parts%s" % (cls, len(units), sum(k for _, k in members), len(parts), "; %d unknown" % unknown if unknown else ""))
        open(os.path.join(out, prefix + "Sides.hx"), "w").write("package %s.names;\n\nimport bf2lib.Types;\n\n// Written by tools/gen_names.py\n/** Side files: `%sSides.rep.load([rep_hero_yoda])` **/\nclass %sSides {\n" % (package, prefix, prefix)
            + "".join('\tpublic static inline final %s = new SideFile<%s, %s>("%s");\n' % x for x in files) + "}\n")
main()
