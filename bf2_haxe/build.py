#!/usr/bin/env python3
"""Builds a Haxe project into a SWBF2 addon. Its Addon class says what is in it.

  ./build.py examples/taris             build -> examples/taris/build/addon/<ID>
  ./build.py examples/taris --install   build, then copy it to the game
  ./build.py examples/taris --check     only compile and try it out, do not pack
  ./build.py examples/taris --dist      build, then zip it into examples/taris/dist (a ScriptMod: with installers, bf2_tools/installer)
  ./build.py weapon_test --uninstall    take a ScriptMod out of the game again (an Addon: delete its folder)

A project is an Addon (maps, in GameData/addon) or a ScriptMod (a script run in every match, from user_script_N.lvl).

Paths come from build.local at the root of the repo (see README.md)."""
import functools, glob, hashlib, os, re, shutil, struct, subprocess, sys, zipfile
HERE = os.path.dirname(os.path.abspath(__file__)); TOOLS = HERE + "/../bf2_tools"; sys.path[:0] = [TOOLS]
from haxelua import compile_haxe
from lvltext import core_lvl, fnv, names_lvl, read_texts
import anims, assets, combos, luac50, lvl, modl, modtools, slots, units, weapons
from modtools import stop

SHARED = ["setup_teams", "Objective", "MultiObjectiveContainer", "ObjectiveConquest", "ObjectiveCTF", "ObjectiveOneFlagCTF", "ObjectiveTDM", "ObjectiveAssault", "SoundEvent_ctf"]

G = modtools.GAMEDATA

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
			print("@ID@: addon " .. addon .. " is not installed, so not everything here is in the menu")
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
    for m, missions, needs in [(m, *part) for m in cfg["maps"] for part in parts(m)]:
        if needs: o += "\tif Installed(%s) then\n\t" % q(needs)
        flags = ["era_" + e for e, _ in missions] + ["mode_%s_%s" % (MENU_MODE.get(d, d), e) for e, d in missions]
        o += '\t%s("%s", { %s }, %s)\n' % ("AddMap" if m["name"] and missions == parts(m)[0][0] else "ExtendMap", m["id"], ", ".join([f + " = 1" for f in dict.fromkeys(flags)] + ["%s = %s" % c for c in zip(("red", "green", "blue"), m.get("color", ()))]), q([m["id"] + e + "_" + d for e, d in missions]))
        if needs: o += "\tend\n"
    o += "end\n"
    if any(m["name"] for m in cfg["maps"]): o += 'ReadDataFile("..\\\\..\\\\addon\\\\%s\\\\data\\\\_LVL_PC\\\\core.lvl")\n' % cfg["id"]
    return o

def parts(m):
    """A map's missions by the addons they need: [(missions, needs)], those without needs first."""
    by = {(): []} if not m["missions"] else {}
    for x in sorted(m["missions"], key=lambda x: m["needs"].get(x, ())): by.setdefault(m["needs"].get(x, ()), []).append(x)
    if m["name"] and len(by) > 1 and () not in by: stop("map %s: every mission needs another addon; put it in needs of the Addon" % m["id"])
    return [(v, k) for k, v in by.items()]

MENU_MODE = {"ass": "assault"}         # the one mode with two names

def names(m): return [m["id"] + e + "_" + d for e, d in m["missions"]]

def describe(code, b):
    """Ask the compiled project what its Addon holds."""
    open(b + "/scripts/addon.lua", "w").write(code)
    r = subprocess.run(["luajit", TOOLS + "/sim.lua", b + "/scripts", "addon", "describe"], capture_output=True, text=True)
    os.remove(b + "/scripts/addon.lua")
    if r.returncode: stop("the addon cannot be set up: " + re.sub(r"^luajit: (\S+:\d+: )*", "", r.stderr.split("\nstack traceback")[0].strip()))
    cfg = {"needs": [], "maps": [], "texts": {}, "copy": [], "later": [], "replace": {}, "suns": {}, "assets": {}}
    for kind, *a in (l.split("\x1f") for l in r.stdout.split("\x1e") if l):
        a += [""] * (6 - len(a))
        if kind == "scriptmod": cfg.update(script_mod={"id": a[0], "title": a[1] or a[0], "version": a[2] or "0.1", "guns": {}, "units": [], "patches": [], "announce": [], "packs": {}, "classes": []})
        elif kind == "menumod": cfg.update(menu_mod={"id": a[0], "title": a[1] or a[0], "version": a[2] or "1.0", "variable": a[3] or slots.variable(a[0])})
        elif kind == "gun":
            if a[0] in cfg["script_mod"]["guns"]: stop("the gun %s is made twice" % a[0])
            cfg["script_mod"]["guns"][a[0]] = {"name": a[0], "file": a[1], "parent": a[2], "label": a[3], "weapon": {}, "ordnance": {}, "give": []}
        elif kind == "set": cfg["script_mod"]["guns"][a[0]][a[1]][a[2]] = a[3]
        elif kind == "patch":
            cfg["script_mod"]["patches"].append({"addon": a[0], "mission": a[1], "file": a[2], "swap": [tuple(x.split(">")) for x in a[3].split()], "read": a[4].split(), "packs": a[5].split()})
        elif kind == "announce": cfg["script_mod"]["announce"].append({"name": a[0], "files": a[1].split()})
        elif kind == "pack": cfg["script_mod"]["packs"][a[0]] = {"parents": a[1], "classes": []}
        elif kind == "class": cfg["script_mod"]["packs"][a[0]]["classes"].append({"kind": a[1], "name": a[2], "parent": a[3], "label": a[4], "values": []})
        elif kind == "cset": next(c for c in cfg["script_mod"]["packs"][a[0]]["classes"] if c["name"] == a[1])["values"].append((a[2], a[3]))
        elif kind == "unitset": cfg["script_mod"]["units"].append((a[0], a[1], a[2], a[3]))
        elif kind == "give": cfg["script_mod"]["guns"][a[0]]["give"].append((a[1], int(a[2])))
        elif kind == "addon": cfg.update(id=a[0], title=a[1] or a[0], version=a[2] or "0.1")
        elif kind == "need": cfg["needs"].append(a[0])
        elif kind == "map": cfg["maps"].append({"id": a[0], "name": a[1], "about": a[2], "missions": [], "needs": {}})
        elif kind == "color": cfg["maps"][-1]["color"] = a
        elif kind == "mission": 
            cfg["maps"][-1]["missions"].append((a[0], a[1]))
            if a[2]: cfg["maps"][-1]["needs"][a[0], a[1]] = tuple(sorted(set(a[2].split())))
        elif kind == "text": cfg["texts"][a[0]] = a[1]
        elif kind == "copy": cfg["copy"].append(a[0])
        elif kind == "replace": cfg["replace"][a[0], a[1].lower()] = a[2]
        elif kind == "sun": cfg["suns"][a[0].replace("\\", "/").lower()] = [float(x) for x in a[1].split()]
        elif kind == "later": cfg["later"].append(a[0])
    if "menu_mod" in cfg and not re.fullmatch(r"[a-z0-9_]+", cfg["menu_mod"]["id"]): stop("MenuMod id %r: use lower case letters, digits and _ only" % cfg["menu_mod"]["id"])
    if "menu_mod" in cfg or "script_mod" in cfg:
        if "script_mod" in cfg and not re.fullmatch(r"[A-Za-z0-9_]+", cfg["script_mod"]["id"]): stop("ScriptMod id %r: use letters, digits and _ only" % cfg["script_mod"]["id"])
        return cfg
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
    common = modtools.TOOLS + "/data/Common/scripts/"
    if not os.path.isdir(common): stop("Mod Tools not found at %s (BF2_MODTOOLS in build.local)" % modtools.TOOLS)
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
def blob(f):
    """What a mission gets from a map: the file's base and the layers it names, not other modes' layers."""
    f, *wanted = f if isinstance(f, tuple) else (f,); b = open(f, "rb").read()
    if not wanted: return b.lower()
    hashes = {fnv(w) for w in wanted}
    return b"".join(b[s:e] for t, s, e in lvl.chunks(b, 8, len(b)) if t != b"lvl_" or struct.unpack_from("<I", b, s)[0] in hashes).lower()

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

@functools.lru_cache(None)
def classes_in(f):
    """Classes of a side file with what each is made from, in order: outside of layers, and by layer."""
    b = open(f, "rb").read(); base, by_layer = [], {}
    def look(s, e, out):
        for t, x, y in lvl.chunks(b, s, e):
            if t not in (b"entc", b"wpnc", b"ordc", b"expc"): continue
            d = {k: lvl.text(b[p:q]).lower() for k, p, q in lvl.chunks(b, x, y) if k in (b"TYPE", b"BASE")}
            out.append((d[b"TYPE"], d[b"BASE"]))
    for t, s, e in lvl.chunks(b, 8, len(b)):
        if t == b"lvl_": look(s + 8, e, by_layer.setdefault(struct.unpack_from("<I", b, s)[0], []))
    look(8, len(b), base)
    return base, by_layer

def too_early(reads):
    """Classes that are read before the class they are made from: [(class, made from)]"""
    order = []
    for file, names in reads:
        base, by_layer = classes_in(file)
        order += base + [c for l in ([by_layer.get(fnv(x), []) for x in names] if names else by_layer.values()) for c in l]
    all_, seen, out = {c for c, _ in order}, set(), []
    for c, made_from in order:
        if made_from in all_ and made_from not in seen and made_from != c: out.append((c, made_from))
        seen.add(c)
    return out

def try_out(cfg, missions, b):
    """Run each mission in luajit and look up the files and layers it reads."""
    bad = []; folders = cfg["copy"]; assets_of = cfg["assets"]
    wants = {m["id"] + e + "_" + d: m["needs"].get((e, d), ()) for m in cfg["maps"] for e, d in m["missions"]}
    for n in missions:
        needs = [x.upper() for x in [*cfg["needs"], *wants[n]]]
        for seed, plus in [(seed, plus) for plus in "01" for seed in "123"]:    # with BFX CIS Plus (bfxlib.CisPlus) and without it
            r = subprocess.run(["luajit", TOOLS + "/sim.lua", b + "/scripts", n, seed], capture_output=True, text=True, env={**os.environ, "SIM_CIS_PLUS": plus})
            calls = [l.split("\t") for l in r.stdout.splitlines()]
            if r.returncode: bad.append("%s stops with: %s" % (n, r.stderr.strip())); break
            loaded, used, world, sides = set(), set(), [], []
            for f, *a in calls:
                if f in ("AddUnitClass", "SetHeroClass"): used.add(a[1].lower())
                if f == "SetProperty" and a[1].lower().startswith("class"): used.add(a[2].lower())
                # command posts, regions and objects have to be in one of the map's files
                if f in IN_MAP and world and not any(has(w, a[0]) for w in world):
                    bad.append("%s: the map has no %s" % (n, a[0]))
                if f not in ("ReadDataFile", "OpenAudioStream"): continue
                path, _, bank = a[0].partition(";")
                if f == "ReadDataFile": loaded |= {x.lower() for x in a[1:]}
                if not G: continue
                own = path.lower().startswith("dc:")
                if own and path[3:].lower() in OWN: continue
                other = re.match(r"\.\.\\\.\.\\addon\\([^\\]+)", path)
                if other and other[1].upper() not in needs: bad.append('%s: reads files of addon %s, add it to "needs" of your Addon' % (n, other[1]))
                if path.lower() == "bfx_cis_plus_bx.lvl":     # BFX CIS Plus's own file (bfxlib.CisPlus): its droids are made from three of BFX's
                    gone = [u for u in ("cis_inf_rifleman", "cis_inf_magnaguard") if u not in loaded]
                    if not any(x in loaded for x in ("cis_inf_sniper", "cis_inf_nem_sniper")): gone.append("a sniper")
                    if gone: bad.append("%s: BFX CIS Plus's file is read before %s are loaded" % (n, ", ".join(gone)))
                    loaded |= {"cis_inf_bx_commando", "cis_inf_bx_captain"}
                    continue
                file = lvl.find(folders, path[3:]) if own else find(path)
                if not file: bad.append("%s: there is no file %s" % (n, path)); continue
                if own:                # goes into the addon, see copy_assets
                    use = assets_of.setdefault(file, [path[3:], set()])
                    if bank or f != "ReadDataFile": use[1] = "sound"
                    elif not a[1:]: use[1] = None
                    elif use[1] is not None: use[1] |= {x.lower() for x in a[1:]}
                if f == "ReadDataFile" and "side" not in path.lower() and (a[1:] or own) and not bank and "load" not in path.lower(): world.append((file, *a[1:]) if a[1:] else file)
                if f == "ReadDataFile" and not bank and "side" in path.lower(): sides.append((file, a[1:]))
                if f == "ReadDataFile" and a[1:] and "side" in path.lower(): loaded |= units_in(file, *a[1:])
                for k in ([bank] if bank else []) + (a[1:] if f == "ReadDataFile" else []):
                    # (most Dark Times sky files lack the layer their own missions name)
                    if fnv(k) not in layers(file) and "sky" not in path.lower(): bad.append("%s: no %s in %s" % (n, k, path))
            bad += ["%s: %s is loaded before %s, which it is made from" % (n, *c) for c in too_early(sides)]
            bad += ["%s: %s is used but not loaded" % (n, u) for u in sorted(used - loaded)]
        else: print("== %s runs: %d calls to the game, %d unit classes" % (n, len(calls), len(used)))
    if bad: stop("\n!! ".join(dict.fromkeys(bad)))

# what has to be in the map: command posts, regions, objects
IN_MAP = ("CommandPost", "OnEnterRegion", "SetProperty", "KillObject", "DisableBarriers", "AddDeathRegion")
OWN = ("core.lvl", "mission.lvl", "stock_names.lvl")   # made by pack

# Files of other mods --------------------------------------------------------
def class_names(b, s, e):
    for t, x, y in lvl.chunks(b, s, e):
        if t == b"lvl_": yield from class_names(b, x + 8, y)
        elif t in (b"entc", b"wpnc", b"ordc"): yield from (lvl.text(b[p:q]) for c, p, q in lvl.chunks(b, x, y) if c == b"TYPE")

@functools.lru_cache(None)
def units_in(f, *wanted):              # a layer can hold units with other names than its own
    b = open(f, "rb").read(); hashes = {fnv(w) for w in wanted}; out = set()
    for t, s, e in lvl.chunks(b, 8, len(b)):
        if t == b"lvl_" and struct.unpack_from("<I", b, s)[0] in hashes: out |= {n.lower() for n in class_names(b, s + 8, e)}
    return out

def copy_assets(cfg, data):
    """What the missions read with AddonFiles.own, and the names of the units in it."""
    before = after = 0; known = set()
    for source, (path, layer) in sorted(cfg["assets"].items()):
        kind = path.replace("\\", "/").split("/")[0].lower()
        if kind == "load": new = assets.loading_screen(source)
        elif layer == "sound": new = open(source, "rb").read()
        else: new = assets.trim(source, layer, None if kind == "side" else cfg["replace"], cfg["suns"].get(path.replace("\\", "/").lower()))
        if kind == "side":
            for n in class_names(new, 8, len(new)):
                a, _, rest = n.partition("_")
                known |= {fnv("entity.%s.%s" % (a, rest)), fnv("weapons.%s.%s" % (a, rest.replace("_", ".", 1)))}
        to = os.path.join(data, path.replace("\\", "/")); os.makedirs(os.path.dirname(to), exist_ok=True)
        open(to, "wb").write(new); before += os.path.getsize(source); after += len(new)
    if cfg["assets"]: print("== copied %d files, %.0f MB of %.0f MB" % (len(cfg["assets"]), after / 1e6, before / 1e6))
    text = lvl.find(cfg["copy"], "core.lvl")
    return {lang: {k: v for k, v in t.items() if k in known} for lang, t in read_texts(text).items()} if text and known else {}

# Packing ---------------------------------------------------------------------
def pack(cfg, missions, b):
    common = modtools.TOOLS + "/data/Common"
    if not G: stop("set SWBF2_GAMEDATA in build.local (the game's own text is read from there)")
    out = b + "/addon/" + cfg["id"]
    for d in ("mission", "munged", "addme", "addon/%s/data/_LVL_PC" % cfg["id"]): os.makedirs(b + "/" + d)
    shutil.copy(common + "/mission/ingame_movies.mcfg", b + "/mission/")
    open(b + "/addme/addme.lua", "w").write(addme(cfg))
    def req(path, *sections):
        open(path, "w").write("ucft\n{\n" + "".join('\tREQN\n\t{\n\t\t"%s"\n%s\t}\n' % (k, "".join('\t\t"%s"\n' % i for i in items)) for k, items in sections) + "}\n")
    for n in missions: req(b + "/mission/%s.req" % n, ("script", [n]))
    req(b + "/mission.req", ("config", ["ingame_movies"]), ("script", SHARED + [cfg["script"]]), ("lvl", missions))
    run = modtools.run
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
    extra = copy_assets(cfg, out + "/data/_LVL_PC")
    open(out + "/data/_LVL_PC/core.lvl", "wb").write(core_lvl(texts, G, [(m["names_from"], m["id"]) for m in cfg["maps"] if m["names_from"]], extra, cfg["later"]))
    if cfg["later"]: open(out + "/data/_LVL_PC/stock_names.lvl", "wb").write(names_lvl(cfg["later"], G))
    lvl = out + "/data/_LVL_PC/mission.lvl"
    for n in [cfg["script"]] + missions:                # (the tools can fail without saying so)
        if not os.path.exists(b + "/munged/%s.script" % n): stop("%s.lua did not compile" % n)
    for f in (out + "/addme.script", lvl):
        if not os.path.exists(f) or not os.path.getsize(f): stop("%s was not made" % f)
    if not {fnv(n) for n in missions} <= layers(lvl): stop("mission.lvl is missing missions")
    return out

# Mods that are one script, run by the 1.3 patch ------------------------------
def package(b, mod, code, kind, title, var, extra=()):
    """Packs the script of a mod into build/out/<id>.lvl and its loaders for every slot into build/out/slots. A ScriptMod
    adds its gun files (`extra`: {file name: bytes}). Returns the file names, so the caller can check them."""
    id = mod["id"]; out = b + "/out"
    os.makedirs(b + "/data/scripts"); os.makedirs(b + "/munged"); os.makedirs(out)
    open(b + "/data/scripts/%s.lua" % id, "w").write(code); slots.req(b + "/data/%s.req" % id, id)
    modtools.munge(b + "/data", out="..\\munged"); modtools.pack(b + "/data", "..\\out", munged="..\\munged")
    names = slots.loaders(b, kind, id, title, out + "/slots", var=var)
    for name, data in dict(extra).items(): open(out + "/" + name, "wb").write(data)
    for f in [out + "/%s.lvl" % id, *(out + "/slots/" + n for n in names), *(out + "/" + n for n in extra)]:
        if not os.path.isfile(f) or not os.path.getsize(f): stop("%s was not made (see the Mod Tools' .log files in %s)" % (os.path.basename(f), b))
    if b"BF2HX_describe" not in open(out + "/%s.lvl" % id, "rb").read(): stop("%s.lvl does not hold the script" % id)
    return names

def menu_mod(cfg, code, b):
    mod = cfg["menu_mod"]
    for a in ("--install", "--dist", "--uninstall"):
        if a in sys.argv: stop("%s: the menu mod has more to it (HUDs, dinput8.dll, installers); use its build.sh" % a)
    if "--check" in sys.argv: return
    package(b, mod, code, "menus", mod["title"], mod["variable"])
    print("== built", b + "/out")

def play_with_others(mod, lua, b):
    """The same matches alone, loaded twice, and with another mod that hooks the same functions (last_stand) before and after it: one
    mod's hooks once threw away another's, and every change of BFX CIS Plus was gone."""
    scripts = [lua, lua + "+" + lua]
    other = os.path.dirname(HERE) + "/last_stand"
    if mod["id"] != "last_stand" and os.path.isdir(other):
        neighbor = b + "/neighbor.lua"
        r = subprocess.run([sys.executable, TOOLS + "/haxelua.py", other, neighbor], capture_output=True, text=True)
        if r.returncode: stop("last_stand, for the test with two mods, does not compile: " + r.stdout + r.stderr)
        scripts += [lua + "+" + neighbor, neighbor + "+" + lua]
    for s in scripts: play_matches(list(mod["guns"].values()), mod["units"], s, b)

def play_matches(guns, units, lua, b):
    """Runs matches against the script (sim_match.lua): each one reads a unit of a gun's file, and the guns that
    belong to it have to be read after the sides and before the first unit class of a team, and be given."""
    norm = lambda x: x.replace("/", "\\").lower()
    reads = sorted({(g["file"], u) for g in guns for u, _ in g["give"]} | {(f, u) for f, u, _, _ in units}) + [("SIDE\\zzz_none.lvl", "none")]
    r = subprocess.run(["luajit", TOOLS + "/sim_match.lua", lua] + ["%s|%s" % x for x in reads], capture_output=True, text=True)
    if r.returncode: stop("the script stops in a simulated match: " + r.stderr.strip())
    matches = [[l.split("\t") for l in part.strip().splitlines()] for part in r.stdout.split("== ")[1:]]
    for (file, unit), calls in zip(reads, matches):
        wanted = [(g, slot) for g in guns for u, slot in g["give"] if (norm(g["file"]), u.lower()) == (norm(file), unit.lower())]
        calls = [c for c in calls if c[0] != "print"]
        first = next(i for i, c in enumerate(calls) if c[0] == "AddUnitClass")
        side = next(i for i, c in enumerate(calls) if c[0] == "ReadDataFile" and len(c) > 1 and c[1] == file)
        got = [(i, c[1]) for i, c in enumerate(calls) if c[0] == "ReadDataFile" and c[1] not in ("ingame.lvl", file)]
        want = {g["name"] + ".lvl" for g, _ in wanted}
        tweaks = [(p, v) for f, u, p, v in units if (norm(f), u.lower()) == (norm(file), unit.lower())]
        if sorted(f for _, f in got) != sorted(want): stop("a match that reads %s of %s should read the gun files %s, it reads %s" % (unit, file, sorted(want) or "none", [f for _, f in got] or "none"))
        if any(not side < i < first for i, _ in got): stop("a gun file is read at the wrong time in a match that reads %s: it has to come after the side file and before the first unit class" % unit)
        sets = [tuple(c[1:]) for c in calls if c[0] == "SetClassProperty"]
        for g, slot in wanted:
            for pair in ((unit, "WEAPONSECTION", str(slot)), (unit, "WeaponName", g["name"])):
                if pair not in sets: stop("%s is not given to %s in a match that reads it: missing SetClassProperty%s" % (g["name"], unit, pair))
        for p, v in tweaks:
            if (unit, p, v) not in sets: stop("%s is not set to %s in a match that reads %s: missing SetClassProperty%s" % (p, v, unit, (unit, p, v)))
        if len(sets) != 2 * len(wanted) + len(tweaks): stop("a match that reads %s sets %d properties, %d expected" % (unit, len(sets), 2 * len(wanted) + len(tweaks)))
    print("== %d simulated matches: each gun is read and given only where its units are" % len(reads))

def make_textures(folder, b):
    """tex_ chunks from the pictures in a folder (name.png and name.option, the munger's options), made by pc_TextureMunge.
    The texture is named after the file."""
    from PIL import Image
    pngs = sorted(glob.glob(folder + "/*.png"))
    if not pngs: return []
    work = b + "/textures"; os.makedirs(work + "/munged", exist_ok=True)
    for f in pngs:
        name = os.path.basename(f)[:-4]; Image.open(f).convert("RGBA").save("%s/%s.tga" % (work, name))
        shutil.copy(f[:-4] + ".option", "%s/%s.tga.option" % (work, name))
    modtools.run(work, "pc_TextureMunge.exe", "-inputfile", "*.tga", "-sourcedir", ".", "-outputdir", "munged")
    out = []
    for f in pngs:
        name = os.path.basename(f)[:-4]; made = "%s/munged/%s.texture" % (work, name)
        if not os.path.isfile(made): stop("%s was not munged (see %s/pc_TextureMunge.log)" % (name, work))
        d = open(made, "rb").read(); out.append(d[8:])      # the tex_ chunk inside the ucfb
    return out

def make_models(folder, b):
    """skel, modl, gmod and coll chunks from the models in a folder (name.msh, name.msh.option with the munger's options)."""
    files = sorted(glob.glob(folder + "/*.msh"))
    if not files: return []
    work = b + "/models"; os.makedirs(work + "/munged", exist_ok=True); out = []
    for f in files:
        shutil.copy(f, work)
        if os.path.isfile(f + ".option"): shutil.copy(f + ".option", work)
    modtools.run(work, "pc_ModelMunge.exe", "-inputfile", "*.msh", "-sourcedir", ".", "-outputdir", "munged")
    for f in files:
        made = "%s/munged/%s.model" % (work, os.path.basename(f)[:-4])
        if not os.path.isfile(made): stop("%s was not munged (see %s/pc_ModelMunge.log)" % (os.path.basename(f), work))
        d = open(made, "rb").read(); parts = [d[x - 8:x] + d[x:y] + b"\0" * (-(y - x) % 4) for _, x, y in lvl.chunks(d, 8, len(d))]
        if not any(p[:4] == b"modl" for p in parts): stop("%s: the munger found nothing to draw in it" % os.path.basename(f))
        out += parts
    return out

def make_animations(folder, b):
    """zaf_ and zaa_ chunks of the animation banks in a folder: one folder for each, with basepose.msh and its animations."""
    out = []
    for bank in sorted(glob.glob(folder + "/*/")):
        made = anims.compile(bank, b + "/animations/" + os.path.basename(bank[:-1]))
        if not made: stop("ZenAsset made nothing from %s" % bank)
        out += made
    return out

BACKUPS = "mod_backups"             # in GameData, outside addon/: the game would load a copy there too

def sha256(data): return hashlib.sha256(data).hexdigest()

def mission_file(gamedata, addon):
    """addon/<addon>/data/_lvl_pc/mission.lvl, with the capitals the folder has (None if it is not installed)."""
    base = next((gamedata + "/addon/" + n for n in os.listdir(gamedata + "/addon") if n.lower() == addon.lower()), None) if os.path.isdir(gamedata + "/addon") else None
    for root, _, names in os.walk(base or "/nonexistent"):
        if os.path.basename(root).lower() == "_lvl_pc" and "mission.lvl" in (n.lower() for n in names):
            return root + "/" + next(n for n in names if n.lower() == "mission.lvl")
    return None

def original_mission(gamedata, addon):
    """What the addon's mission.lvl was before any mod patched it: the copy the installer put away, or the file itself."""
    path = mission_file(gamedata, addon)
    if not path: stop("addon/%s is not installed: its missions are what this mod patches" % addon)
    backup = "%s/%s/%s_mission.lvl" % (gamedata, BACKUPS, addon)
    return open(backup if os.path.exists(backup) else path, "rb").read()

def patch_missions(mod, gamedata, own, b):
    """ScriptMod.patchMission: the compiled scripts of other addons' missions, changed by what the mod says (bf2_tools/luac50.py).
    Gives {addon: (new mission.lvl, sha256 of the original)}. Stops when a mission does not name what is swapped, when a class is
    swapped for one that is not there, or when a file of the mod is read where a class it is made from may not be loaded."""
    out = {}
    for addon in sorted({p["addon"] for p in mod["patches"]}):
        mine = [p for p in mod["patches"] if p["addon"] == addon]; original = original_mission(gamedata, addon)
        wanted = {}
        for p in mine: wanted.setdefault(p["mission"].lower(), []).append(p)
        seen = set(); read_by = {}                              # the classes each mission reads from each side file
        def edit(name, body):
            todo = wanted.get(name.lower())
            if not todo: return None
            if name.lower() in seen: stop("the mission %s is in %s twice" % (name, addon))
            seen.add(name.lower()); f = luac50.parse(body)
            for p in todo:
                swaps = dict(p["swap"]); got = luac50.swap_names(f, swaps)
                for old, n in got.items():
                    if not n: stop("%s of %s does not name %s: nothing to swap" % (name, addon, old))
                if p["read"]:
                    try: luac50.read_names(f, p["file"], p["read"])
                    except KeyError: stop("%s of %s does not read %s" % (name, addon, p["file"]))
                for pack in p["packs"]:
                    try: luac50.read_after(f, p["file"], pack)
                    except KeyError: stop("%s of %s does not read %s" % (name, addon, p["file"]))
                names = set()
                for fn in luac50.functions(f):
                    for _, _, g, args in luac50.calls(fn):
                        if g == "ReadDataFile" and args and args[0] and args[0].lower().replace("/", "\\") == p["file"].lower(): names |= {a.lower() for a in args[1:] if a} or {"*"}
                read_by[name.lower(), p["file"].lower()] = names
                for fn in luac50.functions(f):
                    if fn["ms"] > 128: stop("%s of %s needs %d registers: the game's Lua has 128" % (name, addon, fn["ms"]))
            return luac50.dump(f)
        data, changed = lvl.edit_scripts(original, edit)
        for m in wanted:
            if m not in seen: stop("%s has no mission %s" % (addon, m))
        source = {}                                             # each side file: where its classes are
        for p in mine:
            f = p["file"]
            if f in source: continue
            found = weapons.find([gamedata + "/data/_lvl_pc"], f.replace("\\", "/"))
            if not found: stop("patchMission: there is no side file %s" % f)
            where = dict(units.scan(found)[1])
            for n, l in weapons.scan(found)[1].items(): where[n] = where.get(n, set()) | l
            source[f] = (found, weapons.scan(found)[2], where)
        for p in mine:
            found, known, where = source[p["file"]]
            for unit in [u for _, u in p["swap"]] + p["read"]:
                if weapons.fnv(unit) not in known and not any(unit.lower() in own.get(q, ()) for q in p["packs"]): stop("patchMission: %s is no unit of %s" % (unit, p["file"]))
            for pack in p["packs"]:
                if pack not in mod["packs"]: stop("patchMission: %s is not a file of this mod (mod.pack)" % pack)
                if mod["packs"][pack]["parents"].lower() != p["file"].lower(): stop("patchMission: %s is made from %s, not %s" % (pack, mod["packs"][pack]["parents"], p["file"]))
                classes = mod["packs"][pack]["classes"]; mine_ = {c["name"].lower() for c in classes}
                needed = {c["parent"].lower() for c in classes} | {v.lower() for c in classes for k, v in c["values"] if k in ("WeaponName", "OrdnanceName")}
                read = read_by[p["mission"].lower(), p["file"].lower()]; layers = {weapons.fnv(n) for n in read}
                gone = [] if "*" in read else sorted(n for n in needed - mine_ if n in where and not where[n] & layers)
                if gone: stop("%s of %s reads %s where %s may not be loaded: it has to read a unit that has them first" % (p["mission"], addon, pack, ", ".join(gone)))
        out[addon] = (data, sha256(original)); print("== %s: patched %d missions of %s (%s)" % (mod["id"], len(changed), addon, ", ".join(sorted(changed))))
    return out

def make_pack(file, pack, id, project, gamedata, b):
    """The side file of a mod's own (ScriptMod.pack): what is in assets/<name>/ (textures/, animations/, models/), munged, then its classes.
    Returns (bytes, {lower case names of its units}). Stops when a class has no parent, or names a model or weapon nobody has."""
    name = file[len(id) + 1:-4]; folder = "%s/assets/%s" % (project, name)
    chunks_ = make_textures(folder + "/textures", b) + make_animations(folder + "/animations", b) + make_models(folder + "/models", b)
    melee = combos.compile(folder + "/combos", b + "/combos")
    if melee is None: stop("ConfigMunge could not make the combos of %s" % folder)
    chunks_ += melee.values()
    if not chunks_: stop("%s: no pieces in %s" % (file, folder))
    source = weapons.find([gamedata + "/data/_lvl_pc"], pack["parents"].replace("\\", "/"))
    if not source: stop("%s: there is no side file %s for its parents" % (file, pack["parents"]))
    parent_weapons, parent_units = weapons.scan(source)[0], units.scan(source)[0]
    sb = open(source, "rb").read()
    def named(buf, tags):
        return {lvl.text(buf[p:q]).lower() for t, x, y in lvl.walk(buf, 8, len(buf)) if t in tags for k, p, q in lvl.chunks(buf, x, y, False) if k == b"NAME"}
    models = named(sb, (b"modl",)); mine = b"".join(chunks_)
    models |= {lvl.text(c[8 + 8:]).lower() for c in chunks_ if c[:4] == b"modl"}   # NAME is the model's first chunk
    bones, points = [], {}                                 # the points of each model of the mod: its skeleton comes just before it
    for c in chunks_:
        if c[:4] == b"skel": bones = [x["name"].lower() for x in modl.read_skel(c)]
        elif c[:4] == b"modl": points[lvl.text(c[8 + 8:]).lower()] = bones
    made, texts, body = {}, {}, b""
    for c in pack["classes"]:
        n, parent, kind = c["name"], c["parent"].lower(), c["kind"]
        if n.lower() in made or n.lower() in parent_weapons or n.lower() in parent_units: stop("%s: the name %s is taken, the game would skip it" % (file, n))
        known = parent_units if kind == "unit" else parent_weapons
        if parent not in known and made.get(parent) != kind: stop("%s: %s is made from %s, which %s does not have" % (file, n, c["parent"], pack["parents"]))
        values = dict(c["values"]) if kind != "unit" else None
        for k, v in c["values"]:
            if k in ("GeometryName", "HighResGeometry", "GeometryLowRes") and v.lower() not in models: stop("%s: %s says %s %s, a model that is not in assets/%s and not in %s" % (file, n, k, v, name, pack["parents"]))
            if k == "OrdnanceName" and made.get(v.lower()) != "ordnance" and v.lower() not in parent_weapons: stop("%s: %s fires %s, which nobody has" % (file, n, v))
            if k == "WeaponName" and made.get(v.lower()) != "weapon" and v.lower() not in parent_weapons: stop("%s: %s carries %s, which nobody has" % (file, n, v))
        if kind == "weapon" and values.get("FirePointName") and values.get("GeometryName", "").lower() in points and values["FirePointName"].lower() not in points[values["GeometryName"].lower()]:
            stop("%s: %s fires from %s, which its model %s does not have" % (file, n, values["FirePointName"], values["GeometryName"]))
        made[n.lower()] = kind
        if kind == "unit": body += units.unit_class(n, c["parent"], c["values"])
        else: body += weapons.gun_class(kind, n, c["parent"], c["values"])
        if c["label"]: texts["entity." + n.replace("_", ".", 1) if kind == "unit" else weapons.name_key(n)] = c["label"]
    data = lvl.chunk(b"ucfb", (weapons.labels(texts, gamedata) if texts else b"") + mine + body)
    return data, {n for n, k in made.items() if k == "unit"}

def script_mod(cfg, code, b):
    mod = cfg["script_mod"]; id = mod["id"]; guns = list(mod["guns"].values()); var = slots.variable(id)
    if "--uninstall" in sys.argv:
        L = modtools.game_folder("the mod is taken out of it") + "/data/_lvl_pc"
        slots.uninstall(L, "match", var)
        for n in [id + ".lvl", *(g["name"] + ".lvl" for g in guns), *mod["packs"]]:
            if os.path.exists(L + "/" + n): os.remove(L + "/" + n); print("removed " + n)
        for addon in sorted({p["addon"] for p in mod["patches"]}): restore_mission(L + "/../..", addon)
        return
    gamedata = modtools.game_folder("the guns are copies of ones in the game's files")
    for g in guns: g["weapon"], g["ordnance"] = dict(sorted(g["weapon"].items())), dict(sorted(g["ordnance"].items()))     # Lua's order is another one every time
    files = weapons.make(guns, gamedata, id)
    own = {}                                           # the mod's own side files, and the units in them
    for file, pack in mod["packs"].items():
        data, own[file] = make_pack(file, pack, id, os.path.dirname(b), gamedata, b); files[file] = data
    for file, unit in sorted({(f, u) for f, u, _, _ in mod["units"]}):
        source = weapons.find([gamedata + "/data/_lvl_pc"], file.replace("\\", "/"))
        if not source: stop("%s: there is no side file %s" % (unit, file))
        if weapons.fnv(unit) not in weapons.scan(source)[2]: stop("%s is no unit of %s" % (unit, file))
    lua = b + "/scripts/%s.lua" % id; open(lua, "w").write(code)
    play_with_others(mod, lua, b)
    patched = patch_missions(mod, gamedata, own, b)
    for p in mod["announce"]:
        for f in p["files"]:
            if f not in own: stop("announce %s: %s is not a file of this mod (mod.pack)" % (p["name"], f))
    if "--check" in sys.argv: return
    package(b, mod, code, "match", mod["title"], var, files)
    for addon, (data, original) in patched.items():
        os.makedirs("%s/out/patches/%s" % (b, addon), exist_ok=True)
        for n, v in (("mission.lvl", data), ("original.sha256", original.encode()), ("patched.sha256", sha256(data).encode())): open("%s/out/patches/%s/%s" % (b, addon, n), "wb").write(v)
    print("== built", b + "/out")
    if "--dist" in sys.argv: zip_script_mod(os.path.dirname(b), mod, var, files, b + "/out")
    if "--install" in sys.argv: install_script_mod(id, var, files, b + "/out", G + "/data/_lvl_pc", patched)

INSTALL_TXT = """{title} {version}

INSTALL (close the game first)
  Windows: unzip the whole folder, then drag the game's GameData folder (the one with BattlefrontII.exe) onto Install.bat.
    Or double-click it: it finds the default Steam folder, or asks for the path.
  Linux / Steam Deck:  bash install.sh "<game folder>/GameData"
  To update, install the new version over the old one.

UNINSTALL
  Windows, in a command prompt:  Install.bat /uninstall "<game folder>\\GameData"
  Linux:  bash install.sh --uninstall "<game folder>/GameData"

BY HAND
  Copy files/*.lvl to GameData/data/_lvl_pc/, and one of files/slots/ too: user_script_<N>.lvl, where N is the first number
  from 11 up that the folder does not have yet.


"""

def zip_script_mod(project, mod, var, files, out):
    """dist/<title>_v<version>.zip: the installers of bf2_tools/installer, the files, a loader for every number, and the
    project's README.txt up to its line DEVELOPMENT."""
    top = mod["title"]; names = [mod["id"] + ".lvl", *files]; z = "%s/dist/%s_v%s.zip" % (project, re.sub(r"\W+", "_", top), mod["version"])
    needs = sorted({f.replace("\\", "/") for f in [g["file"] for g in mod["guns"].values()] + [u[0] for u in mod["units"]] if "side" in f.lower()})
    fill = {"TITLE": top, "VAR": var, "FILES_SH": " ".join(names), "FILES_BAT": " ".join(names),
            "NEEDS_SH": " ".join('"%s"' % n for n in needs), "NEEDS_BAT": " ".join('"%s"' % n.replace("/", "\\") for n in needs),
            "PATCHES_SH": " ".join(sorted({p["addon"] for p in mod["patches"]})), "PATCHES_BAT": " ".join(sorted({p["addon"] for p in mod["patches"]}))}
    readme = INSTALL_TXT.format(title=top, version=mod["version"])
    if os.path.exists(project + "/README.txt"): readme += re.split(r"(?m)^DEVELOPMENT", re.sub(r"\A.*\n=+\n+", "", open(project + "/README.txt").read()))[0].rstrip() + "\n"
    os.makedirs(project + "/dist", exist_ok=True)
    with zipfile.ZipFile(z, "w", zipfile.ZIP_DEFLATED) as f:
        f.writestr(top + "/README.txt", readme.replace("\n", "\r\n"))
        for n in ("Install.bat", "install.sh"):
            text = open(TOOLS + "/installer/" + n).read()
            for k, v in fill.items(): text = text.replace("@%s@" % k, v)
            if n.endswith(".bat"): text = text.replace("\n", "\r\n")
            info = zipfile.ZipInfo(top + "/" + n); info.external_attr = 0o100755 << 16; info.compress_type = zipfile.ZIP_DEFLATED; f.writestr(info, text)
        for n in names: f.write(out + "/" + n, "%s/files/%s" % (top, n))
        for n in sorted(os.listdir(out + "/slots")): f.write(out + "/slots/" + n, "%s/files/slots/%s" % (top, n))
        for d, _, names_ in os.walk(out + "/patches"):
            for n in names_: f.write(d + "/" + n, "%s/files/patches/%s/%s" % (top, os.path.basename(d), n))
    print("== made", z)

def restore_mission(gamedata, addon):
    """Puts back the mission.lvl that the installer put away, and the folder is empty again."""
    backup = "%s/%s/%s_mission.lvl" % (gamedata, BACKUPS, addon); path = mission_file(gamedata, addon)
    if not os.path.exists(backup): print("no copy of the original mission.lvl of %s: it stays as it is (install it again to get the original)" % addon); return
    if not path: stop("addon/%s is not there to put its mission.lvl back in" % addon)
    shutil.copy(backup, path); os.remove(backup); print("put back the original mission.lvl of " + addon)
    try: os.rmdir("%s/%s" % (gamedata, BACKUPS))
    except OSError: pass

def install_missions(gamedata, patched):
    for addon, (data, original) in patched.items():
        path = mission_file(gamedata, addon); backup = "%s/%s/%s_mission.lvl" % (gamedata, BACKUPS, addon)
        have = sha256(open(path, "rb").read())
        if have == original and not os.path.exists(backup):
            os.makedirs(os.path.dirname(backup), exist_ok=True); shutil.copy(path, backup)
        elif not os.path.exists(backup): stop("addon/%s/mission.lvl is not the one this mod was made for (its hash is %s)" % (addon, have[:12]))
        open(path, "wb").write(data); print("== patched addon/%s/mission.lvl (the original is in %s/)" % (addon, BACKUPS))

def install_script_mod(id, var, files, out, L, patched):
    if modtools.game_running(): stop("close the game first")
    if not os.path.exists(L + "/user_script_10.lvl"): print("!! warning: no user_script_10.lvl: the unofficial 1.3 patch does not seem to be installed. The mod needs it.")
    n = slots.free(L, "match", var)
    if n is None: stop("user_script 11-20 are all taken")
    for f in [id + ".lvl", *files]: shutil.copy(out + "/" + f, L + "/" + f)
    shutil.copy(out + "/slots/user_script_%d.lvl" % n, L + "/user_script_%d.lvl" % n)
    install_missions(L + "/../..", patched)
    print("== installed to %s (user_script_%d.lvl is the loader)" % (L, n))

def main():
    args = [a for a in sys.argv[1:] if not a.startswith("-")]
    for a in sys.argv[1:]:
        if a.startswith("-") and a not in ("--check", "--install", "--dist", "--uninstall"): stop("unknown option %r (see the first lines of build.py)" % a)
    if len(args) != 1: sys.exit(__doc__)
    project = os.path.abspath(args[0]); b = project + "/build"
    if not os.path.exists(project + "/build.hxml"): stop("%s has no build.hxml" % project)
    for tool in ("haxe", "luajit"):
        if not shutil.which(tool): stop("%s is not installed" % tool)
    shutil.rmtree(b, ignore_errors=True); os.makedirs(b + "/scripts")
    code = compile_haxe(project); cfg = describe(code, b)
    if "script_mod" in cfg: return script_mod(cfg, code, b)
    if "menu_mod" in cfg: return menu_mod(cfg, code, b)
    if "--uninstall" in sys.argv: stop("--uninstall is for a ScriptMod; to take an addon out, delete its folder in GameData/addon")
    cfg["copy"] = [os.path.normpath(os.path.join(project, d)) for d in cfg["copy"]]
    for d in cfg["copy"]:
        if not os.path.isdir(d): stop("copyFrom: no folder " + d)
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
    if modtools.game_running(): stop("close the game first")
    for need in cfg["needs"]:
        if not os.path.isdir(G + "/addon/" + need): stop("addon/%s is not installed, this addon needs it" % need)
    shutil.copytree(out, G + "/addon/" + cfg["id"], dirs_exist_ok=True); print("== installed to", G + "/addon/" + cfg["id"])
main()
