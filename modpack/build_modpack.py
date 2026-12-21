#!/usr/bin/env python3
"""Builds the Battlefront Plus Pack: modpack/build/modpack_files (payload.json and the files it names) and the installer program.

  ./build_modpack.py              build each mod from its project, then the pack
  ./build_modpack.py --no-build   use what is in each project's build folder already (not for a release)
  ./build_modpack.py --dist       also zip: dist/Battlefront_Plus_Pack_v<version>.zip (the program for Windows and Linux, and modpack_files)

The mods keep their own projects, installers and zips; this only gathers their files."""
import hashlib, json, os, re, shutil, subprocess, sys, time, zipfile
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE); B = HERE + "/build/modpack_files"
sys.path[:0] = [ROOT + "/bf2_tools"]
NAME = "Battlefront Plus Pack"
VERSION = open(HERE + "/VERSION").read().strip()

def stop(s): sys.exit("!! " + s)
def sha(p): return hashlib.sha256(open(p, "rb").read()).hexdigest()
def build(project):
    if "--no-build" not in sys.argv:
        r = subprocess.run([sys.executable, ROOT + "/bf2_haxe/build.py", ROOT + "/" + project])
        if r.returncode: stop("%s did not build" % project)
def version_in(path, pattern):
    m = re.search(pattern, open(path).read())
    if not m: stop("no version in " + path)
    return m[1]

def link_tree(src, dst):
    """A copy that costs no disk: hard links (a real copy where that is not possible)."""
    def one(a, b):
        try: os.link(a, b)
        except OSError: shutil.copy2(a, b)
    shutil.copytree(src, dst, copy_function=one)
def link_file(src, dst):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    try: os.link(src, dst)
    except OSError: shutil.copy2(src, dst)
def size_of(path):
    if os.path.isfile(path): return os.path.getsize(path)
    return sum(os.path.getsize(os.path.join(d, f)) for d, _, fs in os.walk(path) for f in fs)
def with_sizes(comp):
    comp["size"] = sum(size_of(B + "/" + it["src"]) for it in comp["items"] if it["kind"] in ("file", "tree") and "src" in it)
    return comp

def stage_bfx():
    """Battlefront Extreme 2.2, from its own installer (opened with innoextract, never run)."""
    setup = ROOT + "/mods/bfx_2.2_setup.exe"; un = ROOT + "/mods/BFX_2.2_unpacked"
    if not os.path.exists(setup): stop("mods/bfx_2.2_setup.exe is missing (BFX 2.2's installer)")
    if not os.path.exists(un + "/.done"):
        shutil.rmtree(un, ignore_errors=True); os.makedirs(un)
        if subprocess.run(["innoextract", "-s", "-m", "-d", un, setup]).returncode: stop("innoextract could not open the BFX installer")
        open(un + "/.done", "w").write("ok")
    app = un + "/app"; d = B + "/bfx"
    link_tree(app + "/ADDON/BFX", d + "/addon/BFX"); link_tree(app + "/DATA/_LVL_PC/SIDE/BFX", d + "/side/BFX")
    items = [{"kind": "tree", "src": "bfx/addon/BFX", "dest": "addon/BFX"}, {"kind": "tree", "src": "bfx/side/BFX", "dest": "data/_lvl_pc/side/BFX"}]
    for sub in sorted(os.listdir(app + "/DATA/_LVL_PC/FPM")):
        for f in sorted(os.listdir(app + "/DATA/_LVL_PC/FPM/" + sub)):
            link_file("%s/DATA/_LVL_PC/FPM/%s/%s" % (app, sub, f), "%s/fpm/%s/%s" % (d, sub.lower(), f))
            items.append({"kind": "file", "src": "bfx/fpm/%s/%s" % (sub.lower(), f), "dest": "data/_lvl_pc/fpm/%s/%s" % (sub.lower(), f)})
    return with_sizes({"id": "bfx", "title": "Battlefront Extreme", "version": "2.2", "needs": ["patch13"], "provides": "bfx",
            "about": "The big overhaul of the Clone Wars and Galactic Civil War eras: new armies, units, weapons and sounds. Adds its own eras to the map list.", "items": items})

def stage_dt2():
    """Dark Times II: Rising Son, from its installer's files (already unpacked in mods/)."""
    app = ROOT + "/mods/Dark_Times_II_-_Rising_Son/app"
    if not os.path.isdir(app + "/addon/BDT"): stop("mods/Dark_Times_II_-_Rising_Son/app/addon/BDT is missing")
    d = B + "/dt2"; link_tree(app + "/addon/BDT", d + "/addon/BDT"); link_file(app + "/DATA/_LVL_PC/custom_gc_11.lvl", d + "/custom_gc_11.lvl")
    return with_sizes({"id": "dt2", "title": "Dark Times II: Rising Son", "version": "2", "needs": ["patch13"], "provides": "dt2",
            "about": "A big mod with its own story, units and maps: the Dark Times era, between the Clone Wars and the Galactic Civil War.", "items": [
        {"kind": "tree", "src": "dt2/addon/BDT", "dest": "addon/BDT"},
        {"kind": "file", "src": "dt2/custom_gc_11.lvl", "dest": "data/_lvl_pc/custom_gc_11.lvl", "marker": ["Dark Times: The Rising Son"]}]})

def stage_vpm():
    if "--no-build" not in sys.argv:
        if subprocess.run(["bash", ROOT + "/vanilla_plus_menus/build.sh"], stdout=subprocess.DEVNULL).returncode: stop("vanilla_plus_menus did not build")
    out = ROOT + "/vanilla_plus_menus/haxe/build/out"
    if not os.path.exists(out + "/dinput8.dll"): stop("vanilla_plus_menus/haxe/build/out is empty: run vanilla_plus_menus/build.sh (needs mingw for the DLL)")
    os.makedirs(B + "/vpm/slots")
    files = sorted(f for f in os.listdir(out) if f.startswith("vanilla_plus_menus") and f.endswith(".lvl"))
    for f in [*files, "dinput8.dll"]: shutil.copy(out + "/" + f, B + "/vpm/" + f)
    for f in os.listdir(out + "/slots"): shutil.copy(out + "/slots/" + f, B + "/vpm/slots/" + f)
    version = version_in(ROOT + "/vanilla_plus_menus/tools/make_dist.py", r'VERSION = "([\d.]+)"')
    return {"id": "vpm", "title": "Vanilla Plus Menus", "version": version, "needs": ["patch13"],
            "about": "Better menus that fit a wide screen, a smaller in-game HUD if you want one, and a settings page.", "items": [
        *[{"kind": "file", "src": "vpm/" + f, "dest": "data/_lvl_pc/" + f} for f in files],
        {"kind": "file", "src": "vpm/dinput8.dll", "dest": "dinput8.dll", "marker": ["vpm_SaveSettings", "vpm_LoadSettings"]},
        {"kind": "loader", "loaderKind": "custom_gc", "srcDir": "vpm/slots", "marker": ["vpm_LoaderSlot", "vpm_SaveSettings"]}]}

def stage_netfix():
    dll = ROOT + "/netfix/build/dsound.dll"
    if not os.path.exists(dll): stop("netfix/build/dsound.dll is missing (netfix/build.sh)")
    if b"swbf2_netfix" not in open(dll, "rb").read(): stop("dsound.dll has no netfix marker")
    os.makedirs(B + "/netfix", exist_ok=True); shutil.copy(dll, B + "/netfix/dsound.dll")
    version = version_in(ROOT + "/netfix/README.txt", r"swbf2_netfix ([\d.]+)")
    return {"id": "netfix", "title": "Net fix", "version": version, "about": "Fixes dropped connections and stalls in online games, and keeps a log that helps find the cause of problems.", "items": [
        {"kind": "file", "src": "netfix/dsound.dll", "dest": "dsound.dll", "marker": ["swbf2_netfix"]}]}

def stage_cisplus():
    build("bfx_cis_plus"); out = ROOT + "/bfx_cis_plus/build/out"
    if not os.path.isdir(out + "/patches/BFX"): stop("bfx_cis_plus has no build/out (build it without --check)")
    d = B + "/cisplus"; os.makedirs(d + "/slots"); items = []
    for f in sorted(os.listdir(out)):
        if f.endswith(".lvl"): shutil.copy(out + "/" + f, d + "/" + f); items.append({"kind": "file", "src": "cisplus/" + f, "dest": "data/_lvl_pc/" + f})
    for f in os.listdir(out + "/slots"):
        if f.startswith("user_script_"): shutil.copy(out + "/slots/" + f, d + "/slots/" + f)
    shutil.copy(out + "/patches/BFX/mission.lvl", d + "/mission.lvl")
    original = open(out + "/patches/BFX/original.sha256").read().strip(); patched = sha(d + "/mission.lvl")
    if patched != open(out + "/patches/BFX/patched.sha256").read().strip(): stop("the patched mission.lvl does not match its hash")
    items += [{"kind": "patch", "addon": "BFX", "src": "cisplus/mission.lvl", "originalSha": original, "patchedSha": patched},
              {"kind": "loader", "loaderKind": "user_script", "srcDir": "cisplus/slots", "marker": ["bfx_cis_plus_LoaderSlot"]}]
    version = version_in(ROOT + "/bfx_cis_plus/src/BfxCisPlus.hx", r'version: "([\d.]+)"')
    return {"id": "cisplus", "title": "BFX CIS Plus", "version": version, "needs": ["patch13", "bfx"],
            "about": "Makes the Separatist droids a match for the clones in Battlefront Extreme, and adds two elite droids: the BX Commando and the BX Captain. Changes one Battlefront Extreme file (the original is kept and put back if you uninstall).", "items": items}

def stage_laststand():
    build("last_stand"); out = ROOT + "/last_stand/build/out"
    if not os.path.exists(out + "/last_stand.lvl"): stop("last_stand has no build/out (build it without --check)")
    d = B + "/laststand"; os.makedirs(d + "/slots")
    shutil.copy(out + "/last_stand.lvl", d + "/last_stand.lvl")
    for f in os.listdir(out + "/slots"):
        if f.startswith("user_script_"): shutil.copy(out + "/slots/" + f, d + "/slots/" + f)
    version = version_in(ROOT + "/last_stand/src/LastStand.hx", r'version: "([\d.]+)"')
    return {"id": "laststand", "title": "Last Stand", "version": version, "needs": ["patch13"],
            "about": "A team is not beaten while a human on it is alive. Stock Battlefront II ends the match when your team's count hits 0, even with you still on your feet; with this the match goes on until you fall too. Works on every map and era. Online, the host needs it.", "items": [
        {"kind": "file", "src": "laststand/last_stand.lvl", "dest": "data/_lvl_pc/last_stand.lvl"},
        {"kind": "loader", "loaderKind": "user_script", "srcDir": "laststand/slots", "marker": ["last_stand_LoaderSlot"]}]}

def stage_addon(project, folder, id, title, needs, wants, about):
    build(project); src = "%s/%s/build/addon/%s" % (ROOT, project, folder)
    if not os.path.isdir(src): stop("%s has no build/addon/%s (build it without --check)" % (project, folder))
    link_tree(src, B + "/%s/%s" % (id, folder))
    version = version_in("%s/%s/src/%s.hx" % (ROOT, project, {"conversion_lite": "ConversionLite", "dt_bfx_addon": "DarkTimesAddon"}[project]), r'version: "([\d.]+)"')
    return {"id": id, "title": title, "version": version, "needs": needs, "wants": wants, "about": about,
            "items": [{"kind": "tree", "src": "%s/%s" % (id, folder), "dest": "addon/" + folder}]}

def main():
    shutil.rmtree(HERE + "/build", ignore_errors=True); os.makedirs(B)
    comps = [stage_bfx(), stage_dt2(), stage_vpm(), stage_netfix(), stage_cisplus(), stage_laststand(),
             stage_addon("conversion_lite", "CVL", "cvl", "Conversion Lite", ["patch13"], ["bfx"], "21 extra maps from the Conversion Pack. They play in the normal eras, and in the Battlefront Extreme eras if you have it."),
             stage_addon("dt_bfx_addon", "BDX", "bdx", "BFX for Dark Times", ["patch13", "bfx", "dt2"], [], "Battlefront Extreme's armies on 13 Dark Times II maps.")]
    comps = [c if "size" in c else with_sizes(c) for c in comps]
    bfx_sha = sha(B + "/bfx/addon/BFX/data/_LVL_PC/mission.lvl") if os.path.exists(B + "/bfx/addon/BFX/data/_LVL_PC/mission.lvl") else None
    patch = next(it for c in comps if c["id"] == "cisplus" for it in c["items"] if it["kind"] == "patch")
    if bfx_sha != patch["originalSha"]: stop("the mission.lvl of the BFX in the pack is not the one BFX CIS Plus patches (%s, %s)" % (bfx_sha, patch["originalSha"]))
    json.dump({"name": NAME, "version": VERSION, "components": comps}, open(B + "/payload.json", "w"), indent=1)
    print("== %s %s: %s" % (NAME, VERSION, ", ".join("%s %s" % (c["id"], c["version"]) for c in comps)))
    prog = HERE + "/build/program"; os.makedirs(prog)
    # the Windows program is a window program (no black console box); the command line version is its own file
    for goos, goarch, name, flags in (("windows", "amd64", "Battlefront Plus Pack.exe", ["-ldflags", "-H=windowsgui"]), ("windows", "amd64", "Battlefront Plus Pack (command line).exe", []),
                                      ("linux", "amd64", "battlefront_plus_pack", [])):
        r = subprocess.run(["go", "build", "-trimpath", *flags, "-o", prog + "/" + name, "."], cwd=HERE + "/installer", env={**os.environ, "GOOS": goos, "GOARCH": goarch, "CGO_ENABLED": "0"})
        if r.returncode: stop("go build failed for " + goos)
    for n in os.listdir(prog): os.utime(prog + "/" + n)   # go build leaves them dated 1970
    print("== built", prog)
    if "--dist" in sys.argv:
        os.makedirs(HERE + "/dist", exist_ok=True); z = "%s/dist/Battlefront_Plus_Pack_v%s.zip" % (HERE, VERSION); top = "Battlefront Plus Pack"
        with zipfile.ZipFile(z, "w", zipfile.ZIP_DEFLATED, compresslevel=4) as f:
            for n in sorted(os.listdir(prog)):
                info = zipfile.ZipInfo("%s/%s" % (top, n), time.localtime()[:6]); info.external_attr = 0o100755 << 16; info.compress_type = zipfile.ZIP_DEFLATED; f.writestr(info, open(prog + "/" + n, "rb").read())
            for d, _, files in os.walk(B):
                for n in files: f.write(d + "/" + n, "%s/modpack_files/%s" % (top, os.path.relpath(d + "/" + n, B)))
        print("== made", z)
main()
