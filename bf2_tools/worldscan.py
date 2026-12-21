"""List the objects of a map's world (the `inst` chunks of `wrld`) with some of their properties.

  python3 bf2_tools/worldscan.py <map.lvl> [type-part ...]

With no type, every object. With parts (`vehicle_spawn`, `controlzone`) only the objects whose type contains one. Property names are
stored as hashes: the ones listed in PROPS are shown by name (add yours); `-a` also shows the rest as `0xHASH`. Made for finding out which
vehicle stands where and who holds which post, see the vehicles notes in `.claude/skills/swbf2-modding/SKILL.md`."""
import os, struct, sys
sys.path[:0] = [os.path.dirname(os.path.abspath(__file__))]
from lvl import chunks, fnv

PROPS = ["Team", "TeamNumber", "ControlZone", "CaptureRegion", "ControlRegion", "SpawnPath", "Radius", "SpawnTime"] + \
    ["Class%s%s" % (s, a) for s in ("Rep", "CIS", "All", "Imp") for a in ("ATK", "DEF")]
NAMES = {fnv(n): n for n in PROPS}

def objects(b):
    """Yields (layer number, name, type, {property: value}) for every object of every layer."""
    def walk(s, e, layer):
        for t, x, y in chunks(b, s, e, False):
            if t == b"ucfb": yield from walk(x, y, layer)
            elif t == b"lvl_": yield from walk(x + 8, y, struct.unpack_from("<I", b, x)[0])
            elif t == b"wrld":
                for t2, x2, y2 in chunks(b, x, y, False):
                    if t2 != b"inst": continue
                    name = kind = None; props = {}
                    for k, p, q in chunks(b, x2, y2, False):
                        body = bytes(b[p:q])
                        if k == b"INFO":
                            for k2, p2, q2 in chunks(body, 0, len(body), False):
                                v = body[p2:q2].split(b"\0")[0].decode("latin1")
                                if k2 == b"TYPE": kind = v
                                if k2 == b"NAME": name = v
                        elif k == b"PROP":
                            h = struct.unpack_from("<I", body)[0]
                            props[NAMES.get(h, "0x%08x" % h)] = body[4:].split(b"\0")[0].decode("latin1")
                    yield layer, name, kind, props
    yield from walk(0, len(b), None)

if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if a != "-a"]; every = "-a" in sys.argv
    b = open(args[0], "rb").read(); want = [t.lower() for t in args[1:]]
    for layer, name, kind, props in objects(b):
        if want and not any(w in (kind or "").lower() for w in want): continue
        print(name, kind, {k: v for k, v in props.items() if every or not k.startswith("0x")})
