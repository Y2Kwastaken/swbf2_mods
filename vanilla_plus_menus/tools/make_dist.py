#!/usr/bin/env python3
"""Makes the release zips in dist/ from a finished build:
   Vanilla_Plus_Menus_v<ver>.zip         installers + files/ (data .lvl files, slot loaders, dinput8.dll)
   Vanilla_Plus_Menus_v<ver>_source.zip  scripts, tools, build script and what builds it
Usage: make_dist.py <mod folder>"""
import sys
import zipfile
from pathlib import Path

VERSION = "1.0"
NAME = "Vanilla_Plus_Menus"
TOP = "Vanilla Plus Menus"

root = Path(sys.argv[1]).resolve()
out = root / "haxe" / "build" / "out"
dist = root / "dist"

huds = sorted(out.glob("vanilla_plus_menus_hud*.lvl"))
files = [out / "vanilla_plus_menus.lvl", *huds, out / "dinput8.dll"]
slots = sorted((out / "slots").glob("*.lvl"))
for f in files + [out / "install.sh", out / "Install.bat"]:
    if not f.is_file():
        sys.exit(f"!! missing {f}: run ./build.sh first")
if len(huds) != 6 or len(slots) != 10:
    sys.exit(f"!! expected 6 HUD files and 10 slot loaders in {out}, found {len(huds)} and {len(slots)}")

README_TXT = f"""Vanilla Plus Menus v{VERSION}
The stock menus of Star Wars Battlefront II (2005) Classic, made to fit a wide
screen, with settings for what the map lists show.

Requires: SWBF2 Classic (PC) and the Unofficial v1.3 patch r129 or newer.
Does not work together with Modern Shell UI: uninstall that first.

INSTALL
  Windows: drag the game's GameData folder (the one with BattlefrontII.exe)
    onto Install.bat. Or double-click it: it finds the default Steam folder,
    or asks for the path.
  Linux / Steam Deck:  bash install.sh "<game folder>/GameData"

  For menus that fill the screen, add your screen size to the game's Steam
  launch options:  /resolution 1920 1080
  (With gamescope, put it after %command%.)

  The installer copies, into GameData/data/_lvl_pc/:
    vanilla_plus_menus.lvl        the mod
    vanilla_plus_menus_hud*.lvl   the in-game HUD options
    custom_gc_<N>.lvl             a small loader, with the first free number
  and dinput8.dll into GameData/. It won't replace another mod's dinput8.dll.

  Linux / Steam Deck (Proton): dinput8.dll normally loads by itself. If
  settings are not saved, add this to the Steam launch options:
    WINEDLLOVERRIDES="dinput8=n,b" %command%

INSTALL BY HAND
  Copy files/vanilla_plus_menus*.lvl to GameData/data/_lvl_pc/. Copy
  files/slots/custom_gc_<N>.lvl there too, where N is the first number from
  11 up that the folder doesn't have yet. Copy files/dinput8.dll to GameData/.

SLOTS
  The 1.3 patch loads custom_gc_11.lvl, custom_gc_12.lvl, ... in order and
  stops at the first missing number. If you later uninstall a mod with a lower
  number than this one, run the installer again.

UNINSTALL
  Windows: Install.bat /uninstall "<game folder>\\GameData"
  Linux:   bash install.sh --uninstall "<game folder>/GameData"
  Settings stay in GameData/Vanilla_Plus_Menus.cfg; delete it too if you like.

ABOUT dinput8.dll
  Menu scripts can't write files. This small DLL reads and writes one file,
  GameData/Vanilla_Plus_Menus.cfg, and gives the game the HUD you picked. It
  passes DirectInput on to Windows' own dinput8.dll. Without it the menus
  work, but settings reset when the game closes and the HUD settings do
  nothing. Source: src/dll/vpm_dinput8.c in the source zip.
"""

dist.mkdir(exist_ok=True)
release = dist / f"{NAME}_v{VERSION}.zip"
with zipfile.ZipFile(release, "w", zipfile.ZIP_DEFLATED) as z:
    z.writestr(f"{TOP}/README.txt", README_TXT.replace("\n", "\r\n"))
    for f in files:
        z.write(f, f"{TOP}/files/{f.name}")
    for f in slots:
        z.write(f, f"{TOP}/files/slots/{f.name}")
    bat = (out / "Install.bat").read_text().replace("\r\n", "\n").replace("\n", "\r\n")
    z.writestr(f"{TOP}/Install.bat", bat)
    info = zipfile.ZipInfo(f"{TOP}/install.sh")
    info.external_attr = 0o100755 << 16
    info.compress_type = zipfile.ZIP_DEFLATED
    z.writestr(info, (out / "install.sh").read_bytes())

source = dist / f"{NAME}_v{VERSION}_source.zip"
sources = [root / n for n in ("README.md", "LICENSE", "build.sh", ".gitignore", "haxe/build.hxml")]
sources += sorted((root / "tools").glob("*.py"))
sources += [root / "tools" / "install.sh", root / "tools" / "Install.bat"]
for pattern in ("src/dll/*.c", "src/hud/*.lvl", "haxe/src/vpm/*.hx"):
    sources += sorted(root.glob(pattern))
# what the Haxe part is built with; build.sh looks for it next to the source folder
bf2_haxe = root.parent / "bf2_haxe"
shared = [bf2_haxe / "build.py"] + sorted((root.parent / "bf2_tools").glob("*.py")) + sorted((root.parent / "bf2_tools").glob("*.lua"))
shared += sorted((bf2_haxe / "lib" / "bf2lib").glob("*.hx")) + sorted((bf2_haxe / "lib" / "menulib").glob("*.hx"))
with zipfile.ZipFile(source, "w", zipfile.ZIP_DEFLATED) as z:
    for f in sources:
        z.write(f, f"{TOP} source/{f.relative_to(root)}")
    for f in shared:
        z.write(f, f.relative_to(root.parent))

for f in (release, source):
    print(f"== {f} ({f.stat().st_size} bytes)")
