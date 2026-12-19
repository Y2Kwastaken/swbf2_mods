"""Writes a map addon's core.lvl, holding only text. While a map of an addon loads
and runs, the game uses the addon's core.lvl INSTEAD of its own, so it needs all of
the game's text too (else: [NULL] on the loading screen). Every map mod ships it
like that. The first text for a key wins: text read later (ReadDataFile) can add
names but not change them.
Used by bf2_haxe/build.py."""
import os, struct
from lvl import chunk, chunks, fnv

def read_texts(f):
    """{language: {key hash: text entry}} of a core.lvl"""
    b = open(f, "rb").read(); out = {}
    for t, s, e in chunks(b, 8, len(b), False):
        if t != b"Locl": continue
        c = {k: (x, y) for k, x, y in chunks(b, s, e, False)}; p, y = c[b"BODY"]
        texts = out.setdefault(b[slice(*c[b"NAME"])].rstrip(b"\0").decode(), {})
        while p + 6 <= y:
            h, n = struct.unpack_from("<IH", b, p)
            if not n: break
            texts.setdefault(h, b[p:p+n]); p += n
    if len(out.get("english", {})) < 4000: raise SystemExit("!! could not read the text of " + f)
    return out

def entry(key, text):
    t = text.encode("utf-16-le") + b"\0\0"; t += b"\0" * (-(len(t) + 6) % 4)
    return struct.pack("<IH", fnv(key), len(t) + 6) + t

def locl(language, entries): return chunk(b"Locl", chunk(b"NAME", language.encode() + b"\0") + chunk(b"BODY", b"".join(entries) + b"\0" * 8))

def names_lvl(keys, gamedata):
    """The game's own text for these keys alone, for missions to read."""
    texts = read_texts(os.path.join(gamedata, "data/_lvl_pc/core.lvl"))
    return chunk(b"ucfb", b"".join(locl(l, [t[fnv(k)] for k in keys if fnv(k) in t]) for l, t in texts.items()))

def core_lvl(texts, gamedata, borrowed=(), extra={}, without=()):
    """texts: {key: text}; borrowed: [(another addon's core.lvl, id of its map)];
    extra: {language: {key hash: entry}} where the game has none; without: keys to leave out"""
    files = {f: read_texts(f) for f, _ in borrowed}
    without = {fnv(k) for k in without}
    own = {fnv(k): entry(k, t) for k, t in texts.items()}; out = b""
    for language, game in read_texts(os.path.join(gamedata, "data/_lvl_pc/core.lvl")).items():
        names = {}
        for f, m in borrowed:
            there = files[f].get(language, {})
            for k in (fnv("mapname.name." + m), fnv("mapname.description." + m)):
                if k in there: names[k] = there[k]
        out += locl(language, [t for k, t in {**extra.get(language, extra.get("english", {})), **game, **own, **names}.items() if k not in without])
    return chunk(b"ucfb", out)
