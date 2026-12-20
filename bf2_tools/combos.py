"""Melee combos: the compiled form (a `comb` chunk) back to the .combo text that the Mod Tools' ConfigMunge makes it from.

A command is a DATA chunk: number of its name (fnv), how many arguments, the arguments (a float, or where a text starts),
the length of the texts, the texts. A SCOP chunk after it is its { } block. The names come from the .combo files of the Mod Tools."""
import glob, os, re, struct, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE]
from lvl import chunk, chunks, fnv

def words():
    """{number: name} of every command in the Mod Tools' combos, comments included."""
    import modtools
    out = {}
    for f in glob.glob(modtools.TOOLS + "/assets/**/*.combo", recursive=True):
        for w in re.findall(r"[A-Za-z_]\w+", open(f, encoding="latin1").read()): out.setdefault(fnv(w), w)
    return out

def arguments(body, known):
    n = body[4]
    # (in "AnimatedMove() // Animation controls velocity" without a ; the munger took the words of the comment for arguments)
    if sum(struct.unpack_from("<I", body, 5 + 4 * i)[0] in known for i in range(n)) > 1: return ""
    texts = body[9 + 4 * n:]; out = []
    for i in range(n):
        at, = struct.unpack_from("<I", body, 5 + 4 * i)
        if 4 * n <= at < 4 * n + len(texts): out.append('"%s"' % texts[at - 4 * n:].split(b"\0")[0].decode("latin1"))
        else: out.append("%.6g" % struct.unpack_from("<f", body, 5 + 4 * i))
    return ", ".join(out)

def decompile(b):
    """The text of a .combo. b: a comb chunk."""
    known = words(); lines = []
    def block(s, e, depth):
        for t, x, y in chunks(b, s, e, False):
            pad = "    " * depth
            if t == b"DATA":
                name, = struct.unpack_from("<I", b, x)
                if name not in known: raise ValueError("no name is known for command %08x" % name)
                lines.append("%s%s(%s);" % (pad, known[name], arguments(b[x:y], known)))
            elif t == b"SCOP": lines[-1] = lines[-1][:-1]; lines.append(pad + "{"); block(x, y, depth + 1); lines.append(pad + "}")
    block(8, len(b), 0)
    return "\n".join(lines) + "\n"

def compile(folder, work):
    """{name: comb chunk} of the .combo files in a folder."""
    import shutil, modtools
    files = sorted(glob.glob(folder + "/*.combo")); out = {}
    if not files: return out
    shutil.rmtree(work, ignore_errors=True); os.makedirs(work + "/munged")
    for f in files: shutil.copy(f, work)
    modtools.run(work, "ConfigMunge.exe", "-inputfile", "*.combo", "-sourcedir", ".", "-outputdir", "munged")
    for f in files:
        name = os.path.basename(f)[:-6]; made = next(iter(glob.glob("%s/munged/%s.*" % (work, name))), None)
        d = open(made, "rb").read() if made else b""
        part = next((d[x - 8:x] + d[x:y] + b"\0" * (-(y - x) % 4) for t, x, y in chunks(d, 8, len(d)) if t == b"comb"), None) if d else None
        if not part: return None
        out[name] = part
    return out
