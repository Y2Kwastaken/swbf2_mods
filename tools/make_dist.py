#!/usr/bin/env python3
"""Makes the release zips in dist/ from a finished build:
   Modern_Shell_UI_v<ver>.zip         the two .lvl files + readme, ready to install
   Modern_Shell_UI_v<ver>_source.zip  scripts, req files, tools, build script
Usage: make_dist.py <mod folder>"""
import sys
import zipfile
from pathlib import Path

VERSION = "1.1"
NAME = "Modern_Shell_UI"
TOP = "Modern Shell UI"

root = Path(sys.argv[1]).resolve()
out = root / "build" / "out"
dist = root / "dist"
dist.mkdir(exist_ok=True)

lvls = [out / "custom_gc_11.lvl", out / "user_script_11.lvl"]
for f in lvls:
    if not f.is_file():
        sys.exit(f"!! missing {f}: run ./build.sh first")

README_TXT = f"""Modern Shell UI v{VERSION}
A cleaner, flatter look for the Star Wars Battlefront II (2005) Classic PC menus.

Requires: SWBF2 Classic (PC) and the Unofficial v1.3 patch r129 or newer.

INSTALL
  Copy the two files in GameData/data/_lvl_pc/ into the game's
  GameData/data/_lvl_pc/ folder:
    custom_gc_11.lvl    main menus
    user_script_11.lvl  in-game menus (optional)

UNINSTALL
  Delete custom_gc_11.lvl and user_script_11.lvl from GameData/data/_lvl_pc/.

WHAT IT CHANGES
  - Flat dark-and-amber buttons, frames and widgets; one compact top bar.
  - Singleplayer and Multiplayer open on mode cards. Keys 1/2/3 pick a card,
    Tab switches section, Esc on a page goes back to the cards.
  - "Last played" tag, tidier lists, Options order, compact Profile screen,
    new warm charcoal background.
  - Pause menu, in-game options, class select and end-of-match stats restyled.

COMPATIBILITY
  Uses the v1.3 patch's custom_gc_11 and user_script_11 slots: another mod
  with the same file name can't be installed alongside it.

WIDESCREEN (optional)
  Add /resolution 1920 1080 (your screen size) to the game's Steam launch
  options and the main menus fill the screen at full size instead of a 4:3
  box. With gamescope, put it after %command%.
"""

release = dist / f"{NAME}_v{VERSION}.zip"
with zipfile.ZipFile(release, "w", zipfile.ZIP_DEFLATED) as z:
    z.writestr(f"{TOP}/README.txt", README_TXT.replace("\n", "\r\n"))
    for f in lvls:
        z.write(f, f"{TOP}/GameData/data/_lvl_pc/{f.name}")

source = dist / f"{NAME}_v{VERSION}_source.zip"
files = [root / "README.md", root / "LICENSE", root / "build.sh", root / ".gitignore"]
files += sorted((root / "tools").glob("*.py"))
files += sorted((root / "src").glob("*.req"))
files += sorted((root / "src" / "scripts").glob("*.lua"))
files += sorted((root / "docs" / "screenshots").glob("*.jpg"))
with zipfile.ZipFile(source, "w", zipfile.ZIP_DEFLATED) as z:
    for f in files:
        z.write(f, f"{TOP} source/{f.relative_to(root)}")

for f in (release, source):
    print(f"== {f} ({f.stat().st_size} bytes)")
