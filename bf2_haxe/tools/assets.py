"""Copies files of another mod into an addon, with only what the addon's missions read.

  - Layers (modes of a map, vehicles of a side) that no mission names are left out.
  - Textures hold the same picture up to three times: compressed, and again in larger formats
    for graphics cards from before 2000 that cannot read that. Only the first stays, as in
    many textures of the game itself.
  - Vehicle spots of a map can name other vehicles than in the original (`Addon.replaceVehicle`).
  - Textures that every layer of a file repeats are stored once.

Used by bf2_haxe/build.py."""
import os, struct
from lvltext import fnv

COMPRESSED = {b"DXT1", b"DXT3", b"DXT5"}

def chunks(b, p, e):
    while p + 8 <= e:
        n = struct.unpack_from("<I", b, p + 4)[0]
        if p + 8 + n > e: raise ValueError("chunk %r at %d is cut off" % (b[p:p+4], p))
        yield b[p:p+4], p + 8, p + 8 + n
        p += 8 + ((n + 3) & ~3)

def chunk(tag, body): return tag + struct.pack("<I", len(body)) + body + b"\0" * (-len(body) % 4)

def texture(b, s, e, name=None):
    """The body of a tex_ chunk without the copies after the first compressed one."""
    parts = [(t, b[x:y]) for t, x, y in chunks(b, s, e)]
    formats = [body for t, body in parts if t == b"FMT_"]
    def kind(body): return next(bytes(body[x:x+4]) for t, x, y in chunks(body, 0, len(body)) if t == b"INFO")
    kinds = [kind(f) for f in formats]
    keep = next((i + 1 for i, k in enumerate(kinds) if k in COMPRESSED), len(kinds))
    out, n = b"", 0
    for t, body in parts:
        if t == b"NAME" and name: body = name.encode() + b"\0"
        if t == b"INFO": body = struct.pack("<I", keep) + b"".join(kinds[:keep]) + body[4 + 4 * len(kinds):]
        if t == b"FMT_":
            n += 1
            if n > keep: continue
        out += chunk(t, body)
    return out

def world(b, s, e, replace):
    """The body of a wrld chunk where vehicle spots name other vehicles: {(side, vehicle): other}"""
    spots = {fnv("Class" + side + a): side for side, _ in replace for a in ("ATK", "DEF")}; out = b""
    for t, x, y in chunks(b, s, e):
        body = bytes(b[x:y])
        if t == b"inst":
            parts = [(k, bytes(b[p:q])) for k, p, q in chunks(b, x, y)]
            for i, (k, p) in enumerate(parts):
                side = spots.get(struct.unpack_from("<I", p)[0]) if k == b"PROP" else None
                new = side and replace.get((side, p[4:].split(b"\0")[0].decode("latin1").lower()))
                if new: parts[i] = (k, p[:4] + new.encode() + b"\0")
            body = b"".join(chunk(*p) for p in parts)
        out += chunk(t, body)
    return out

def part(b, t, x, y, replace): return (t, texture(b, x, y) if t == b"tex_" else world(b, x, y, replace) if t == b"wrld" and replace else bytes(b[x:y]))

def trim(source, layers, replace=None):
    """A file with only these layers. None: every layer."""
    b = open(source, "rb").read()
    if b[:4] != b"ucfb": raise SystemExit("!! %s is not a .lvl file" % source)
    wanted = None if layers is None else {fnv(l): l for l in layers}
    base, kept = [], []                # kept: (place in base, hash, parts)
    for t, s, e in chunks(b, 8, 8 + struct.unpack_from("<I", b, 4)[0]):
        if t != b"lvl_": base.append(part(b, t, s, e, replace)); continue
        h = struct.unpack_from("<I", b, s)[0]
        if wanted is None or h in wanted: kept.append((len(base), h, [part(b, *c, replace) for c in chunks(b, s + 8, e)]))
    missing = set(wanted or ()) - {h for _, h, _ in kept}
    if missing: raise SystemExit("!! %s has no %s" % (source, ", ".join(wanted[h] for h in missing)))
    shared = []
    if len(kept) > 1:                  # (only textures: they need nothing else to be there first)
        everywhere = set.intersection(*({p for p in parts if p[0] == b"tex_"} for _, _, parts in kept))
        shared = [p for p in dict.fromkeys(kept[0][2]) if p in everywhere]
        kept = [(i, h, [p for p in parts if p not in everywhere]) for i, h, parts in kept]
    out = []
    for i in range(len(base) + 1):
        for at, h, parts in kept:
            if at != i: continue
            out += [chunk(*p) for p in shared]; shared = []
            body = b"".join(chunk(*p) for p in parts)
            out.append(chunk(b"lvl_", struct.pack("<II", h, len(body)) + body))
        if i < len(base): out.append(chunk(*base[i]))
    return chunk(b"ucfb", b"".join(out))

def loading_screen(source):
    """One picture under the name the loading screen shows."""
    b = open(source, "rb").read(); found = []
    def look(s, e):
        for t, x, y in chunks(b, s, e):
            if t == b"lvl_": look(x + 8, y)
            elif t == b"tex_": found.append(texture(b, x, y, "loadscreen"))
    look(8, len(b))
    if not found: raise SystemExit("!! no picture in " + source)
    return chunk(b"ucfb", chunk(b"tex_", found[0]))

def find(folders, path):
    """A file in the first of these folders that has it; upper and lower case do not matter."""
    for d in folders:
        for p in path.replace("\\", "/").split("/"):
            m = [x for x in os.listdir(d) if x.lower() == p.lower()] if os.path.isdir(d) else []
            if not m: break
            d = os.path.join(d, m[0])
        else: return d
    return None
