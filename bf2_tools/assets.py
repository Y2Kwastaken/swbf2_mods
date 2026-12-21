"""Copies files of another mod into an addon, with only what the addon's missions read.

  - Layers (modes of a map, vehicles of a side) that no mission names are left out.
  - Textures hold the same picture up to three times: compressed, and again in larger formats
    for graphics cards from before 2000 that cannot read that. Only the first stays, as in
    many textures of the game itself.
  - Vehicle spots of a map can name other vehicles than in the original (`Addon.replaceVehicle`).
  - The sun of a map can be made a directional light (`Addon.directionalSun`).
  - Textures that every layer of a file repeats are stored once.

Used by bf2_haxe/build.py."""
import os, struct
from lvl import chunk, chunks, find, fnv

COMPRESSED = {b"DXT1", b"DXT3", b"DXT5"}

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

def directional(b, s, e, rotation):
    """The body of a lght chunk where the global lights are directional ones, turned to `rotation` (w, x, y, z). Returns it and how many changed.
    A value is: number of the property, how many, the floats (or texts), then the size of a table of texts."""
    parts = [(t, bytes(b[x:y])) for t, x, y in chunks(b, s, e)]
    key = lambda p: struct.unpack_from("<I", p)[0]
    values = lambda scope: [(t, scope[x:y]) for t, x, y in chunks(scope, 0, len(scope))]
    word = lambda p: p[9 + 4 * p[4]:].split(b"\0")[0].lower()          # the text of a value that has one
    names = {word(p) for i, (t, scope) in enumerate(parts) if t == b"SCOP" and key(parts[i - 1][1]) == fnv("GlobalLights")
             for _, p in values(scope) if key(p) in (fnv("Light1"), fnv("Light2"))} - {b""}
    changed = 0
    for i, (t, scope) in enumerate(parts):
        if t != b"SCOP" or word(parts[i - 1][1]) not in names: continue
        inside = values(scope)
        kind = next((n for n, (_, p) in enumerate(inside) if key(p) == fnv("Type")), None)
        turn = next((n for n, (_, p) in enumerate(inside) if key(p) == fnv("Rotation")), None)
        if kind is None or turn is None or struct.unpack_from("<f", inside[kind][1], 5)[0] == 1: continue
        for n, floats in ((kind, [1.0]), (turn, rotation)):
            p = inside[n][1]
            inside[n] = (inside[n][0], p[:5] + struct.pack("<%df" % len(floats), *floats) + p[5 + 4 * len(floats):])
        parts[i] = (t, b"".join(chunk(*p) for p in inside)); changed += 1
    return b"".join(chunk(*p) for p in parts), changed

def part(b, t, x, y, replace): return (t, texture(b, x, y) if t == b"tex_" else world(b, x, y, replace) if t == b"wrld" and replace else bytes(b[x:y]))

def trim(source, layers, replace=None, sun=None):
    """A file with only these layers. None: every layer. `sun`: the rotation for `directional`."""
    b = open(source, "rb").read()
    if b[:4] != b"ucfb": raise SystemExit("!! %s is not a .lvl file" % source)
    wanted = None if layers is None else {fnv(l): l for l in layers}
    base, kept = [], []                # kept: (place in base, hash, parts)
    for t, s, e in chunks(b, 8, 8 + struct.unpack_from("<I", b, 4)[0]):
        if t != b"lvl_": base.append(part(b, t, s, e, replace)); continue
        h = struct.unpack_from("<I", b, s)[0]
        if wanted is None or h in wanted: kept.append((len(base), h, [part(b, *c, replace) for c in chunks(b, s + 8, e)]))
    if sun:
        turned = 0
        for i, (t, body) in enumerate(base):
            if t == b"lght": new, n = directional(body, 0, len(body), sun); base[i] = (t, new); turned += n
        if not turned: raise SystemExit("!! %s has no global light to make directional" % source)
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

