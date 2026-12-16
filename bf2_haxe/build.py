#!/usr/bin/env python3
"""Builds a Haxe project into a SWBF2 addon. Its Addon class says what is in it.

  ./build.py examples/taris             build -> examples/taris/build/addon/<ID>
  ./build.py examples/taris --install   build, then copy it to the game
  ./build.py examples/taris --check     only compile and try it out, do not pack
  ./build.py examples/taris --dist      build, then zip it into examples/taris/dist

Paths come from build.local next to this file (see README.md)."""
import functools, os, re, shutil, struct, subprocess, sys, zipfile
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE + "/tools", HERE + "/../tools"]
from lua50 import convert, Unsupported
from lvltext import core_lvl, fnv, read_texts

SHARED = ["setup_teams", "Objective", "MultiObjectiveContainer", "ObjectiveConquest", "ObjectiveCTF", "ObjectiveOneFlagCTF", "ObjectiveTDM", "ObjectiveAssault", "SoundEvent_ctf"]
BIGGEST_INT = 2 ** 24            # whole numbers above this are rounded by the game

def stop(msg): sys.exit("!! " + msg)
def settings():
    s = {"BF2_MODTOOLS": "~/BF2_ModTools", "SWBF2_GAMEDATA": ""}
    if os.path.exists(HERE + "/build.local"):
        s.update(re.findall(r'^(\w+)="?([^"\n]*)"?', open(HERE + "/build.local").read(), re.M))
    return {k: os.path.expanduser(os.path.expandvars(os.environ.get(k, v))) for k, v in s.items()}
S = settings(); G = S["SWBF2_GAMEDATA"]

ADDME = '''-- Written by bf2_haxe/build.py
local LISTS = { sp_missionselect_listbox_contents, mp_missionselect_listbox_contents }

local function Missing(addon)
	return ScriptCB_IsFileExist("..\\\\..\\\\addon\\\\" .. addon .. "\\\\data\\\\_LVL_PC\\\\mission.lvl") == 0
end

-- Other addons whose files these missions read
local function Installed(addons)
	if Missing("@ID@") then return 1 end -- it cannot even find us, so do not trust it
	for _, addon in ipairs(addons) do
		if Missing(addon) then
			print("@ID@: addon " .. addon .. " is not installed, no maps added")
			return nil
		end
	end
	return 1
end

local function Register(id, missions)
	for _, mission in ipairs(missions) do AddDownloadableContent(id, mission, 4) end
end

-- A map of our own. (Not with table.insert: Lua 5.0 then fixes the list's size, and
-- every map that a later addon adds, the usual way as here, is lost.)
local function AddMap(id, flags, missions)
	flags.isModLevel = 1
	flags.mapluafile = id .. "%s_%s"
	for _, list in ipairs(LISTS) do list[table.getn(list) + 1] = flags end
	Register(id, missions)
end

-- More eras and modes for a map that another addon has added
local function ExtendMap(id, flags, missions)
	local found = nil
	for _, list in ipairs(LISTS) do
		for _, entry in ipairs(list) do
			if entry.mapluafile == id .. "%s_%s" then
				for flag, value in pairs(flags) do entry[flag] = value end
				found = 1
			end
		end
	end
	if found then Register(id, missions) else print("@ID@: map " .. id .. " is not in the list") end
end

'''

def addme(cfg):
    q = lambda items: "{ %s }" % ", ".join('"%s"' % i for i in items)
    o = ADDME.replace("@ID@", cfg["id"]) + "if Installed(%s) then\n" % q(cfg["needs"])
    for m in cfg["maps"]:
        flags = ["era_" + e for e, _ in m["missions"]] + ["mode_%s_%s" % (MENU_MODE.get(d, d), e) for e, d in m["missions"]]
        o += '\t%s("%s", { %s }, %s)\n' % ("AddMap" if m["name"] else "ExtendMap", m["id"], ", ".join([f + " = 1" for f in dict.fromkeys(flags)] + ["%s = %s" % c for c in zip(("red", "green", "blue"), m.get("color", ()))]), q(names(m)))
    o += "end\n"
    if any(m["name"] for m in cfg["maps"]): o += 'ReadDataFile("..\\\\..\\\\addon\\\\%s\\\\data\\\\_LVL_PC\\\\core.lvl")\n' % cfg["id"]
    return o

MENU_MODE = {"ass": "assault"}         # the one mode with two names

def names(m): return [m["id"] + e + "_" + d for e, d in m["missions"]]

def compile_haxe(project, b):
    if subprocess.run(["haxe", "build.hxml"], cwd=project).returncode: sys.exit(1)
    code = open(project + "/build/haxe.lua").read()
    try: code = convert(code)
    except Unsupported as e: stop("build/haxe.lua " + str(e))
    for n in re.findall(r"(?<![\w.\"])\d{8,}(?![\w.])", code):
        if BIGGEST_INT < int(n) and n not in ("2147483648", "2147483647", "2251798999999999"): print("== note: %s is too big for the game's numbers, it will be rounded" % n)
    return open(HERE + "/tools/shim.lua").read() + code

def describe(code, b):
    """Ask the compiled project what its Addon holds."""
    open(b + "/scripts/addon.lua", "w").write(code)
    r = subprocess.run(["luajit", HERE + "/tools/sim.lua", b + "/scripts", "addon", "describe"], capture_output=True, text=True)
    os.remove(b + "/scripts/addon.lua")
    if r.returncode: stop("the addon cannot be set up: " + re.sub(r"^luajit: (\S+:\d+: )*", "", r.stderr.split("\nstack traceback")[0].strip()))
    cfg = {"needs": [], "maps": [], "texts": {}}
    for kind, *a in (l.split("\x1f") for l in r.stdout.split("\x1e") if l):
        a += [""] * (3 - len(a))
        if kind == "addon": cfg.update(id=a[0], title=a[1] or a[0], version=a[2] or "0.1")
        elif kind == "need": cfg["needs"].append(a[0])
        elif kind == "map": cfg["maps"].append({"id": a[0], "name": a[1], "about": a[2], "missions": []})
        elif kind == "color": cfg["maps"][-1]["color"] = a
        elif kind == "mission": cfg["maps"][-1]["missions"].append((a[0], a[1]))
        elif kind == "text": cfg["texts"][a[0]] = a[1]
    # mistakes the compiler cannot see
    if not re.fullmatch(r"\w+", cfg["id"]): stop("addon folder %r: use letters and digits only" % cfg["id"])
    if not cfg["maps"]: stop("%s has no maps" % cfg["id"])
    seen = set()
    for m in cfg["maps"]:
        if not re.fullmatch(r"\w{3,4}", m["id"]): stop("map id %r: use 3 or 4 letters or digits" % m["id"])
        if not m["missions"] and "color" not in m: stop("map %s has no missions" % m["id"])
        for n in names(m):
            if n.lower() in seen: stop("mission %s is added twice" % n)
            seen.add(n.lower())
        m["names_from"] = None if m["name"] else owner(m["id"], cfg["needs"])
    cfg["script"] = cfg["id"].lower() + "_missions"
    return cfg

def owner(map_id, needs):
    """The core.lvl with the name of a map that already exists; None if the game has it."""
    if not G: return None
    key = fnv("mapname.name." + map_id)
    def listed(menu):                  # the menu compares ids exactly, "tat2" is not "TAT2"
        found = re.search(rb"(?i)(?<![a-z0-9_])(%s)%%s_%%s" % map_id.encode(), open(menu, "rb").read()) if menu else None
        if found and found[1].decode() != map_id: stop('extendMap: write the map id as "%s", not "%s"' % (found[1].decode(), map_id))
        return found
    if key in read_texts(G + "/data/_lvl_pc/core.lvl")["english"] and listed(find("shell.lvl")): return None
    for n in needs:
        f = find("../../addon/%s/data/_lvl_pc/core.lvl" % n)
        if f and key in read_texts(f).get("english", {}) and listed(find("../../addon/%s/addme.script" % n)): return f
    stop("extendMap: neither the game nor %s has a map %s" % (" / ".join(needs) or "a needed addon", map_id))

def write_scripts(cfg, code, b):
    """The addon's script, the stock ones it uses, and a small one per mission."""
    common = S["BF2_MODTOOLS"] + "/data/Common/scripts/"
    if not os.path.isdir(common): stop("Mod Tools not found at %s (BF2_MODTOOLS in build.local)" % S["BF2_MODTOOLS"])
    open(b + "/scripts/%s.lua" % cfg["script"], "w").write(code)
    for s in SHARED: shutil.copy(common + s + ".lua", b + "/scripts/")
    stock = ["setup_teams"] + [s for s in SHARED[3:8] if s + ":New" in code]
    missions = [n for m in cfg["maps"] for n in names(m)]
    for n in missions:
        open(b + "/scripts/%s.lua" % n, "w").write("".join('ScriptCB_DoFile("%s")\n' % s for s in stock + [cfg["script"]]) + 'BF2HX_start("%s")\n' % n)
    return missions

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
def blob(f): return open(f, "rb").read().lower()

@functools.lru_cache(None)
def has(f, name):                      # the name on its own, ending in a zero byte
    b, k, i = blob(f), name.lower().encode() + b"\0", -1
    while (i := b.find(k, i + 1)) >= 0:
        if not re.match(rb"[a-z0-9_]", b[i-1:i]): return True
    return False

@functools.lru_cache(None)
def layers(f):                         # hashes of the lvl_ chunks in a file
    out, p, size = set(), 8, os.path.getsize(f)
    with open(f, "rb") as h:
        while p + 12 <= size:
            h.seek(p); t, n, x = struct.unpack("<4sII", h.read(12))
            if t == b"lvl_": out.add(x)
            p += 8 + ((n + 3) & ~3)
    return out

def try_out(cfg, missions, b):
    """Run each mission in luajit and look up the files and layers it reads."""
    bad = []; needs = [x.upper() for x in cfg["needs"]]
    for n in missions:
        for seed in "123":
            r = subprocess.run(["luajit", HERE + "/tools/sim.lua", b + "/scripts", n, seed], capture_output=True, text=True)
            calls = [l.split("\t") for l in r.stdout.splitlines()]
            if r.returncode: bad.append("%s stops with: %s" % (n, r.stderr.strip())); break
            loaded, used, world = set(), set(), []
            for f, *a in calls:
                if f in ("AddUnitClass", "SetHeroClass"): used.add(a[1].lower())
                if f == "SetProperty" and a[1].lower().startswith("class"): used.add(a[2].lower())
                # command posts, regions and objects have to be in one of the map's files
                if f in ("CommandPost", "OnEnterRegion", "SetProperty") and world and not any(has(w, a[0]) for w in world):
                    bad.append("%s: the map has no %s" % (n, a[0]))
                if f not in ("ReadDataFile", "OpenAudioStream"): continue
                path, _, bank = a[0].partition(";")
                if f == "ReadDataFile": loaded |= {x.lower() for x in a[1:]}
                if not G or path.startswith("dc:"): continue
                other = re.match(r"\.\.\\\.\.\\addon\\([^\\]+)", path)
                if other and other[1].upper() not in needs: bad.append('%s: reads files of addon %s, add it to "needs" of your Addon' % (n, other[1]))
                file = find(path)
                if not file: bad.append("%s: the game has no file %s" % (n, path)); continue
                if f == "ReadDataFile" and a[1:] and "side" not in path.lower(): world.append(file)
                for k in ([bank] if bank else []) + (a[1:] if f == "ReadDataFile" else []):
                    # (most Dark Times sky files lack the layer their own missions name)
                    if fnv(k) not in layers(file) and "sky" not in path.lower(): bad.append("%s: no %s in %s" % (n, k, path))
            bad += ["%s: %s is used but not loaded" % (n, u) for u in sorted(used - loaded)]
        else: print("== %s runs: %d calls to the game, %d unit classes" % (n, len(calls), len(used)))
    if bad: stop("\n!! ".join(dict.fromkeys(bad)))

# Packing ---------------------------------------------------------------------
def pack(cfg, missions, b):
    mt = S["BF2_MODTOOLS"]; tools = mt + "/ToolsFL/bin"; common = mt + "/data/Common"
    if not os.path.isdir(tools): stop("Mod Tools not found at %s (BF2_MODTOOLS in build.local)" % mt)
    if not G: stop("set SWBF2_GAMEDATA in build.local (the game's own text is read from there)")
    prefix = os.path.expanduser("~/.wine-bf2modtools")
    if not os.path.exists(prefix + "/drive_c/windows/syswow64/kernel32.dll"): stop("run modern_shell_ui/build.sh once first (it makes the Wine prefix)")
    env = dict(os.environ, WINEPREFIX=prefix, WINEDEBUG="-all", WINEDLLOVERRIDES="mscoree,mshtml=;winex11.drv,winewayland.drv=")
    out = b + "/addon/" + cfg["id"]
    for d in ("mission", "munged", "addme", "addon/%s/data/_LVL_PC" % cfg["id"]): os.makedirs(b + "/" + d)
    shutil.copy(common + "/mission/ingame_movies.mcfg", b + "/mission/")
    open(b + "/addme/addme.lua", "w").write(addme(cfg))
    def req(path, *sections):
        open(path, "w").write("ucft\n{\n" + "".join('\tREQN\n\t{\n\t\t"%s"\n%s\t}\n' % (k, "".join('\t\t"%s"\n' % i for i in items)) for k, items in sections) + "}\n")
    for n in missions: req(b + "/mission/%s.req" % n, ("script", [n]))
    req(b + "/mission.req", ("config", ["ingame_movies"]), ("script", SHARED + [cfg["script"]]), ("lvl", missions))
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
    texts = dict(sorted(cfg["texts"].items()))
    for m in cfg["maps"]:
        if m["name"]: texts["mapname.name." + m["id"]] = m["name"]; texts["mapname.description." + m["id"]] = m["about"]
    open(out + "/data/_LVL_PC/core.lvl", "wb").write(core_lvl(texts, G, [(m["names_from"], m["id"]) for m in cfg["maps"] if m["names_from"]]))
    lvl = out + "/data/_LVL_PC/mission.lvl"
    for n in [cfg["script"]] + missions:                # (the tools can fail without saying so)
        if not os.path.exists(b + "/munged/%s.script" % n): stop("%s.lua did not compile" % n)
    for f in (out + "/addme.script", lvl):
        if not os.path.exists(f) or not os.path.getsize(f): stop("%s was not made" % f)
    if not {fnv(n) for n in missions} <= layers(lvl): stop("mission.lvl is missing missions")
    return out

def main():
    args = [a for a in sys.argv[1:] if not a.startswith("-")]
    if len(args) != 1: sys.exit(__doc__)
    project = os.path.abspath(args[0]); b = project + "/build"
    if not os.path.exists(project + "/build.hxml"): stop("%s has no build.hxml" % project)
    for tool in ("haxe", "luajit"):
        if not shutil.which(tool): stop("%s is not installed" % tool)
    shutil.rmtree(b, ignore_errors=True); os.makedirs(b + "/scripts")
    code = compile_haxe(project, b); cfg = describe(code, b)
    missions = write_scripts(cfg, code, b)
    try_out(cfg, missions, b)
    if "--check" in sys.argv: return
    out = pack(cfg, missions, b); print("== built", out)
    if "--dist" in sys.argv:
        z = "%s/dist/%s_v%s.zip" % (project, re.sub(r"\W+", "_", cfg["title"]), cfg["version"])
        os.makedirs(project + "/dist", exist_ok=True)
        with zipfile.ZipFile(z, "w", zipfile.ZIP_DEFLATED) as f:
            for d, _, files in os.walk(out):
                for n in files: f.write(d + "/" + n, cfg["id"] + "/" + os.path.relpath(d + "/" + n, out))
            if os.path.exists(project + "/README.txt"): f.write(project + "/README.txt", "README.txt")
        print("== made", z)
    if "--install" not in sys.argv: return
    if subprocess.run(["pgrep", "-f", "[G]ameData.BattlefrontII"], capture_output=True).returncode == 0: stop("close the game first")
    for need in cfg["needs"]:
        if not os.path.isdir(G + "/addon/" + need): stop("addon/%s is not installed, this addon needs it" % need)
    shutil.copytree(out, G + "/addon/" + cfg["id"], dirs_exist_ok=True); print("== installed to", G + "/addon/" + cfg["id"])
main()
