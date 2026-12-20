"""Animation banks: reads the compiled form (a `zaf_` chunk with the skeleton, a `zaa_` chunk with the movements) and
writes the .msh files the Mod Tools' ZenAsset makes the bank from again: basepose.msh and one for each animation.

zaa_: SMNA (header), MINA (16 bytes for each animation: flags, 0, CRC of the name, frames, joints), TNJA (48 bytes for each
joint: CRC of the bone, where its 4 rotation and 3 position curves start, offset of each position, scale of all three),
TADA (the curves). A curve starts with a 16 bit value; then each byte is a step from the last frame, except 0x80 n (stay for n
frames) and 0x81 (a new 16 bit value follows). Rotations are in 1/2047.
Names are only kept as CRCs, so they have to be known (or guessed, and checked against the CRC)."""
import os, struct, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE]
import modl
from modl import crc, msh_chunk, msh_text

def curve(data, at, frames, offset, scale):
    out = []
    while len(out) < frames:
        value, = struct.unpack_from("<h", data, at); at += 2; out.append(offset + scale * value)
        while len(out) < frames:
            step, = struct.unpack_from("<b", data, at); at += 1
            if step == -127: break
            if step == -128: out += [offset + scale * value] * data[at]; at += 1
            else: value += step; out.append(offset + scale * value)
    return out[:frames]

def read_movements(b):
    """b: a zaa_ chunk or .zaa file. [{crc, frames, joints: [(crc of the bone, rotations, positions)]}], a value for each frame."""
    at = b.index(b"MINA"); part = {}
    for tag in (b"MINA", b"TNJA", b"TADA"):
        if b[at:at + 4] != tag: raise ValueError("no %s in the animations" % tag.decode())
        n, = struct.unpack_from("<I", b, at + 4); part[tag] = b[at + 8:at + 8 + n]; at += 8 + n
    out, joint = [], 0
    for i in range(len(part[b"MINA"]) // 16):
        _, _, name, frames, count = struct.unpack_from("<IIIHH", part[b"MINA"], 16 * i); joints = []
        for joint in range(joint, joint + count):
            f = struct.unpack_from("<I7I4f", part[b"TNJA"], 48 * joint)
            joints.append((f[0], list(zip(*(curve(part[b"TADA"], o, frames, 0, 1 / 2047) for o in f[1:5]))),
                           list(zip(*(curve(part[b"TADA"], o, frames, f[8 + k], f[11]) for k, o in enumerate(f[5:8]))))))
        joint += 1; out.append({"crc": name, "frames": frames, "joints": joints})
    return out

def read_skeleton(b, names):
    """b: a zaf_ chunk or .zaf file. The joints whose names are in `names`, as modl.read_skel gives them. The others are the
    meshes and cameras of the scene the bank was made in; they stand still, so what hangs on them moves to their parent."""
    at = b.index(b"LEKS"); end = at + 8 + struct.unpack_from("<I", b, at + 4)[0]; at += 8
    known = {crc(n): n for n in names}; rows = {}
    while at < end:
        n, = struct.unpack_from("<I", b, at + 4); f = struct.unpack_from("<I4f3f3I", b, at + 8); rows[f[0]] = f; at += 8 + n
    bones = []
    for c, f in rows.items():
        if c not in known: continue
        up = f[8]
        while up and up not in known:
            if max(map(abs, rows[up][1:4] + rows[up][5:8])) > 1e-5: raise ValueError("%s hangs on an unknown joint that is not at zero" % known[c])
            up = rows[up][8]
        bones.append({"name": known[c], "parent": known[up] if up else None, "q": f[1:5], "pos": f[5:8]})
    missing = set(names) - {b["name"] for b in bones}
    if missing: raise ValueError("the bank has no joints %s" % ", ".join(sorted(missing)))
    return modl.ordered(bones)

def marker_skin(bones):
    """A skin of one small triangle on each bone. ZenAsset makes an empty bank from a base pose without a skin."""
    import numpy as np
    place = {}; p = []
    for b in bones:
        x, y, z, w = b["q"]
        R = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y + z * w), 2 * (x * z - y * w)], [2 * (x * y - z * w), 1 - 2 * (x * x + z * z), 2 * (y * z + x * w)],
                      [2 * (x * z + y * w), 2 * (y * z - x * w), 1 - 2 * (x * x + y * y)]]); t = np.array(b["pos"])
        if b["parent"]: Rp, tp = place[b["parent"]]; R, t = R @ Rp, t @ Rp + tp
        place[b["name"]] = R, t; p += [t + d @ R for d in np.array([(0, 0, 0), (.02, 0, 0), (0, .02, 0)])]
    p = np.array(p); n = len(p); many = lambda tag, fmt, items: msh_chunk(tag, struct.pack("<I", len(items)) + b"".join(struct.pack("<" + fmt, *i) for i in items))
    seg = msh_chunk(b"MATI", struct.pack("<I", 0)) + many(b"POSL", "3f", p) + many(b"WGHT", "IfIfIfIf", [(i // 3, 1, 0, 0, 0, 0, 0, 0) for i in range(n)])
    seg += many(b"NRML", "3f", [(0, 0, 1)] * n) + many(b"UV0L", "2f", [(0, 0)] * n) + many(b"NDXL", "4H", [(3, i, i + 1, i + 2) for i in range(0, n, 3)])
    seg += many(b"NDXT", "3H", [(i, i + 1, i + 2) for i in range(0, n, 3)]) + many(b"STRP", "H", [(i | 0x8000 if i % 3 < 2 else i,) for i in range(n)])
    body = msh_chunk(b"MTYP", struct.pack("<I", 1)) + msh_chunk(b"MNDX", struct.pack("<I", len(bones) + 1)) + msh_chunk(b"NAME", msh_text("markers")) + msh_chunk(b"PRNT", msh_text(bones[0]["name"]))
    body += msh_chunk(b"TRAN", struct.pack("<10f", 1, 1, 1, 0, 0, 0, 1, 0, 0, 0))
    return msh_chunk(b"MODL", body + msh_chunk(b"GEOM", msh_chunk(b"BBOX", modl.bbox(p)) + msh_chunk(b"SEGM", seg) + many(b"ENVL", "I", [(i + 1,) for i in range(len(bones))])))

def to_msh(name, bones, keys, frames, skin=False):
    """The bytes of a .msh with a skeleton and one animation: keys is {bone: (rotations, positions)}."""
    nodes = b""
    for n, b in enumerate(bones):
        body = msh_chunk(b"MTYP", struct.pack("<I", 0)) + msh_chunk(b"MNDX", struct.pack("<I", n + 1)) + msh_chunk(b"NAME", msh_text(b["name"]))
        if b["parent"]: body += msh_chunk(b"PRNT", msh_text(b["parent"]))
        nodes += msh_chunk(b"MODL", body + msh_chunk(b"FLGS", struct.pack("<I", 1)) + msh_chunk(b"TRAN", struct.pack("<10f", 1, 1, 1, *b["q"], *b["pos"])))
    if skin: nodes += marker_skin(bones)
    box = struct.pack("<11f", 0, 0, 0, 1, 0, 1, 0, 1, 1, 1, 2)
    head = msh_chunk(b"SINF", msh_chunk(b"NAME", msh_text(name)) + msh_chunk(b"FRAM", struct.pack("<IIf", 0, frames - 1, 30)) + msh_chunk(b"BBOX", box))
    white = msh_chunk(b"NAME", msh_text("white")) + msh_chunk(b"DATA", struct.pack("<13f", 1, 1, 1, 1, 1, 1, 1, 1, .3, .3, .3, 1, 50)) + msh_chunk(b"ATRB", b"\0" * 4)
    head += msh_chunk(b"MATL", struct.pack("<I", 1) + msh_chunk(b"MATD", white))
    skl = msh_chunk(b"SKL2", struct.pack("<I", len(bones)) + b"".join(struct.pack("<II3f", crc(b["name"]), 0, 1, 0, 0) for b in bones))
    skl += msh_chunk(b"BLN2", struct.pack("<I", len(bones)) + b"".join(struct.pack("<II", crc(b["name"]), 0) for b in bones))
    moves = struct.pack("<I", len(keys))
    for bone, (rot, pos) in keys.items():
        moves += struct.pack("<4I", crc(bone), 0, len(pos), len(rot))
        moves += b"".join(struct.pack("<I3f", i, *p) for i, p in enumerate(pos)) + b"".join(struct.pack("<I4f", i, *q) for i, q in enumerate(rot))
    cycle = struct.pack("<I64sfIII", 1, b"fullanimation", 30, 0, 0, frames - 1)
    return msh_chunk(b"HEDR", msh_chunk(b"MSH2", head + nodes) + skl + msh_chunk(b"ANM2", msh_chunk(b"CYCL", cycle) + msh_chunk(b"KFR3", moves)) + msh_chunk(b"CL1L", b""))

def decompile(zaf, zaa, bones, names):
    """{file name: bytes} of the .msh files for a bank. bones: names its joints can have, names: those its animations can have."""
    tree = read_skeleton(zaf, bones); known = {crc(b["name"]): b["name"] for b in tree}; called = {crc(n): n for n in names}
    out = {"basepose.msh": to_msh("basepose", tree, {b["name"]: ([b["q"]] * 2, [b["pos"]] * 2) for b in tree}, 2, skin=True)}
    for a in read_movements(zaa):
        if a["crc"] not in called: raise ValueError("no name is known for animation %08x" % a["crc"])
        n = called[a["crc"]]
        out[n + ".msh"] = to_msh(n, tree, {known[c]: (rot, pos) for c, rot, pos in a["joints"] if c in known}, a["frames"])
    return out

def compile(folder, work):
    """(zaf_ chunk, zaa_ chunk) of the bank named like the folder, made by ZenAsset from its .msh files; None when that failed or something is missing."""
    import glob, shutil, modtools
    from lvl import chunk
    bank = os.path.basename(folder.rstrip("/")); shutil.rmtree(work, ignore_errors=True); os.makedirs(work)
    for f in glob.glob(folder + "/*.msh"): shutil.copy(f, work)
    modtools.run(work, "ZenAsset.exe", "/multimsh", "/writefiles", "/keepframe0", "/dest", bank + ".zaf", "/comp_debug", "0", platform=False)
    out = []; wanted = {crc(os.path.basename(f)[:-4]) for f in glob.glob(folder + "/*.msh")} - {crc("basepose")}
    for ext in ("zaf", "zaa"):
        if not os.path.isfile("%s/%s.%s" % (work, bank, ext)): return None
        out.append(chunk(ext.encode() + b"_", chunk(b"NAME", bank.encode() + b"\0") + chunk(b"BIN_", open("%s/%s.%s" % (work, bank, ext), "rb").read())))
    if b"TNOJ" not in out[0] or {a["crc"] for a in read_movements(out[1]) if a["joints"]} != wanted: return None      # it says nothing when it leaves things out
    return out
