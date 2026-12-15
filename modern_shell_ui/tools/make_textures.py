#!/usr/bin/env python3
"""Draws the flat "concept B" button textures for the menu mod.

Writes 64x64 32-bit uncompressed TGAs (same size/format as the game's own
interface textures) to src/textures/, named bfm_<original name>. The game's
buttons are a left cap, a stretched middle and a right cap, so each set is
drawn as one wide rounded panel and cut into those three pieces.

Also writes build/texture_preview.png to eyeball the result.
"""
import os
import sys
import math
from pathlib import Path
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(HERE, "src", "textures")
REF = os.path.join(HERE, "build")

ORIG_DIR = Path(os.environ.get("BF2_MODTOOLS", Path.home() / "BF2_ModTools")) / "data/Common/interface/PC"
S = 64          # texture size
SS = 4          # supersampling for smooth corners
RADIUS = 16     # corner radius (in 64px texture space)
BORDER = 4      # border width; textures are scaled down ~2-3x in game

# Concept B palette (warm dark panels, amber accent)
PANEL = (24, 20, 16, 225)       # normal button / tab fill
PANEL_EDGE = (84, 70, 54, 255)  # subtle warm border
SEL = (60, 45, 20, 240)         # selected tab / title fill
SEL_EDGE = (242, 184, 75, 255)  # amber accent
PRIMARY_SEL = (255, 212, 128, 255)  # Launch button, hovered
THUMB = (200, 170, 110, 255)    # scrollbar thumb

# Accent colours for Options > Modern UI. Amber is drawn with the plain
# bfm_ names; the others write only the textures that come out different,
# with their own prefix (the Lua side swaps "bfm_" for it).
ACCENTS = [
    # name,   prefix,  edge,            fill (selected),  hover (primary)
    ("amber", "bfm_",  (242, 184, 75),  (60, 45, 20),     (255, 212, 128)),
    ("blue",  "bfmb_", (96, 170, 245),  (22, 40, 64),     (165, 205, 255)),
    ("green", "bfmg_", (112, 204, 120), (24, 54, 30),     (172, 234, 176)),
    ("red",   "bfmr_", (236, 96, 84),   (66, 24, 20),     (250, 164, 152)),
]
PREFIX = "bfm_"


def set_accent(edge, fill, hover):
    global SEL, SEL_EDGE, PRIMARY_SEL, THUMB
    SEL = fill + (240,)
    SEL_EDGE = edge + (255,)
    PRIMARY_SEL = hover + (255,)
    THUMB = tuple(int(c * 0.8 + 25) for c in edge) + (255,)


def panel_strip(fill, edge):
    """A rounded panel 3 tiles wide (left cap | middle | right cap)."""
    w, h = 3 * S * SS, S * SS
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    r = RADIUS * SS
    d.rounded_rectangle([0, 0, w - 1, h - 1], radius=r, fill=edge)
    b = BORDER * SS
    d.rounded_rectangle([b, b, w - 1 - b, h - 1 - b], radius=max(r - b, 1), fill=fill)
    im = im.resize((3 * S, S), Image.LANCZOS)
    return [im.crop((i * S, 0, (i + 1) * S, S)) for i in range(3)]


def dropdown_cap(right_cap):
    """Right cap with a soft-white down chevron, for dropdown boxes."""
    big = right_cap.resize((S * SS, S * SS), Image.LANCZOS)
    d = ImageDraw.Draw(big)
    cx, cy, w, h = 26 * SS, 30 * SS, 9 * SS, 5 * SS
    d.line([(cx - w, cy - h), (cx, cy + h), (cx + w, cy - h)],
           fill=(243, 237, 228, 255), width=4 * SS, joint="curve")
    return big.resize((S, S), Image.LANCZOS)


def underline(part):
    """Transparent tile with a 4px amber bar near the bottom."""
    big = Image.new("RGBA", (S * SS, S * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    x0 = 10 * SS if part == "left" else 0
    x1 = (S - 10) * SS if part == "right" else S * SS
    d.rounded_rectangle([x0, 54 * SS, x1, 58 * SS], radius=2 * SS, fill=SEL_EDGE)
    return big.resize((S, S), Image.LANCZOS)


def save_tga(im, name):
    if PREFIX != "bfm_" and name.startswith("bfm_"):
        name = PREFIX + name[4:]
    path = os.path.join(OUT, name + ".tga")
    im.save(path, format="TGA", compression=None)
    return path


def main():
    global PREFIX
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(REF, exist_ok=True)
    for f in os.listdir(OUT):  # old accent variants
        if f.endswith(".tga") and f[:5] in ("bfmb_", "bfmg_", "bfmr_"):
            os.remove(os.path.join(OUT, f))
    written = []
    variants = []
    for name, prefix, edge, fill, hover in ACCENTS:
        PREFIX = prefix
        set_accent(edge, fill, hover)
        files = draw_all()
        if prefix == "bfm_":
            written += files
            continue
        for path in files:
            base = os.path.join(OUT, "bfm_" + os.path.basename(path)[len(prefix):])
            if Image.open(path).tobytes() == Image.open(base).tobytes():
                os.remove(path)  # same as amber: the Lua side keeps the bfm_ one
            else:
                variants.append(path)
    PREFIX = "bfm_"
    set_accent(*ACCENTS[0][2:])
    written += gog_logo()
    # names that have variants, for build.sh (req list + Lua table)
    names = sorted({"bfm_" + os.path.basename(p)[5:-4] for p in variants})
    with open(os.path.join(REF, "accent_textures.txt"), "w") as f:
        f.write("\n".join(names) + "\n")
    with open(os.path.join(REF, "accent_variants.txt"), "w") as f:
        f.write("\n".join(sorted(os.path.basename(p)[:-4] for p in variants)) + "\n")
    print(f"wrote {len(written)} textures + {len(variants)} accent variants to {OUT}")
    return 0


LOGO = os.path.join(HERE, "src", "art", "gog_galaxy_logo.png")
LOGO_COLOUR = (232, 228, 220)


def gog_logo():
    """GOG Galaxy's logo (src/art, rendered from Wikimedia Commons'
    GOG_Galaxy_logo.svg) laid out wide for the 128x32 spot the GameSpy logo
    used: the gog.com mark, then GALAXY. Two halves, as the game draws it."""
    src = Image.open(LOGO).convert("RGBA")
    alpha = src.split()[3]
    w, h = src.size
    rows = [alpha.crop((0, y, w, y + 1)).getextrema()[1] > 20 for y in range(h)]
    bands, start = [], None
    for y, r in enumerate(rows + [False]):
        if r and start is None:
            start = y
        elif not r and start is not None:
            bands.append((start, y))
            start = None
    if len(bands) != 2:
        sys.exit("!! GOG logo: expected the mark and the word, found %d parts" % len(bands))
    mark = alpha.crop((0, bands[0][0], w, bands[0][1]))
    word = alpha.crop((0, bands[1][0], w, bands[1][1]))
    word = word.crop(word.getbbox())
    k = 8                                  # supersampling
    W, H = 256 * k, 64 * k
    a = Image.new("L", (W, H), 0)
    mh = 54 * k
    mw = round(mark.width * mh / mark.height)
    a.paste(mark.resize((mw, mh), Image.LANCZOS), (5 * k, (H - mh) // 2))
    x0 = 5 * k + mw + 14 * k
    ww = W - x0 - 8 * k
    wh = round(word.height * ww / word.width)
    a.paste(word.resize((ww, wh), Image.LANCZOS), (x0, (H - wh) // 2))
    im = Image.new("RGBA", (W, H), LOGO_COLOUR + (0,))
    im.putalpha(a)
    im = im.resize((256, 64), Image.LANCZOS)
    return [save_tga(im.crop((0, 0, 128, 64)), "bfm_gog_logo_l"),
            save_tga(im.crop((128, 0, 256, 64)), "bfm_gog_logo_r")]


def draw_all():
    normal = panel_strip(PANEL, PANEL_EDGE)
    selected = panel_strip(SEL, SEL_EDGE)

    # Tabs: the game shows the base name when selected and the
    # _highlighted name otherwise (red vs grey in the original).
    written = []
    for part, img in zip(["left", "mid", "right"], selected):
        written.append(save_tga(img, f"bfm_headerbutton{part}"))
    for part, img in zip(["left", "mid", "right"], normal):
        written.append(save_tga(img, f"bfm_headerbutton{part}_highlighted"))

    # Vertical button lists: every row gets the same flat panel
    left, mid, right = normal
    for row in ("up", "mid", "bot"):
        written.append(save_tga(left, f"bfm_bf2_buttons_{row}left"))
        written.append(save_tga(right, f"bfm_bf2_buttons_{row}right"))
    written.append(save_tga(mid, "bfm_bf2_buttons_items_center"))

    # Button list title bar: accent panel
    tleft, tmid, tright = selected
    written.append(save_tga(tleft, "bfm_bf2_buttons_topleft"))
    written.append(save_tga(tright, "bfm_bf2_buttons_topright"))
    written.append(save_tga(tmid, "bfm_bf2_buttons_title_center"))

    # PC push buttons (Accept, Delete, ...) and dropdowns
    written.append(save_tga(left, "bfm_bf2_basicbutton_left"))
    written.append(save_tga(mid, "bfm_bf2_basicbutton_mid"))
    written.append(save_tga(right, "bfm_bf2_basicbutton_right"))
    written.append(save_tga(dropdown_cap(right), "bfm_bf2_dropdown_arrow"))

    # Page row (second tab row): no box; amber underline when selected
    for part in ("left", "mid", "right"):
        written.append(save_tga(underline(part), f"bfm_subtab_{part}"))
        written.append(save_tga(Image.new("RGBA", (S, S), (0, 0, 0, 0)), f"bfm_subtab_{part}_highlighted"))

    # Mode cards (single image, stretched to ~236x250 in game)
    for name, fill, edge in (("bfm_card", PANEL, PANEL_EDGE), ("bfm_card_sel", SEL, SEL_EDGE)):
        C = 256
        big = Image.new("RGBA", (C * SS, C * SS), (0, 0, 0, 0))
        d = ImageDraw.Draw(big)
        d.rounded_rectangle([0, 0, C * SS - 1, C * SS - 1], radius=22 * SS, fill=edge)
        bw = 4 * SS if name == "bfm_card_sel" else 3 * SS
        d.rounded_rectangle([bw, bw, C * SS - 1 - bw, C * SS - 1 - bw], radius=22 * SS - bw, fill=fill)
        written.append(save_tga(big.resize((C, C), Image.LANCZOS), name))

    # Plain button panel (single image, ~236x34 in game)
    for name, fill, edge in (("bfm_btn", PANEL, PANEL_EDGE), ("bfm_btn_sel", SEL, SEL_EDGE),
                             # primary action (Instant Action's Launch): solid amber, lighter on hover
                             ("bfm_btn_primary", SEL_EDGE, SEL_EDGE), ("bfm_btn_primary_sel", PRIMARY_SEL, PRIMARY_SEL)):
        W, H = 256, 32
        big = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
        d = ImageDraw.Draw(big)
        d.rounded_rectangle([0, 0, W * SS - 1, H * SS - 1], radius=7 * SS, fill=edge)
        bw = 2 * SS
        d.rounded_rectangle([bw, bw, W * SS - 1 - bw, H * SS - 1 - bw], radius=5 * SS, fill=fill)
        written.append(save_tga(big.resize((W, H), Image.LANCZOS), name))

    # 9-slice frames, 128x128 (game uses 32px corners). Same layout as the
    # originals: one box drawn edge to edge.
    for name, fill in (("bfm_border_3_pieces", (16, 14, 11, 150)),
                       ("bfm_border_3a_pieces", SEL[:3] + (200,)),   # active/typing: amber
                       ("bfm_border_dropdown", (24, 20, 16, 245)),
                       ("bfm_border_popup", (18, 15, 12, 250)),
                       # in-game panels sit over the 3D view: nearly solid
                       ("bfm_border_3_pieces_solid", (16, 14, 11, 225))):
        B = 128
        big = Image.new("RGBA", (B * SS, B * SS), (0, 0, 0, 0))
        d = ImageDraw.Draw(big)
        d.rounded_rectangle([2 * SS, 2 * SS, (B - 2) * SS - 1, (B - 2) * SS - 1],
                            radius=14 * SS, fill=SEL_EDGE if "3a" in name else PANEL_EDGE)
        bw = 3 * SS
        d.rounded_rectangle([2 * SS + bw, 2 * SS + bw, (B - 2) * SS - 1 - bw, (B - 2) * SS - 1 - bw],
                            radius=14 * SS - bw, fill=(0, 0, 0, 0))
        inner = Image.new("RGBA", big.size, (0, 0, 0, 0))
        di = ImageDraw.Draw(inner)
        di.rounded_rectangle([2 * SS + bw, 2 * SS + bw, (B - 2) * SS - 1 - bw, (B - 2) * SS - 1 - bw],
                             radius=14 * SS - bw, fill=fill)
        big = Image.alpha_composite(inner, big)
        written.append(save_tga(big.resize((B, B), Image.LANCZOS), name))

    # Small widgets: radio buttons, slider knob, scrollbar, list cursor
    def canvas(w, h):
        im = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
        return im, ImageDraw.Draw(im)

    def done(im, w, h, name):
        written.append(save_tga(im.resize((w, h), Image.LANCZOS), name))

    RING = (200, 190, 175, 255)
    im, d = canvas(32, 32)                                   # radio off: empty ring
    d.ellipse([5 * SS, 5 * SS, 27 * SS, 27 * SS], outline=RING, width=3 * SS)
    done(im, 32, 32, "bfm_bf2_radiobutton_off")
    im, d = canvas(32, 32)                                   # radio on: amber ring + dot
    d.ellipse([5 * SS, 5 * SS, 27 * SS, 27 * SS], outline=SEL_EDGE, width=3 * SS)
    d.ellipse([11 * SS, 11 * SS, 21 * SS, 21 * SS], fill=SEL_EDGE)
    done(im, 32, 32, "bfm_bf2_radiobutton_on")
    im, d = canvas(16, 16)                                   # slider knob
    d.rounded_rectangle([4 * SS, 1 * SS, 12 * SS, 15 * SS], radius=3 * SS, fill=SEL_EDGE)
    done(im, 16, 16, "bfm_slider_fg")
    im, d = canvas(32, 32)                                   # scrollbar thumb
    d.rounded_rectangle([10 * SS, 0, 22 * SS, 32 * SS - 1], radius=5 * SS, fill=THUMB)
    done(im, 32, 32, "bfm_bf2_buttons_scroll_tab")
    im, d = canvas(32, 32)                                   # scrollbar track
    d.rounded_rectangle([12 * SS, 0, 20 * SS, 32 * SS - 1], radius=4 * SS, fill=(60, 52, 42, 200))
    done(im, 32, 32, "bfm_bf2_buttons_scroll_box")
    # playlist up/down button (down is the same image flipped by the game)
    im, d = canvas(32, 32)
    d.ellipse([2 * SS, 2 * SS, 30 * SS, 30 * SS], fill=(24, 20, 16, 230), outline=SEL_EDGE, width=2 * SS)
    d.polygon([(16 * SS, 9 * SS), (23 * SS, 20 * SS), (9 * SS, 20 * SS)], fill=SEL_EDGE)
    done(im, 32, 32, "bfm_window_arrow_solo")

    # checkboxes (mode / era lists, login options); same box as the original
    im, d = canvas(32, 32)
    d.rounded_rectangle([5 * SS, 5 * SS, 27 * SS, 27 * SS], radius=4 * SS, outline=RING, width=2 * SS)
    done(im, 32, 32, "bfm_check_no")
    im, d = canvas(32, 32)
    d.rounded_rectangle([5 * SS, 5 * SS, 27 * SS, 27 * SS], radius=4 * SS, fill=SEL_EDGE)
    d.line([(10 * SS, 16 * SS), (14 * SS, 21 * SS), (22 * SS, 11 * SS)], fill=(30, 22, 10, 255), width=3 * SS, joint="curve")
    done(im, 32, 32, "bfm_check_yes")

    # Mode card icons, 128x128 line art; normal (cream) and _sel (amber)
    def icon(kind, col):
        I = 128
        im, d = canvas(I, I)
        w = 6 * SS
        c = I * SS // 2
        if kind == "instant":          # crosshair
            r = 40 * SS
            d.ellipse([c - r, c - r, c + r, c + r], outline=col, width=w)
            for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0)):
                d.line([(c + dx * 22 * SS, c + dy * 22 * SS), (c + dx * 56 * SS, c + dy * 56 * SS)], fill=col, width=w)
            d.ellipse([c - 6 * SS, c - 6 * SS, c + 6 * SS, c + 6 * SS], fill=col)
        elif kind == "gc":             # ringed planet
            r = 30 * SS
            ring = Image.new("RGBA", im.size, (0, 0, 0, 0))
            ImageDraw.Draw(ring).ellipse([c - 58 * SS, c - 18 * SS, c + 58 * SS, c + 18 * SS],
                                         outline=col, width=w)
            ring = ring.rotate(20, resample=Image.BICUBIC, center=(c, c))
            # ring goes behind the planet on its upper half: cut it out there
            cut = Image.new("L", im.size, 255)
            dc = ImageDraw.Draw(cut)
            dc.ellipse([c - r - w, c - r - w, c + r + w, c + r + w], fill=0)
            dc.rectangle([0, c, I * SS, I * SS], fill=255)
            # keep the front (lower) half crossing over the planet
            ra = ring.split()[3]
            ring.putalpha(Image.composite(ra, Image.new("L", im.size, 0), cut))
            d.ellipse([c - r, c - r, c + r, c + r], outline=col, width=w)
            im.alpha_composite(ring)
        elif kind == "join":           # server list: three stacked rows
            for k in (-1, 0, 1):
                y = c + k * 34 * SS
                d.rounded_rectangle([c - 50 * SS, y - 12 * SS, c + 50 * SS, y + 12 * SS],
                                    radius=5 * SS, outline=col, width=w)
                d.ellipse([c + 30 * SS, y - 4 * SS, c + 38 * SS, y + 4 * SS], fill=col)
        elif kind == "host":           # plus in a circle
            r = 46 * SS
            d.ellipse([c - r, c - r, c + r, c + r], outline=col, width=w)
            d.line([(c, c - 24 * SS), (c, c + 24 * SS)], fill=col, width=w)
            d.line([(c - 24 * SS, c), (c + 24 * SS, c)], fill=col, width=w)
        elif kind == "leader":         # podium
            b = c + 46 * SS
            d.rectangle([c - 18 * SS, c - 22 * SS, c + 18 * SS, b], outline=col, width=w)
            d.rectangle([c - 54 * SS, c + 4 * SS, c - 18 * SS, b], outline=col, width=w)
            d.rectangle([c + 18 * SS, c + 20 * SS, c + 54 * SS, b], outline=col, width=w)
            st = [(c + 15 * SS * math.cos(math.radians(-90 + 36 * k)) * (1 if k % 2 == 0 else 0.45),
                   c - 46 * SS + 15 * SS * math.sin(math.radians(-90 + 36 * k)) * (1 if k % 2 == 0 else 0.45))
                  for k in range(10)]
            d.polygon(st, fill=col)
        else:                          # campaign: flag on a pole
            x0 = c - 34 * SS
            d.line([(x0, c - 52 * SS), (x0, c + 54 * SS)], fill=col, width=w)
            d.polygon([(x0, c - 50 * SS), (c + 44 * SS, c - 36 * SS), (c + 16 * SS, c - 18 * SS),
                       (c + 44 * SS, c), (x0, c + 4 * SS)], outline=col, width=w)
            d.line([(x0 - 16 * SS, c + 54 * SS), (x0 + 16 * SS, c + 54 * SS)], fill=col, width=w)
        return im

    for kind in ("instant", "gc", "campaign", "join", "host", "leader"):
        done(icon(kind, (235, 226, 210, 255)), 128, 128, f"bfm_icon_{kind}")
        done(icon(kind, SEL_EDGE), 128, 128, f"bfm_icon_{kind}_sel")

    # list cursor: the game's own outline (same geometry), recoloured amber
    src = Image.open(ORIG_DIR / "listbox_cursor.tga").convert("RGBA")
    px = [(SEL_EDGE[0], SEL_EDGE[1], SEL_EDGE[2], al) for (_, _, _, al) in src.getdata()]
    cur = Image.new("RGBA", src.size)
    cur.putdata(px)
    written.append(save_tga(cur, "bfm_listbox_cursor"))

    # Solid black for the background dim layer (alpha set in Lua)
    written.append(save_tga(Image.new("RGBA", (S, S), (0, 0, 0, 255)), "bfm_dim"))

    # Shell background: warm charcoal, a soft amber glow behind the top
    # centre, darker toward the bottom and corners. Stretched to 4:3 by the
    # game, so drawn at 512x384-ish proportions on a 512 square. A little
    # noise hides gradient banding.
    import random
    rnd = random.Random(7)
    top = max(SEL_EDGE[:3])
    GW = [c / top for c in SEL_EDGE[:3]] if PREFIX != "bfm_" else [1.0, 0.72, 0.35]
    BW = 512
    bg = Image.new("RGBA", (BW, BW))
    px = bg.load()
    for y in range(BW):
        fy = y / (BW - 1)
        for x in range(BW):
            fx = x / (BW - 1)
            base = 30 - 18 * fy                                  # top 30 -> bottom 12
            gx, gy = (fx - 0.5) * 1.3, (fy - 0.12) * 1.6
            glow = max(0.0, 1.0 - math.hypot(gx, gy)) ** 2 * 22  # amber glow
            vx, vy = fx - 0.5, fy - 0.5
            vig = 1.0 - 0.45 * min(1.0, (vx * vx + vy * vy) * 2.2)
            n = rnd.uniform(-1.2, 1.2)
            r = (base + glow * GW[0] + n) * vig
            g = (base * 0.88 + glow * GW[1] + n) * vig
            b = (base * 0.72 + glow * GW[2] + n) * vig
            px[x, y] = (int(max(0, r)), int(max(0, g)), int(max(0, b)), 255)
    written.append(save_tga(bg, "bfm_bg"))

    if PREFIX != "bfm_":
        return written
    # Preview: textures stretched to roughly in-game proportions
    prev = Image.new("RGBA", (560, 150), (10, 9, 7, 255))
    def bar(pieces, x, y, w, h):
        capw = h  # caps keep a square aspect, like the game
        prev.alpha_composite(pieces[0].resize((capw, h), Image.LANCZOS), (x, y))
        prev.alpha_composite(pieces[1].resize((w - 2 * capw, h), Image.LANCZOS), (x + capw, y))
        prev.alpha_composite(pieces[2].resize((capw, h), Image.LANCZOS), (x + w - capw, y))
    bar(selected, 20, 20, 160, 26)
    bar(normal, 190, 20, 160, 26)
    bar(normal, 360, 20, 160, 26)
    for i in range(3):
        bar(normal, 20, 64 + i * 26, 240, 22)
    bar(selected, 300, 64, 240, 22)
    prev.convert("RGB").save(os.path.join(REF, "texture_preview.png"))

    return written


if __name__ == "__main__":
    sys.exit(main())
