"""Writes the files of new guns: weapon (wpnc) and ordnance (ordc) classes that are a copy of a gun of the game,
or of BFX, with a few values changed. A Haxe `ScriptMod` says which (build.py asks it); this makes the files.
Also shows what a gun is made of:

  weapons.py show <side.lvl> <class>       the class, its parents and their values

How the game reads such a file (BattlefrontII.exe, 0x67a240 for a weapon):
  - BASE names the parent, which has to be loaded already, and TYPE the new class, which is a copy of it.
  - A name that exists already is skipped: the first class loaded under a name stays.
  - A weapon finds its ordnance and the text of its name while it loads, so both come first in the file.
  - The copy keeps what the parent had found, but not its models: a weapon says GeometryName and
    HighResGeometry again (the picture in the HUD is missing otherwise).
So `make` stops when the units that get the gun do not carry its parent, or a name is taken.

Used by build.py."""
import os, re, struct, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE]
from lvl import chunk, chunks, find, fnv
from lvltext import entry, locl, read_texts

KINDS = {"weapon": b"wpnc", "ordnance": b"ordc", "explosion": b"expc"}
OF_KIND = {v: k for k, v in KINDS.items()}
MODELS = ["GeometryName", "HighResGeometry"]       # said again on a copy
MAX_NAME = 31                                      # the game keeps 32 bytes of a name

def stop(msg): sys.exit("!! " + msg)

def gun_class(kind, name, parent, values):
    """The chunk of one class: its parent, its name, and the values that differ."""
    body = chunk(b"BASE", parent.encode() + b"\0") + chunk(b"TYPE", name.encode() + b"\0")
    for key, value in (values.items() if isinstance(values, dict) else values):   # pairs where a key comes twice (NEXTCHARGE)
        body += chunk(b"PROP", struct.pack("<I", fnv(key)) + str(value).encode() + b"\0")
    return chunk(KINDS[kind], body)

def name_key(name):
    """The text key the game looks up for a weapon's name: "weapons." and the class name with its first two
    underscores as dots (rep_weap_inf_rifle is weapons.rep.weap.inf_rifle; BattlefrontII.exe 0x67a3ba)."""
    return "weapons." + name.replace("_", ".", 2)

def labels(texts, gamedata):
    """Chunks that give the game these texts, in every language it has. Text read later only adds keys."""
    langs = read_texts(gamedata + "/data/_lvl_pc/core.lvl")
    return b"".join(locl(l, [entry(k, t) for k, t in texts.items()]) for l in langs)

def scan(source):
    """(classes, where, layers): {lower case name: (kind, lower case parent, {property number: value})} of every
    weapon, ordnance and explosion class in a side file (the first of a name counts, as in the game);
    {name: the layers that have it}, a layer being its number, or None for what is outside of all layers;
    and the numbers of all layers."""
    b = open(source, "rb").read(); classes, where, layers = {}, {}, set()
    def look(s, e, layer):
        for t, x, y in chunks(b, s, e):
            if t == b"lvl_":
                h = struct.unpack_from("<I", b, x)[0]; layers.add(h); look(x + 8, y, h)
            elif t in OF_KIND:
                d, props = {}, {}
                for k, p, q in chunks(b, x, y):
                    if k in (b"TYPE", b"BASE"): d[k] = b[p:q].split(b"\0")[0].decode("latin1")
                    elif k == b"PROP": props[struct.unpack_from("<I", b, p)[0]] = b[p+4:q].split(b"\0")[0].decode("latin1")
                name = d[b"TYPE"].lower()
                classes.setdefault(name, (OF_KIND[t], d.get(b"BASE", "").lower(), props)); where.setdefault(name, set()).add(layer)
    look(8, len(b), None)
    return classes, where, layers

def chain(name, classes):
    """The class and what it is made from, in order."""
    out = []
    while name in classes and name not in out: out.append(name); name = classes[name][1]
    return out

def value_of(key, name, classes):
    """What a class says for a property, or its nearest parent that does."""
    for c in chain(name, classes):
        if fnv(key) in classes[c][2]: return classes[c][2][fnv(key)]
    return None

def make(guns, gamedata, mod):
    """{file name: bytes} for guns: [{name, file, parent, label, weapon: {}, ordnance: {}, give: [(unit, slot)]}]."""
    out = {}
    for g in guns:
        name, parent = g["name"], g["parent"].lower()
        if not re.fullmatch(r"[A-Za-z0-9_]+", name) or len(name) + 4 > MAX_NAME: stop("%s: a class name has letters, digits and _, at most %d (its ordnance gets _ord)" % (name, MAX_NAME - 4))
        if not name.startswith(mod + "_"): stop("%s: the name does not start with the mod's name" % name)
        source = find([gamedata + "/data/_lvl_pc"], g["file"].replace("\\", "/"))
        if not source: stop("%s: there is no side file %s" % (name, g["file"]))
        classes, where, layers = scan(source)
        if name.lower() in classes or name.lower() + "_ord" in classes: stop("%s: the name is taken in %s, the game would skip it" % (name, g["file"]))
        if parent not in classes or classes[parent][0] != "weapon": stop("%s: its parent %s is no weapon of %s" % (name, g["parent"], g["file"]))
        shot = (value_of("OrdnanceName", parent, classes) or "").lower()
        if shot and shot not in classes: stop("%s: the parent's ordnance %s is not in %s" % (name, shot, g["file"]))
        if not g["give"]: stop("%s: no unit gets this gun" % name)
        # the units have to carry the parent and its shot, or the game cannot make the copy
        needed = chain(parent, classes) + (chain(shot, classes) if shot else [])
        for unit, _ in g["give"]:
            h = fnv(unit)
            if h not in layers: stop("%s: %s is no unit of %s" % (name, unit, g["file"]))
            for c in needed:
                if None not in where[c] and h not in where[c]: stop("%s: %s does not carry %s (needed for the copy of %s), the game would crash" % (name, unit, c, g["parent"]))
        body = b""
        if g["ordnance"]:                              # a shot of its own, a copy of the parent's
            if not shot: stop("%s: the parent has no ordnance to change" % name)
            note_unknown("ordnance", name, g["ordnance"], classes)
            body += gun_class("ordnance", name + "_ord", shot, g["ordnance"])
        values = {k: value_of(k, parent, classes) for k in MODELS if value_of(k, parent, classes)}
        if g["ordnance"]: values["OrdnanceName"] = name + "_ord"
        values.update(g["weapon"])
        note_unknown("weapon", name, g["weapon"], classes)
        body += gun_class("weapon", name, parent, values)
        texts = {name_key(name): g["label"]} if g.get("label") else {}
        out[name + ".lvl"] = chunk(b"ucfb", (labels(texts, gamedata) if texts else b"") + body)
    return out

def note_unknown(kind, name, values, classes):
    known = {h for k, _, props in classes.values() if k == kind for h in props}
    for key in values:
        if fnv(key) not in known: print("== note: %s: no %s of the side file sets %s, check the spelling" % (name, kind, key))

def modtools_names():
    """{property number: name} from the Mod Tools' ODF files, to show values readably."""
    names = {}; root = os.path.expanduser(os.environ.get("BF2_MODTOOLS", "~/BF2_ModTools")) + "/assets"
    for d, _, files in os.walk(root):
        for f in files:
            if f.lower().endswith(".odf"):
                for m in re.findall(r"^\s*(\w+)\s*=", open(os.path.join(d, f), errors="replace").read(), re.M): names[fnv(m)] = m
    return names

def show(source, name):
    classes = scan(source)[0]; names = modtools_names(); name = name.lower()
    if name not in classes: stop("no weapon, ordnance or explosion class %s in %s" % (name, source))
    for c in chain(name, classes):
        kind, parent, props = classes[c]
        print("%s %s  (made from %s)" % (kind, c, parent or "-"))
        for h, v in props.items(): print("    %-28s %s" % (names.get(h, "%08x" % h), v))

if __name__ == "__main__":
    if len(sys.argv) == 4 and sys.argv[1] == "show": show(sys.argv[2], sys.argv[3])
    else: sys.exit(__doc__)
