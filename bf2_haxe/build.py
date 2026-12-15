#!/usr/bin/env python3
"""Builds a Haxe mission project into a SWBF2 addon.

  ./build.py examples/taris             build -> examples/taris/build/addon/<ID>
  ./build.py examples/taris --install   build, then copy it to the game
  ./build.py examples/taris --check     only compile and try it out, do not pack

Paths come from build.local next to this file (see README.md)."""
import functools, json, os, re, shutil, struct, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE + "/tools", HERE + "/../tools"]
from lua50 import convert, Unsupported
from lvltext import core_lvl, fnv, BFX_NAMES

SHARED = ["setup_teams", "Objective", "MultiObjectiveContainer", "ObjectiveConquest", "ObjectiveCTF", "ObjectiveOneFlagCTF", "ObjectiveTDM", "ObjectiveAssault", "SoundEvent_ctf"]
BIGGEST_INT = 2 ** 24            # whole numbers above this are rounded by the game

def stop(msg): sys.exit("!! " + msg)
def settings():
    s = {"BF2_MODTOOLS": "~/BF2_ModTools", "SWBF2_GAMEDATA": ""}
    if os.path.exists(HERE + "/build.local"):
        s.update(re.findall(r'^(\w+)="?([^"\n]*)"?', open(HERE + "/build.local").read(), re.M))
    return {k: os.path.expanduser(os.path.expandvars(os.environ.get(k, v))) for k, v in s.items()}
S = settings(); G = S["SWBF2_GAMEDATA"]

def addme(cfg):
    q = lambda s: '"%s"' % s
    o = ["-- Written by bf2_haxe/build.py", "local function Add(entry, missions)",
         "	table.insert(sp_missionselect_listbox_contents, entry)", "	table.insert(mp_missionselect_listbox_contents, entry)",
         "	for _, mission in ipairs(missions) do AddDownloadableContent(string.sub(entry.mapluafile, 1, -6), mission, 4) end", "end", ""]
    for m in cfg["maps"]:
        flags = "".join(", era_%s = 1" % e for e in m["eras"]) + "".join(", mode_%s_%s = 1" % (d, e) for d in m["modes"] for e in m["eras"])
        o.append('Add({ isModLevel = 1, mapluafile = "%s%%s_%%s"%s }, { %s })' % (m["id"], flags, ", ".join(q(n) for n in missions(m))))
    o.append('ReadDataFile("..\\\\..\\\\addon\\\\%s\\\\data\\\\_LVL_PC\\\\core.lvl")' % cfg["id"])
    return "\n".join(o) + "\n"

def missions(m): return [m["id"] + e + "_" + d for d in m["modes"] for e in m["eras"]]

def build_scripts(project, cfg, b):
    """Haxe -> Lua 5.0, plus one small script per mission."""
    if subprocess.run(["haxe", "build.hxml", "-D", "bf2-missions=" + b + "/missions.txt"], cwd=project).returncode: sys.exit(1)
    code = open(project + "/build/haxe.lua").read()
    try: code = convert(code)
    except Unsupported as e: stop("build/haxe.lua " + str(e))
    for n in re.findall(r"(?<![\w.\"])\d{8,}(?![\w.])", code):
        if BIGGEST_INT < int(n) and n not in ("2147483648", "2147483647", "2251798999999999"): print("== note: %s is too big for the game's numbers, it will be rounded" % n)
    open(b + "/scripts/%s.lua" % cfg["script"], "w").write(open(HERE + "/tools/shim.lua").read() + code)
    want = [n for m in cfg["maps"] for n in missions(m)]
    have = open(b + "/missions.txt").read().split() if os.path.exists(b + "/missions.txt") else []
    if set(want) != set(have):
        stop("addon.json and Main.hx list different missions\n   only in addon.json: %s\n   only in Main.hx:    %s" % (sorted(set(want) - set(have)), sorted(set(have) - set(want))))
    common = S["BF2_MODTOOLS"] + "/data/Common/scripts/"
    if not os.path.isdir(common): stop("Mod Tools not found at %s (BF2_MODTOOLS in build.local)" % S["BF2_MODTOOLS"])
    for s in SHARED: shutil.copy(common + s + ".lua", b + "/scripts/")
    stock = ["setup_teams"] + [s for s in SHARED[3:8] if s + ":New" in code]
    for n in want:
        open(b + "/scripts/%s.lua" % n, "w").write("".join('ScriptCB_DoFile("%s")\n' % s for s in stock + [cfg["script"]]) + 'BF2HX_start("%s")\n' % n)
    return want

# Trying it out ---------------------------------------------------------------
@functools.lru_cache(None)
def find(path):                        # case-insensitive, with ".."
    cur = G + "/data/_lvl_pc"
    for p in path.replace("\\", "/").split("/"):
        if p == "..": cur = os.path.dirname(cur); continue
        m = [x for x in os.listdir(cur) if x.lower() == p.lower()] if os.path.isdir(cur) else []
        if not m: return None
        cur = os.path.join(cur, m[0])
    return cur

@functools.lru_cache(None)
def layers(f):                         # hashes of the lvl_ chunks in a file
    out, p, size = set(), 8, os.path.getsize(f)
    with open(f, "rb") as h:
        while p + 12 <= size:
            h.seek(p); t, n, x = struct.unpack("<4sII", h.read(12))
            if t == b"lvl_": out.add(x)
            p += 8 + ((n + 3) & ~3)
    return out

def try_out(names, b):
    """Run each mission in luajit and look up the files and layers it reads."""
    if not shutil.which("luajit"): print("== luajit is not installed, skipping the trial run"); return
    bad = []
    for n in names:
        for seed in "123":
            r = subprocess.run(["luajit", HERE + "/tools/sim.lua", b + "/scripts", n, seed], capture_output=True, text=True)
            calls = [l.split("\t") for l in r.stdout.splitlines()]
            if r.returncode: bad.append("%s stops with: %s" % (n, r.stderr.strip())); break
            loaded, used = set(), set()
            for f, *a in calls:
                if f in ("AddUnitClass", "SetHeroClass"): used.add(a[1].lower())
                if f not in ("ReadDataFile", "OpenAudioStream"): continue
                path, _, bank = a[0].partition(";")
                if f == "ReadDataFile": loaded |= {x.lower() for x in a[1:]}
                if not G or path.startswith("dc:"): continue
                file = find(path)
                if not file: bad.append("%s: the game has no file %s" % (n, path)); continue
                for k in ([bank] if bank else []) + (a[1:] if f == "ReadDataFile" else []):
                    # (most Dark Times sky files lack the layer their own missions name)
                    if fnv(k) not in layers(file) and "sky" not in path.lower(): bad.append("%s: no %s in %s" % (n, k, path))
            bad += ["%s: %s is used but not loaded" % (n, u) for u in sorted(used - loaded)]
        else: print("== %s runs: %d calls to the game, %d unit classes" % (n, len(calls), len(used)))
    if bad: stop("\n!! ".join(dict.fromkeys(bad)))

# Packing ---------------------------------------------------------------------
def pack(cfg, names, b):
    mt = S["BF2_MODTOOLS"]; tools = mt + "/ToolsFL/bin"; common = mt + "/data/Common"
    if not os.path.isdir(tools): stop("Mod Tools not found at %s (BF2_MODTOOLS in build.local)" % mt)
    prefix = os.path.expanduser("~/.wine-bf2modtools")
    if not os.path.exists(prefix + "/drive_c/windows/syswow64/kernel32.dll"): stop("run modern_shell_ui/build.sh once first (it makes the Wine prefix)")
    env = dict(os.environ, WINEPREFIX=prefix, WINEDEBUG="-all", WINEDLLOVERRIDES="mscoree,mshtml=;winex11.drv,winewayland.drv=")
    out = b + "/addon/" + cfg["id"]
    for d in ("mission", "munged", "addme", "addon/%s/data/_LVL_PC" % cfg["id"]): os.makedirs(b + "/" + d)
    shutil.copy(common + "/mission/ingame_movies.mcfg", b + "/mission/")
    open(b + "/addme/addme.lua", "w").write(addme(cfg))
    def req(path, *sections):
        open(path, "w").write("ucft\n{\n" + "".join('\tREQN\n\t{\n\t\t"%s"\n%s\t}\n' % (k, "".join('\t\t"%s"\n' % i for i in items)) for k, items in sections) + "}\n")
    for n in names: req(b + "/mission/%s.req" % n, ("script", [n]))
    req(b + "/mission.req", ("config", ["ingame_movies"]), ("script", SHARED + [cfg["script"]]), ("lvl", names))
    def run(cwd, exe, *a):
        r = subprocess.run(["wine", tools + "/" + exe, *a, "-platform", "PC"], cwd=cwd, env=env, capture_output=True, text=True, errors="replace")
        t = "\n".join(l for l in (r.stdout + r.stderr).replace("\r", "").splitlines() if re.search(r"error|warning", l, re.I) and not re.search(r"\b0 errors|^MESA|egl", l, re.I))
        if t: print(t)
    run(b, "ScriptMunge.exe", "-inputfile", "scripts\\*.lua", "-sourcedir", ".", "-outputdir", "munged")
    run(b, "ConfigMunge.exe", "-inputfile", "mission\\*.mcfg", "-sourcedir", ".", "-outputdir", "munged", "-hashstrings")
    run(b + "/addme", "ScriptMunge.exe", "-inputfile", "addme.lua", "-sourcedir", ".", "-outputdir", "..\\addon\\" + cfg["id"])
    run(b, "LevelPack.exe", "-inputfile", "mission\\*.req", "-sourcedir", ".", "-inputdir", "munged", "-outputdir", "munged")
    run(b, "LevelPack.exe", "-inputfile", "mission.req", "-sourcedir", ".", "-inputdir", "munged", "-outputdir", "addon\\%s\\data\\_LVL_PC" % cfg["id"])
    for l in [x for x in os.listdir(b) if x.endswith(".log")]:
        t = open(b + "/" + l, errors="replace").read()
        if not re.search(r"\b0 Errors\s+0 Warnings", t): print(t.strip())
    for junk in ("addme.script.req",) + tuple(x for x in os.listdir(out) if x.endswith(".log")):
        if os.path.exists(out + "/" + junk): os.remove(out + "/" + junk)
    texts = dict(BFX_NAMES if cfg.get("bfx_names") else {}, **cfg.get("text", {}))
    for m in cfg["maps"]: texts["mapname.name." + m["id"]] = m["name"]; texts["mapname.description." + m["id"]] = m.get("about", m["name"])
    open(out + "/data/_LVL_PC/core.lvl", "wb").write(core_lvl(texts))
    lvl = out + "/data/_LVL_PC/mission.lvl"
    for n in [cfg["script"]] + names:                # (the tools can fail without saying so)
        if not os.path.exists(b + "/munged/%s.script" % n): stop("%s.lua did not compile" % n)
    for f in (out + "/addme.script", lvl):
        if not os.path.exists(f) or not os.path.getsize(f): stop("%s was not made" % f)
    if not {fnv(n) for n in names} <= layers(lvl): stop("mission.lvl is missing missions")
    return out

def main():
    args = [a for a in sys.argv[1:] if not a.startswith("-")]
    if len(args) != 1: sys.exit(__doc__)
    project = os.path.abspath(args[0]); cfg = json.load(open(project + "/addon.json")); b = project + "/build"
    for m in cfg["maps"]:
        if not re.fullmatch(r"\w{3,4}", m["id"]): stop("map id %r: use 3 or 4 letters or digits" % m["id"])
    shutil.rmtree(b, ignore_errors=True); os.makedirs(b + "/scripts")
    names = build_scripts(project, cfg, b)
    try_out(names, b)
    if "--check" in sys.argv: return
    out = pack(cfg, names, b); print("== built", out)
    if "--install" not in sys.argv: return
    if not G: stop("set SWBF2_GAMEDATA in build.local")
    if subprocess.run(["pgrep", "-f", "[G]ameData.BattlefrontII"], capture_output=True).returncode == 0: stop("close the game first")
    for need in cfg.get("needs", []):
        if not os.path.isdir(G + "/addon/" + need): stop("addon/%s is not installed, this mod needs it" % need)
    shutil.copytree(out, G + "/addon/" + cfg["id"], dirs_exist_ok=True); print("== installed to", G + "/addon/" + cfg["id"])
main()
