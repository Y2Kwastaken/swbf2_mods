"""Check every mission against the installed game: runs each one in luajit with
stand-in functions (sim.lua) and looks up every file, map layer, sound bank,
unit class and command post it names.   python3 -I check.py <GameData>"""
import sys, os, struct, subprocess, re, functools
HERE = os.path.dirname(os.path.abspath(__file__)); G = sys.argv[1]
SCRIPTS = os.path.join(HERE, "../build/scripts")
bad = []

@functools.lru_cache(None)
def find(path):                       # case-insensitive, with ".."
    cur = G
    for p in path.replace("\\", "/").split("/"):
        if p in ("", "."): continue
        if p == "..": cur = os.path.dirname(cur); continue
        m = [x for x in os.listdir(cur) if x.lower() == p.lower()] if os.path.isdir(cur) else []
        if not m: return None
        cur = os.path.join(cur, m[0])
    return cur

def fnv(s):
    h = 0x811c9dc5
    for c in s.encode(): h = ((h ^ (c | 0x20)) * 0x01000193) & 0xffffffff
    return h

@functools.lru_cache(None)
def layers(f):                        # hashes of the lvl_ chunks at the top level
    out = set(); size = os.path.getsize(f)
    with open(f, "rb") as h:
        p = 8
        while p + 12 <= size:
            h.seek(p); t, n, x = struct.unpack("<4sII", h.read(12))
            if t == b"lvl_": out.add(x)
            p += 8 + ((n + 3) & ~3)
    return out

@functools.lru_cache(None)
def blob(f): return open(f, "rb").read().lower()
@functools.lru_cache(None)
def has(f, name):                     # the name on its own, ending in a zero byte
    b, k, i = blob(f), name.lower().encode() + b"\0", -1
    while (i := b.find(k, i + 1)) >= 0:
        if not re.match(rb"[a-z0-9_]", b[i-1:i]): return True
    return False

def run(what, sky):
    r = subprocess.run(["luajit", HERE + "/sim.lua", SCRIPTS if what != "addme" else os.path.join(HERE, "../src"), what, str(sky)], capture_output=True, text=True)
    if r.returncode: bad.append("%s: %s" % (what, r.stderr.strip())); print(bad[-1])
    return [l.split("\t") for l in r.stdout.splitlines()]

def check(m, sky):
    loaded, used, n = set(), [], 0
    world = None
    for c in run(m, sky):
        f, a = c[0], c[1:]
        def no(msg):
            e = "%s: %s" % (m, msg)
            if e not in bad: bad.append(e); print("  !!", e)
        if f in ("ReadDataFile", "OpenAudioStream"):
            n += 1
            path, _, bank = a[0].partition(";")
            file = find("data/_lvl_pc/" + path)
            if not file: no("no file " + a[0]); continue
            if bank and fnv(bank) not in layers(file): no("no bank %s in %s" % (bank, path))
            if f == "ReadDataFile" and "side" in path.lower():
                for k in a[1:]:
                    loaded.add(k.lower())
                    # a side file keeps each class in a lvl_ chunk named after it
                    if fnv(k) not in layers(file): no("no class %s in %s" % (k, path))
            elif f == "ReadDataFile" and a[1:]:
                for k in a[1:]:
                    # (most sky files have no such layer; the Dark Times missions ask anyway)
                    if fnv(k) not in layers(file) and "sky" not in path.lower(): no("no layer %s in %s" % (k, path))
                if not world: world = file
        elif f in ("AddUnitClass", "SetHeroClass"): used.append(a[1].lower())
        elif f == "CommandPost" and not has(world, a[0]): no("no command post %s" % a[0])
        elif f == "SetProperty":
            if not has(world, a[0]): no("no object " + a[0])
            used.append(a[2].lower())
        FUNCS.add(f)
    for u in used:
        e = "%s: class %s used but not loaded" % (m, u)
        if u not in loaded and e not in bad: bad.append(e); print("  !!", e)
    return n, len(set(used))

FUNCS = set()
maps = re.findall(r"^\t(\w+) = \{ --", open(os.path.join(HERE, "../src/bfxdt_maps.lua")).read(), re.M)
for m in maps:
    for e in "ab":
        r = [check(m + e + "_con", s) for s in (1, 2, 3)]
        print("%s%s_con  %d files, %d unit classes" % (m, e, r[0][0], r[0][1]))
d = [c for c in run("addme", 1) if c[0] == "AddDownloadableContent"]
print("addme registers", len(d), "missions")
exe = find("BattlefrontII.exe"); b = open(exe, "rb").read() if exe else b""
for f in sorted(FUNCS | {"unpack", "getn"}):
    if re.fullmatch(r"[A-Za-z_]+", f) and f not in ("CommandPost", "Start", "OnEnterRegion") and b and (f.encode() + b"\0") not in b: print("not an engine function:", f)
print("OK" if not bad else "%d problems" % len(bad)); sys.exit(bool(bad))
