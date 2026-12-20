"""Unit classes (entc) of a side file: shows one with its parents, and writes new ones that are a child of a class of the game.

  units.py show <side.lvl> <class>       the class, its parents and their values

Values are named from the Mod Tools' ODF files (BF2_MODTOOLS); a number is shown for a name that is not there."""
import os, struct, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE]
from lvl import chunk, chunks, fnv
from weapons import modtools_names, stop

def scan(source):
    """{lower case name: (lower case parent, [(property number, value)])} of every unit class (entc) of a side file,
    the first of a name counting; and {name: layers that have it}."""
    b = open(source, "rb").read(); classes, where = {}, {}
    def look(s, e, layer):
        for t, x, y in chunks(b, s, e):
            if t == b"lvl_": look(x + 8, y, struct.unpack_from("<I", b, x)[0])
            elif t == b"entc":
                d, props = {}, []
                for k, p, q in chunks(b, x, y):
                    if k in (b"TYPE", b"BASE"): d[k] = b[p:q].split(b"\0")[0].decode("latin1")
                    elif k == b"PROP": props.append((struct.unpack_from("<I", b, p)[0], b[p+4:q].split(b"\0")[0].decode("latin1")))
                name = d[b"TYPE"].lower()
                classes.setdefault(name, (d.get(b"BASE", "").lower(), props)); where.setdefault(name, set()).add(layer)
    look(8, len(b), None)
    return classes, where

def unit_class(name, parent, values):
    """The chunk of one unit class: a child of `parent`, with `values` ([(property name, value)], repeats allowed:
    weapons are WEAPONSECTION then WeaponName) said again."""
    body = chunk(b"BASE", parent.encode() + b"\0") + chunk(b"TYPE", name.encode() + b"\0")
    for key, value in values:
        body += chunk(b"PROP", struct.pack("<I", fnv(key)) + str(value).encode() + b"\0")
    return chunk(b"entc", body)

def show(source, name):
    classes = scan(source)[0]; names = modtools_names(); name = name.lower()
    if name not in classes: stop("no unit class %s in %s" % (name, source))
    seen = []
    while name in classes and name not in seen:
        seen.append(name); parent, props = classes[name]
        print("unit %s  (made from %s)" % (name, parent or "-"))
        for h, v in props: print("    %-28s %s" % (names.get(h, "%08x" % h), v))
        name = parent

if __name__ == "__main__":
    if len(sys.argv) == 4 and sys.argv[1] == "show": show(sys.argv[2], sys.argv[3])
    else: sys.exit(__doc__)
