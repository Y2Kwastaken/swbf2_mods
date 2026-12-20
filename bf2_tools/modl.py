"""Reads a compiled model (a `modl` chunk of a side file, as the munger makes it for the PC) into plain data, and
writes a `.msh` source file from it that the Mod Tools' pc_ModelMunge makes the same model from again.

A segment (`segm`) is one draw call: a material, a triangle strip (IBUF, 16 bit indices) and two copies of the
vertices: VBUF 1 is packed for other platforms, VBUF 2 holds floats for the PC and is the one read here. What a
vertex has depends on the flags of its VBUF:
    0x002 position (3 floats)      0x004 bone indices (4 bytes)     0x020 normal (3 floats)
    0x040 tangent and binormal (6 floats, made by the munger for -bump)
    0x080 color (4 bytes, BGRA)    0x200 texture coordinates (2 floats, V upside down)
in that order. Skinned models also say, in SKIN, which bone each vertex belongs to."""
import os, struct, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE]
from lvl import chunks, text

def read_modl(b):
    """b: a modl chunk with its 8 byte header. Gives {name, segments: [...], bbox, sphere}."""
    out = {"segments": [], "shadows": []}
    for t, x, y in chunks(b, 8, len(b), False):
        if t == b"NAME": out["name"] = text(b[x:y])
        elif t == b"NODE": out["node"] = text(b[x:y])
        elif t == b"segm": out["segments"].append(read_segment(b, x, y))
        elif t == b"shdw": out["shadows"].append(read_shadow(b, x, y))
        elif t == b"SPHR": out["sphere"] = struct.unpack_from("<4f", b, x)
    return out

def read_segment(b, s, e):
    seg = {"textures": [], "buffers": []}
    for t, x, y in chunks(b, s, e, False):
        body = b[x:y]
        if t == b"INFO": seg["info"] = struct.unpack_from("<3I", body)       # (5?, vertices, indices?)
        elif t == b"MTRL": seg["material"] = struct.unpack_from("<I", body)[0], body[4:12], body[12:]
        elif t == b"MNAM": seg["override"] = text(body)
        elif t == b"RTYP": seg["rtype"] = text(body)
        elif t == b"TNAM": seg["textures"].append((struct.unpack_from("<I", body)[0], text(body[4:])))
        elif t == b"BBOX": seg["bbox"] = struct.unpack_from("<6f", body)
        elif t == b"IBUF": n = struct.unpack_from("<I", body)[0]; seg["strip"] = list(struct.unpack_from("<%dH" % n, body, 4))
        elif t == b"VBUF": seg["buffers"].append(vbuf(body))
        elif t == b"SKIN": n, k = struct.unpack_from("<II", body); seg["skin"] = (k, list(body[8:8 + n]))
        elif t == b"BMAP": n = struct.unpack_from("<I", body)[0]; seg["bones"] = list(body[4:4 + n])
        elif t == b"BNAM": seg["bone"] = text(body)
    seg["vertices"] = next((v["items"] for v in seg["buffers"] if v["items"] is not None), [])
    return seg

def read_shadow(b, s, e):
    """The simple mesh that throws the shadow: {bones, points (in their bone's space), skin, faces}. SHDI holds half-edges:
    (point, next edge of the face, the edge on the other side, unused)."""
    out = {}
    for t, x, y in chunks(b, s, e, False):
        if t == b"BMAP": n = struct.unpack_from("<I", b, x)[0]; out["bones"] = list(b[x + 4:x + 4 + n])
        elif t == b"BNAM": out["bone"] = text(b[x:y])
        elif t == b"CSHD":
            data = next((u, v) for c, u, v in chunks(b, x, y, False) if c == b"DATA")
            d = {c: b[u:v] for c, u, v in chunks(b, *data, False)}
            n = struct.unpack_from("<I", d[b"INFO"])[0]
            out["points"] = [struct.unpack_from("<3f", d[b"SHDV"], 12 * i) for i in range(n)]
            if b"SKIN" in d: out["skin"] = [d[b"SKIN"][8 + 5 * i + 2] for i in range(n)]
            edges = [struct.unpack_from("<4H", d[b"SHDI"], 8 * i) for i in range(len(d[b"SHDI"]) // 8)]
            out["faces"], seen = [], set()
            for i in range(len(edges)):
                face = []
                while i not in seen: seen.add(i); face.append(edges[i][0]); i = edges[i][1]
                if face: out["faces"].append(face)
    return out

def vbuf(body):
    n, stride, flags = struct.unpack_from("<3I", body); items = []
    if flags & 0xF000: return {"flags": flags, "stride": stride, "items": None, "used": 0}      # the packed copy
    for i in range(n):
        o = 12 + i * stride; v = {}
        if flags & 0x2: v["pos"] = struct.unpack_from("<3f", body, o); o += 12
        if flags & 0x4: v["bones"] = tuple(body[o:o + 4]); o += 4
        if flags & 0x20: v["normal"] = struct.unpack_from("<3f", body, o); o += 12
        if flags & 0x40: v["tangents"] = struct.unpack_from("<6f", body, o); o += 24
        if flags & 0x80: v["color"] = tuple(body[o:o + 4]); o += 4
        if flags & 0x200:
            u, w = struct.unpack_from("<2f", body, o); v["uv"] = (u, 1 - w); o += 8
        if o - 12 - i * stride != stride: raise ValueError("vertices with flags %x are not understood" % flags)
        items.append(v)
    return {"flags": flags, "stride": stride, "items": items, "used": o - (12 + (n - 1) * stride) if n else 0}

def triangles(strip):
    """The triangles of a strip that restarts at a repeated index (degenerate triangles are left out)."""
    out = []
    for i in range(len(strip) - 2):
        a, b, c = strip[i:i + 3]
        if a == b or b == c or a == c: continue
        out.append((a, c, b) if i % 2 else (a, b, c))
    return out

# ---- back to source: a .msh from a compiled model and its skeleton ------------------------------------------------

def read_skel(b):
    """A `skel` chunk: [{name, parent (None for the first), rot (3x3, rows), pos}] local to the parent. Row vectors:
    a point p in the bone's space is p @ rot + pos in its parent's."""
    d = {}
    for t, x, y in chunks(b, 8, len(b), False): d[t] = b[x:y]
    names = [s.decode("latin1") for s in d[b"NAME"].split(b"\0") if s]
    parents = [s.decode("latin1") for s in d[b"PRNT"].split(b"\0") if s]
    bones = []
    for i, n in enumerate(names):
        f = struct.unpack_from("<12f", d[b"XFRM"], 48 * i)
        bones.append({"name": n, "parent": parents[i - 1] if i else None, "rot": [f[0:3], f[3:6], f[6:9]], "pos": f[9:12]})
    return bones

def ordered(bones):
    """The bones with every parent before its children (a skeleton lists them in the game's own order)."""
    by = {b["name"]: b for b in bones}; out, seen = [], set()
    def add(b):
        if b["name"] in seen: return
        if b["parent"] is not None: add(by[b["parent"]])
        seen.add(b["name"]); out.append(b)
    for b in bones: add(b)
    return out

def world(bones):
    """{name: (rot, pos)} of each bone in the model's space."""
    import numpy as np
    out = {}
    for b in ordered(bones):
        R, t = np.array(b["rot"]), np.array(b["pos"])
        if b["parent"] is not None:
            Rp, tp = out[b["parent"]]; R, t = R @ Rp, t @ Rp + tp
        out[b["name"]] = (R, t)
    return out

def quaternion(R):
    """(x, y, z, w) of a rotation given as rows (the transpose of the usual column form)."""
    import numpy as np
    m = np.array(R).T; tr = m[0, 0] + m[1, 1] + m[2, 2]
    if tr > 0: s = (tr + 1) ** 0.5 * 2; w, x, y, z = s / 4, (m[2, 1] - m[1, 2]) / s, (m[0, 2] - m[2, 0]) / s, (m[1, 0] - m[0, 1]) / s
    elif m[0, 0] > m[1, 1] and m[0, 0] > m[2, 2]: s = (1 + m[0, 0] - m[1, 1] - m[2, 2]) ** 0.5 * 2; w, x, y, z = (m[2, 1] - m[1, 2]) / s, s / 4, (m[0, 1] + m[1, 0]) / s, (m[0, 2] + m[2, 0]) / s
    elif m[1, 1] > m[2, 2]: s = (1 + m[1, 1] - m[0, 0] - m[2, 2]) ** 0.5 * 2; w, x, y, z = (m[0, 2] - m[2, 0]) / s, (m[0, 1] + m[1, 0]) / s, s / 4, (m[1, 2] + m[2, 1]) / s
    else: s = (1 + m[2, 2] - m[0, 0] - m[1, 1]) ** 0.5 * 2; w, x, y, z = (m[1, 0] - m[0, 1]) / s, (m[0, 2] + m[2, 0]) / s, (m[1, 2] + m[2, 1]) / s, s / 4
    return (x, y, z, w)

def crc(name):
    """The number a .msh keeps for a bone name: CRC-32/BZIP2 of the name in lower case."""
    c = 0xffffffff
    for byte in name.lower().encode("latin1"):
        c ^= byte << 24
        for _ in range(8): c = ((c << 1) ^ 0x04C11DB7) & 0xffffffff if c & 0x80000000 else (c << 1) & 0xffffffff
    return c ^ 0xffffffff

def bbox(points):
    """A BBOX body: rotation (x, y, z, w), center, half sizes, radius."""
    import numpy as np
    lo, hi = points.min(axis=0), points.max(axis=0); c, h = (lo + hi) / 2, (hi - lo) / 2
    return struct.pack("<11f", 0, 0, 0, 1, *c, *h, float(np.linalg.norm(h)))

def stripify(tris):
    """Triangles as triangle strips (lists of indices that read as in `triangles`, without degenerate triangles), greedily."""
    edge = {}
    for n, (a, b, c) in enumerate(tris):
        for u, v, w in ((a, b, c), (b, c, a), (c, a, b)): edge[(u, v)] = (n, w)
    used = [False] * len(tris); out = []
    def grow(t, rot):
        a, b, c = tris[t]; u, v, w = ((a, b, c), (b, c, a), (c, a, b))[rot]
        strip, taken = [u, v, w], {t}
        while True:
            i = len(strip) - 2; x, y = strip[-2], strip[-1]
            nxt = edge.get((x, y) if i % 2 == 0 else (y, x))
            if not nxt or used[nxt[0]] or nxt[0] in taken: return strip, taken
            taken.add(nxt[0]); strip.append(nxt[1])
    for t in range(len(tris)):
        if used[t]: continue
        best = max((grow(t, r) for r in range(3)), key=lambda g: len(g[0]))
        for n in best[1]: used[n] = True
        out.append(best[0])
    return out

def msh_chunk(tag, body):
    """A chunk of a .msh. Its size counts the padding too: the munger goes on reading right after `size` bytes, and
    silently loses the mesh when that is not a multiple of 4 (an odd number of triangles, say)."""
    body += b"\0" * (-len(body) % 4)
    return tag + struct.pack("<I", len(body)) + body
def msh_text(s):
    """A name as a .msh keeps it: ends in a zero, and the chunk's size is a multiple of 4 (the munger reads that size)."""
    b = s.encode("latin1") + b"\0"
    return b + b"\0" * (-len(b) % 4)

def to_msh(name, model, bones=None, atrb=None):
    """The bytes of a .msh for a compiled model (read_modl) and its skeleton (read_skel, or None for a model without one).
    Each segment becomes a mesh: one that sits on a bone becomes a child of it, with its vertices in the bone's space;
    one that is skinned becomes a skin below the root, with its vertices in the model's space."""
    import numpy as np
    W = world(bones) if bones else {}; tree = ordered(bones or []); place = {b["name"]: i for i, b in enumerate(tree)}   # the munger loses children that come first
    mats = []
    for s in model["segments"]:
        k = (s["textures"][0][1] if s["textures"] else "", s.get("override", ""), s["material"])
        if k not in mats: mats.append(k)
        s["mat"] = mats.index(k)
    def matd(i, k):
        tex, override, (flags, colors, rest) = k
        color = lambda b: [b[2] / 255, b[1] / 255, b[0] / 255, b[3] / 255]
        body = msh_chunk(b"NAME", msh_text(override or "Material%d" % i))
        body += msh_chunk(b"DATA", struct.pack("<13f", *color(colors[:4]), *color(colors[4:8]), .3, .3, .3, 1, struct.unpack_from("<I", rest)[0]))
        body += msh_chunk(b"ATRB", bytes([atrb_flags(flags) if atrb is None else atrb, 0, 0, 0]))
        if tex: body += msh_chunk(b"TX0D", msh_text(tex + ".tga"))
        return msh_chunk(b"MATD", body)
    still = (1, 1, 1, 0, 0, 0, 1, 0, 0, 0)
    nodes = [(b["name"], b["parent"], 0, (1, 1, 1) + quaternion(b["rot"]) + tuple(b["pos"]), None) for b in tree]
    for n, s in enumerate(model["segments"]):
        v = s["vertices"]; s["tris"] = triangles(s["strip"])
        s["p"] = np.array([x["pos"] for x in v]); s["n"] = np.array([x["normal"] for x in v])
        if "skin" in s:
            for i, b in enumerate(s["skin"][1]):
                R, t = W[bones[s["bones"][b]]["name"]]; s["p"][i] = s["p"][i] @ R + t; s["n"][i] = s["n"][i] @ R
            nodes.append(("%s_skin%d" % (model["name"], n), tree[0]["name"], 1, still, s))
        elif s.get("bone") in place: nodes.append(("%s_part%d" % (model["name"], n), s["bone"], 4, still, s))
        else: nodes.append((s.get("bone") or model["name"], None, 4, still, s))       # one piece, no skeleton: the piece is the node
    if model["shadows"]:                                 # one hidden skin whose name starts with sv_: the munger drops a second one
        if any("skin" not in h for h in model["shadows"]): raise ValueError("a shadow without a skin is not supported")
        p, who, tris, own = [], [], [], sorted({b for h in model["shadows"] for b in h["bones"]})
        for h in model["shadows"]:
            tris += [tuple(len(p) + i for i in (f[0], f[k], f[k + 1])) for f in h["faces"] for k in range(1, len(f) - 1)]
            for q, k in zip(h["points"], h["skin"]): R, t = W[bones[h["bones"][k]]["name"]]; p.append(np.array(q) @ R + t); who.append(own.index(h["bones"][k]))
        p = np.array(p); nrm = np.zeros_like(p)
        for a, c, d in tris: nrm[[a, c, d]] += np.cross(p[c] - p[a], p[d] - p[a])
        nrm /= np.maximum(np.linalg.norm(nrm, axis=1), 1e-12)[:, None]
        nodes.append(("sv_" + model["name"], tree[0]["name"], 1, still, {"p": p, "n": nrm, "tris": tris, "skin": (1, who), "bones": own, "mat": 0, "vertices": [{"uv": (0, 0)}] * len(p), "hidden": True}))
    out = b""; everything = np.vstack([s["p"] for s in model["segments"]])
    for n, (nm, parent, kind, tran, s) in enumerate(nodes):
        body = msh_chunk(b"MTYP", struct.pack("<I", kind)) + msh_chunk(b"MNDX", struct.pack("<I", n + 1)) + msh_chunk(b"NAME", msh_text(nm))
        if parent: body += msh_chunk(b"PRNT", msh_text(parent))
        if not s or s.get("hidden"): body += msh_chunk(b"FLGS", struct.pack("<I", 1))   # bones, hardpoints and shadows are not drawn
        body += msh_chunk(b"TRAN", struct.pack("<10f", *tran))
        if s:
            array = lambda tag, fmt, items: msh_chunk(tag, struct.pack("<I", len(items)) + b"".join(struct.pack("<" + fmt, *i) for i in items))
            v = s["vertices"]
            g = msh_chunk(b"MATI", struct.pack("<I", s["mat"])) + array(b"POSL", "3f", s["p"])
            if "skin" in s: g += array(b"WGHT", "IfIfIfIf", [(b, 1, 0, 0, 0, 0, 0, 0) for b in s["skin"][1]])
            g += array(b"NRML", "3f", s["n"])
            if "color" in v[0]: g += array(b"CLRL", "4B", [x["color"] for x in v])
            g += array(b"UV0L", "2f", [x["uv"] for x in v])
            g += array(b"NDXL", "4H", [(3,) + t for t in s["tris"]]) + array(b"NDXT", "3H", s["tris"])
            strips = [(i | 0x8000 if k < 2 else i,) for st in stripify(s["tris"]) for k, i in enumerate(st)]
            g += array(b"STRP", "H", strips)
            if "skin" in s: body += msh_chunk(b"GEOM", msh_chunk(b"BBOX", bbox(s["p"])) + msh_chunk(b"SEGM", g) + array(b"ENVL", "I", [(place[bones[i]["name"]] + 1,) for i in s["bones"]]))
            else: body += msh_chunk(b"GEOM", msh_chunk(b"BBOX", bbox(s["p"])) + msh_chunk(b"SEGM", g))
        out += msh_chunk(b"MODL", body)
    head = msh_chunk(b"SINF", msh_chunk(b"NAME", msh_text(name)) + msh_chunk(b"FRAM", struct.pack("<IIf", 0, 1, 29.97)) + msh_chunk(b"BBOX", bbox(everything)))
    head += msh_chunk(b"MATL", struct.pack("<I", len(mats)) + b"".join(matd(i, k) for i, k in enumerate(mats)))
    skel = b""
    if bones:                                       # which nodes are bones and hardpoints
        skel = msh_chunk(b"SKL2", struct.pack("<I", len(bones)) + b"".join(struct.pack("<I4f", crc(b["name"]), 0, 1, 0, 0) for b in bones))
        skel += msh_chunk(b"BLN2", struct.pack("<I", len(bones)) + b"".join(struct.pack("<II", crc(b["name"]), 0) for b in bones))
    return msh_chunk(b"HEDR", msh_chunk(b"MSH2", head + out) + skel + msh_chunk(b"CL1L", b""))

def atrb_flags(flags):
    """The ATRB flags a material had in its .msh, from what the munger made of them (tried out with each bit)."""
    rest, out = flags, 0
    for bit, makes in ((0x80, 0x88), (0x40, 0x40), (0x20, 0x20), (0x10, 0x2), (0x08, 0x10004), (0x04, 0x4), (0x02, 0x10)):
        if rest & makes == makes: out |= bit; rest &= ~makes
    if rest & ~1: raise ValueError("material flags %x: no .msh flags are known for %x" % (flags, rest))
    return out if flags & 1 or out & 2 else out | 1

if __name__ == "__main__":
    import pprint
    m = read_modl(open(sys.argv[1], "rb").read())
    for s in m["segments"]:
        print(m["name"], "segment: %d vertices, %d strip indices, %d triangles, textures %s, flags %s" % (len(s["vertices"]), len(s["strip"]), len(triangles(s["strip"])), [t for _, t in s["textures"]], [hex(v["flags"]) + "/" + str(v["stride"]) + "/used" + str(v["used"]) for v in s["buffers"]]))
        pprint.pprint(s["vertices"][:2])
