"""The parts of a .lvl file that every tool here needs. A .lvl is a tree of chunks: a 4 character tag, a
little-endian size, the body, padded to 4 bytes. `lvl_` holds a layer (its name's number, then chunks).
Names are stored as numbers: `fnv`."""
import os, struct

def fnv(s):
    """The number the game keeps for a name (layers, text keys, properties): FNV-1a, ignoring case."""
    h = 0x811c9dc5
    for c in s.encode(): h = ((h ^ (c | 0x20)) * 0x01000193) & 0xffffffff
    return h

def chunks(b, p, e, strict=True):
    """(tag, start of body, end of body) of each chunk between p and e. A chunk that is cut off is an error,
    or with strict=False the end."""
    while p + 8 <= e:
        n = struct.unpack_from("<I", b, p + 4)[0]
        if p + 8 + n > e:
            if strict: raise ValueError("chunk %r at %d is cut off" % (b[p:p+4], p))
            return
        yield b[p:p+4], p + 8, p + 8 + n
        p += 8 + ((n + 3) & ~3)

def walk(b, p, e):
    """The same, and the chunks inside layers too (after the layer's own)."""
    for t, x, y in chunks(b, p, e, False):
        yield t, x, y
        if t == b"lvl_": yield from walk(b, x + 8, y)

def chunk(tag, body):
    return tag + struct.pack("<I", len(body)) + body + b"\0" * (-len(body) % 4)

def text(b):
    """A name stored as text ending in a zero."""
    return b.split(b"\0")[0].decode("latin1")

def find(folders, *parts):
    """A file or folder below the first of these folders that has it, written with / or \\; upper and lower case
    do not matter (Linux). `folders` can be one folder."""
    for d in [folders] if isinstance(folders, str) else folders:
        for p in "/".join(parts).replace("\\", "/").split("/"):
            m = [x for x in os.listdir(d) if x.lower() == p.lower()] if os.path.isdir(d) else []
            if not m: break
            d = os.path.join(d, m[0])
        else: return d
    return None
