"""Textures of side files as pictures and back.

  textures.py png <tex_.chunk> <out.png>        a lifted tex_ chunk (DXT1/3/5, the first mip) as a picture

`to_image` is for the tools; `munge` makes tex_ chunks from pictures with the Mod Tools' pc_TextureMunge."""
import os, struct, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE]
from lvl import chunk, chunks, text
from PIL import Image

def info(b):
    """(name, fourcc, width, height, mips) of a tex_ chunk's body."""
    name, fmt = None, None
    for t, x, y in chunks(b, 0, len(b)):
        if t == b"NAME": name = text(b[x:y])
        if t == b"FMT_" and fmt is None:
            for k, p, q in chunks(b, x, y):
                if k == b"INFO": fmt = struct.unpack_from("<4sHHHHI", b, p)
    return name, fmt[0].decode(), fmt[1], fmt[2], fmt[4]

def to_image(chunk_bytes):
    """The first mip of the first format of a tex_ chunk (as lifted: tag, size, body) as a PIL image."""
    b = chunk_bytes[8:]; name, fourcc, w, h, mips = info(b)
    for t, x, y in chunks(b, 0, len(b)):
        if t == b"FMT_":
            for k, p, q in chunks(b, x, y):
                if k == b"FACE":
                    for k2, p2, q2 in chunks(b, p, q):
                        body = next(b[p3:q3] for k3, p3, q3 in chunks(b, p2, q2) if k3 == b"BODY")
                        dds = b"DDS " + struct.pack("<7I44x", 124, 0x81007, h, w, len(body), 0, 1) + struct.pack("<II4s5I", 32, 4, fourcc.encode(), 0, 0, 0, 0, 0) + struct.pack("<5I", 0x1000, 0, 0, 0, 0)
                        import io
                        return Image.open(io.BytesIO(dds + bytes(body))).convert("RGBA")
    raise ValueError("no picture in %s" % name)

if __name__ == "__main__":
    if len(sys.argv) == 4 and sys.argv[1] == "png": to_image(open(sys.argv[2], "rb").read()).save(sys.argv[3])
    else: sys.exit(__doc__)
