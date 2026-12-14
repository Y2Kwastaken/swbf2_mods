#!/usr/bin/env python3
"""Make smaller copies of the game's one-player HUD.

Reads the munged "1playerhud" config from the game's ingame.lvl (the 1.3
patch's version, so its changes are kept) and writes one .lvl per size with
that HUD shrunk: each corner panel shrinks toward its own corner (weapon and
health bottom-left, minimap, objectives and timers top-right, team scores
top-centre). Text keeps its full size; only where it sits moves. The
crosshair, lock-on and centre messages are left alone.

Every copy also reads more easily: the kill feed (system messages) is 30%
larger and the team scores are lighter blue / red.

    make_hud.py <ingame.lvl> <outdir> <percent> [<percent> ...]

writes <outdir>/modern_shell_ui_hud<percent>.lvl for each size, and
modern_shell_ui_hud<percent>_nobg.lvl: the same
without the two blue panels (behind the weapons, and the score banner).

Munged config layout: chunks of tag(4) size(4) body, padded to 4 bytes.
A hud_ chunk holds NAME then DATA / SCOP chunks; a DATA body is
name-hash(4) count(1) count*value(4) then a string table; SCOP holds the
children of the DATA before it. Floats are edited in place.
"""
import struct
import sys


def fnv(s):
    h = 0x811c9dc5
    for c in s.lower().encode():
        h ^= c
        h = (h * 0x01000193) & 0xffffffff
    return h


H = {n: fnv(n) for n in (
    "FileInfo", "Group", "Text", "Model3D", "Position", "PositionSmall", "PositionSpawn", "Scale",
    "BitmapRect", "TextBox", "TextScale", "Rect", "TextFont", "MultilineText",
    "Format", "Color")}

# top-level element -> the corner it shrinks toward (x, y in viewport units)
BL, TR, TC = (0.0, 1.0), (1.0, 0.0), (0.5, 0.0)
PANELS = {
    "player1weaponinformation": BL, "player1energybar": BL, "player1jetpackbar": BL,
    "player1healthbar": BL, "player1vehiclehealthbar": BL, "player1herobar": BL,
    "player1vehicleseatinggroup": BL,
    "player1map": TR, "player1objectives": TR,
    "VictoryTimerGroup": TR, "DefeatTimerGroup": TR, "player1flags": TR,
    "player1spaceassaultgroup": TR,
    "player1teams": TC,
}


class Chunk:
    def __init__(self, tag, body=None, kids=None):
        self.tag, self.body, self.kids = tag, body, kids

    def data_hash(self):
        return struct.unpack_from("<I", self.body, 0)[0] if self.tag == b"DATA" else None

    def string(self):
        n = self.body[4]
        off = 5 + 4 * n
        ln = struct.unpack_from("<I", self.body, off)[0]
        return self.body[off + 4:off + 4 + ln].split(b"\0")[0].decode("latin1")

    def scale_floats(self, idx, k):
        b = bytearray(self.body)
        for i in idx:
            v = struct.unpack_from("<f", b, 5 + 4 * i)[0]
            struct.pack_into("<f", b, 5 + 4 * i, v * k)
        self.body = bytes(b)

    def move_toward(self, anchor, k):
        b = bytearray(self.body)
        for i in (0, 1):
            v = struct.unpack_from("<f", b, 5 + 4 * i)[0]
            struct.pack_into("<f", b, 5 + 4 * i, anchor[i] + (v - anchor[i]) * k)
        self.body = bytes(b)


def parse(buf, start, end):
    out, p = [], start
    while p + 8 <= end:
        tag = buf[p:p + 4]
        sz = struct.unpack_from("<I", buf, p + 4)[0]
        body = buf[p + 8:p + 8 + sz]
        if tag in (b"SCOP", b"hud_", b"ucfb"):
            out.append(Chunk(tag, kids=parse(buf, p + 8, p + 8 + sz)))
        else:
            out.append(Chunk(tag, body=body))
        p += 8 + ((sz + 3) & ~3)
    return out


def build(chunks):
    out = b""
    for c in chunks:
        body = build(c.kids) if c.kids is not None else c.body
        pad = (-len(body)) % 4
        out += c.tag + struct.pack("<I", len(body)) + body + b"\0" * pad
    return out


def text_scale(k):
    c = Chunk(b"DATA", body=struct.pack("<IBff", H["TextScale"], 2, k, k) + b"\0" * 4)
    c.fresh = True  # (already the new size: not scaled again)
    return c


def scale_inside(chunks, k, positions=True):
    """Shrink a list of properties and parts: sizes always, Position offsets
    if positions; parts inside parts get everything."""
    i = 0
    while i < len(chunks):
        c = chunks[i]
        h = None if getattr(c, "fresh", False) else c.data_hash()
        if h == H["Position"] and positions:
            c.scale_floats((0, 1), k)
        elif h == H["Scale"]:
            c.scale_floats((0, 1, 2), k)
        elif h in (H["BitmapRect"], H["Rect"]):
            c.scale_floats((0, 1), k)
        if c.tag == b"SCOP":
            scale_inside(c.kids, k)
        i += 1


def floats(c, n):
    return list(struct.unpack_from("<%df" % n, c.body, 5))


def set_xy(c, x, y):
    b = bytearray(c.body)
    struct.pack_into("<ff", b, 5, x, y)
    c.body = bytes(b)


def first_position(chunks):
    """The first Position inside these parts (depth first), or None."""
    for c in chunks:
        if c.tag == b"SCOP":
            for x in c.kids:
                if x.data_hash() == H["Position"]:
                    return floats(x, 2)
            f = first_position(c.kids)
            if f:
                return f
    return None


def nearest(v):
    return 0.0 if v < 0.33 else (1.0 if v > 0.67 else 0.5)


def shrink_panel(name, props, k):
    anchor = PANELS[name]
    own_scale = any(c.data_hash() == H["Scale"] for c in props)
    pos = [c for c in props if c.data_hash() == H["Position"]]
    old = floats(pos[0], 2) if pos else [0.0, 0.0]
    for c in props:
        h = c.data_hash()
        if h in (H["Position"], H["PositionSmall"], H["PositionSpawn"]):
            c.move_toward(anchor, k)
        elif h == H["Scale"]:
            c.scale_floats((0, 1, 2), k)
        elif h == H["Rect"]:
            c.scale_floats((0, 1), k)
    if own_scale:
        return  # (its own Scale already shrinks what is inside)
    new = floats(pos[0], 2) if pos else old
    # Parts shrink toward the panel's corner, except a 3D model drawn far
    # from it, which shrinks toward the screen edge nearest to it (the
    # weapon panel also draws the score banner at the top centre).
    for i, c in enumerate(props):
        if c.tag != b"DATA" or i + 1 >= len(props) or props[i + 1].tag != b"SCOP":
            continue
        kids = props[i + 1].kids
        for p in kids:
            if p.data_hash() == H["Position"]:
                off = floats(p, 2)
                ax, ay = old[0] + off[0], old[1] + off[1]
                # (judge the edge by where it is drawn: a holder can sit
                # mid-screen with what it holds offset back to a corner)
                deeper = first_position(kids) or [0.0, 0.0]
                dx, dy = ax + deeper[0], ay + deeper[1]
                cx, cy = anchor
                if c.data_hash() == H["Model3D"] and p.string() == "Viewport" and \
                        (abs(dx - cx) > 0.5 or abs(dy - cy) > 0.5):
                    cx, cy = nearest(dx), nearest(dy)
                    set_xy(p, cx + (ax - cx) * k - new[0], cy + (ay - cy) * k - new[1])
                else:
                    p.scale_floats((0, 1), k)  # (= toward the panel's corner)
                break
        scale_inside(kids, k, positions=False)


BACKDROPS = ("player1weapon1backdrop", "player1weapon2backdrop")


def drop_backdrops(hud):
    """Take out the blue panels (each a Model3D and the SCOP after it)."""
    n = 0
    def walk(chunks):
        nonlocal n
        i = 0
        while i < len(chunks):
            c = chunks[i]
            if c.data_hash() == H["Model3D"] and c.string() in BACKDROPS and \
                    i + 1 < len(chunks) and chunks[i + 1].tag == b"SCOP":
                del chunks[i:i + 2]
                n += 1
                continue
            if c.tag == b"SCOP":
                walk(c.kids)
            i += 1
    walk(hud.kids)
    return n


def element(chunks, kind, name):
    """The SCOP (property list) of the element kind/name, searched deeply."""
    for i, c in enumerate(chunks):
        if c.data_hash() == H[kind] and c.string() == name and \
                i + 1 < len(chunks) and chunks[i + 1].tag == b"SCOP":
            return chunks[i + 1].kids
        if c.tag == b"SCOP":
            f = element(c.kids, kind, name)
            if f is not None:
                return f
    return None


def set_color(props, rgb):
    for c in props:
        if c.data_hash() == H["Color"]:
            b = bytearray(c.body)
            struct.pack_into("<fff", b, 5, *rgb)
            c.body = bytes(b)
            return True
    return False


FEED = 1.3  # kill feed text size
SCORES = {  # team score colours: light blue, light red
    "player1teams_team1points": (110, 175, 255), "player1teams_team1reinforcements": (110, 175, 255),
    "player1teams_team2points": (255, 105, 105), "player1teams_team2reinforcements": (255, 105, 105),
}


def readable(hud):
    """Bigger kill feed, lighter team scores."""
    feed = element(hud.kids, "MultilineText", "player1systemMessages")
    if feed is None:
        sys.exit("!! kill feed not found in the HUD")
    for c in feed:
        if c.data_hash() == H["Rect"]:
            c.scale_floats((1,), FEED)  # (room for the same number of lines)
    for i, c in enumerate(feed):
        if c.data_hash() == H["Format"] and feed[i + 1].tag == b"SCOP":
            fmt = feed[i + 1].kids
            if any(x.data_hash() == H["TextScale"] for x in fmt):
                sys.exit("!! kill feed already has a text size")
            fmt.insert(0, text_scale(FEED))
            for x in fmt:
                if x.data_hash() == H["TextBox"]:
                    x.scale_floats((1,), FEED)
            break
    else:
        sys.exit("!! kill feed format not found")
    for name, rgb in SCORES.items():
        props = element(hud.kids, "Text", name)
        if props is None or not set_color(props, rgb):
            sys.exit("!! team score %s not found" % name)


def make(hud, k):
    """Shrink a parsed 1playerhud hud_ chunk's children in place; returns names done."""
    done = []
    kids = hud.kids
    for i, c in enumerate(kids):
        if c.tag != b"DATA" or i + 1 >= len(kids) or kids[i + 1].tag != b"SCOP":
            continue
        try:
            name = c.string()
        except Exception:
            continue
        if name in PANELS:
            shrink_panel(name, kids[i + 1].kids, k)
            done.append(name)
    return done


def main():
    src, outdir, sizes = sys.argv[1], sys.argv[2], sys.argv[3:]
    buf = open(src, "rb").read()
    top = parse(buf, 0, len(buf))
    assert len(top) == 1 and top[0].tag == b"ucfb", "not a .lvl"
    huds = [c for c in top[0].kids if c.tag == b"hud_"]
    hud = None
    for c in huds:
        for x in c.kids:
            if x.data_hash() == H["FileInfo"] and x.string() == "1playerhud":
                hud = c
    assert hud, "1playerhud not found in " + src
    raw = build([hud])
    for pct in sizes:
        for nobg in (False, True):
            h = parse(raw, 0, len(raw))[0]
            k = int(pct) / 100.0
            done = make(h, k) if k != 1.0 else list(PANELS)
            readable(h)
            gone = drop_backdrops(h) if nobg else 0
            if nobg and gone != len(BACKDROPS):
                sys.exit("!! blue panels not found in the HUD")
            missing = sorted(set(PANELS) - set(done))
            out = build([Chunk(b"ucfb", kids=[h])])
            path = "%s/modern_shell_ui_hud%s%s.lvl" % (outdir, pct, "_nobg" if nobg else "")
            open(path, "wb").write(out)
            print("== built %s (%d bytes, %d panels%s)" % (path, len(out), len(done),
                  ", not found: " + " ".join(missing) if missing else ""))

if __name__ == "__main__":
    main()
