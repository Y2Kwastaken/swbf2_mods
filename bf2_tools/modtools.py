"""Where things are (settings), and the Mod Tools run under Wine. Used by bf2_haxe/build.py.

Settings come from the environment, else from `build.local` in the root of the repo:
    BF2_MODTOOLS="$HOME/BF2_ModTools"
    SWBF2_GAMEDATA="/path/to/Star Wars Battlefront II Classic/GameData"
(a `build.local` in `bf2_haxe` or `vanilla_plus_menus` still works, with a note)."""
import os, re, shutil, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PREFIX = os.path.expanduser("~/.wine-bf2modtools")      # not ~/.wine: the Mod Tools never touch that

def stop(msg): sys.exit("!! " + msg)

def settings():
    s = {"BF2_MODTOOLS": "~/BF2_ModTools", "SWBF2_GAMEDATA": ""}
    for f in ("build.local", "bf2_haxe/build.local", "vanilla_plus_menus/build.local"):
        if os.path.exists(ROOT + "/" + f):
            if f != "build.local": print("== note: %s is read, but settings belong in build.local at the root of the repo" % f)
            s.update(re.findall(r'^(\w+)="?([^"\n]*)"?', open(ROOT + "/" + f).read(), re.M)); break
    return {k: os.path.expanduser(os.path.expandvars(os.environ.get(k, v))) for k, v in s.items()}

S = settings()
GAMEDATA = S["SWBF2_GAMEDATA"]
TOOLS = S["BF2_MODTOOLS"]

def game_folder(why):
    """GameData, or a stop that says why it is needed."""
    if not GAMEDATA or not os.path.isdir(GAMEDATA): stop("set SWBF2_GAMEDATA in build.local (%s)" % why)
    return GAMEDATA

def game_running():
    return subprocess.run(["pgrep", "-f", "[G]ameData.BattlefrontII"], capture_output=True).returncode == 0

def prefix():
    """The Wine prefix of the Mod Tools, made on first use (the tools are 32-bit, so it needs syswow64)."""
    kernel = PREFIX + "/drive_c/windows/syswow64/kernel32.dll"
    if os.path.exists(kernel): return dict(os.environ, WINEPREFIX=PREFIX, WINEDEBUG="-all",
        # no Mono/Gecko prompts, and no graphics driver: these are console programs
        WINEDLLOVERRIDES="mscoree,mshtml=;winex11.drv,winewayland.drv=")
    if os.path.isdir(PREFIX): stop("%s exists but is incomplete (no 32-bit syswow64). Delete it and run this again: rm -rf %s" % (PREFIX, PREFIX))
    print("== creating Wine prefix %s\n   first run only: this can take several minutes of high CPU, let it finish" % PREFIX)
    env = dict(os.environ, WINEPREFIX=PREFIX, WINEDEBUG="-all", WINEDLLOVERRIDES="mscoree,mshtml=;winex11.drv,winewayland.drv=")
    r = subprocess.run(["wine", "wineboot", "--init"], env=env, capture_output=True, text=True)     # (Fedora has no standalone wineboot)
    subprocess.run(["wineserver", "-w"], env=env)
    if r.returncode or not os.path.exists(kernel): stop("Wine prefix setup failed:\n" + (r.stdout + r.stderr)[-1500:])
    return prefix()

def run(cwd, exe, *args, platform=True):
    """A Mod Tools program (ScriptMunge.exe, LevelPack.exe...) in `cwd`; prints only its errors and warnings.
    They return 0 even when they fail: check that the file was made. ZenAsset is the one that knows no -platform."""
    bin = TOOLS + "/ToolsFL/bin"
    if not os.path.isdir(bin): stop("Mod Tools not found at %s (BF2_MODTOOLS in build.local)" % TOOLS)
    r = subprocess.run(["wine", bin + "/" + exe, *args, *(["-platform", "PC"] if platform else [])], cwd=cwd, env=prefix(), capture_output=True, text=True, errors="replace")
    t = "\n".join(l for l in (r.stdout + r.stderr).replace("\r", "").splitlines() if re.search(r"error|warning", l, re.I) and not re.search(r"\b0 errors|^MESA|egl", l, re.I))
    if t: print(t)

def munge(cwd, scripts="scripts\\*.lua", out="munged"):
    run(cwd, "ScriptMunge.exe", "-inputfile", scripts, "-sourcedir", ".", "-outputdir", out)

def pack(cwd, out, reqs="*.req", munged="munged"):
    """LevelPack: the .req files in cwd, with what is munged, into `out` (paths as the tool wants them)."""
    run(cwd, "LevelPack.exe", "-inputfile", reqs, "-sourcedir", ".", "-inputdir", munged, "-outputdir", out)
