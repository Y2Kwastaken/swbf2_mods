#!/usr/bin/env python3
"""Makes the release zips in dist/ from a finished build:
   Modern_Shell_UI_v<ver>.zip         installers + files/ (data .lvl files, slot loaders, dinput8.dll)
   Modern_Shell_UI_v<ver>_source.zip  scripts, req files, tools, build script
Usage: make_dist.py <mod folder>"""
import sys
import zipfile
from pathlib import Path

VERSION = "1.4"
NAME = "Modern_Shell_UI"
TOP = "Modern Shell UI"

root = Path(sys.argv[1]).resolve()
out = root / "build" / "out"
dist = root / "dist"
dist.mkdir(exist_ok=True)

lvls = [out / "modern_shell_ui.lvl", out / "modern_shell_ui_ingame.lvl",
        out / "modern_shell_ui_hud100.lvl", out / "modern_shell_ui_hud85.lvl",
        out / "modern_shell_ui_hud70.lvl"] + sorted(out.glob("modern_shell_ui_hud*_nobg.lvl"))
dll = out / "dinput8.dll"
slots = sorted((out / "slots").glob("*.lvl"))
for f in lvls + [dll, out / "install.sh", out / "Install.bat"]:
    if not f.is_file():
        sys.exit(f"!! missing {f}: run ./build.sh first")
if len(slots) != 20:
    sys.exit(f"!! expected 20 slot loaders in {out / 'slots'}, found {len(slots)}")

README_TXT = f"""Modern Shell UI v{VERSION}
A cleaner, flatter look for the Star Wars Battlefront II (2005) Classic PC menus.

Requires: SWBF2 Classic (PC) and the Unofficial v1.3 patch r129 or newer.

INSTALL
  Windows: drag the game's GameData folder (the one with BattlefrontII.exe)
    onto Install.bat. Or double-click it: it finds the default Steam folder,
    or asks for the path.
  Linux / Steam Deck:  bash install.sh "<game folder>/GameData"

  The installer picks free slot numbers by itself, so it works next to
  other mods (see SLOTS). It copies, into GameData/data/_lvl_pc/:
    modern_shell_ui.lvl, modern_shell_ui_ingame.lvl   the mod
    modern_shell_ui_hud*.lvl                          the in-game HUD options
    custom_gc_<N>.lvl, user_script_<N>.lvl            small loaders
  and dinput8.dll into GameData/ (lets Options > Modern UI save settings,
  and does the HUD options).
  It won't replace another mod's dinput8.dll.

  Linux / Steam Deck (Proton): dinput8.dll normally loads by itself. If the
  Modern UI page says settings can't be saved, add this to the game's
  Steam launch options:  WINEDLLOVERRIDES="dinput8=n,b" %command%

  Updating from an older version: just run the installer. (From v1.1 or
  v1.2-beta it also turns the old custom_gc / user_script file into a loader.)

INSTALL BY HAND
  Copy files/modern_shell_ui.lvl, files/modern_shell_ui_ingame.lvl and
  every files/modern_shell_ui_hud*.lvl to GameData/data/_lvl_pc/. Then, from files/slots/, copy custom_gc_<N>.lvl
  and user_script_<N>.lvl, where N is the first number from 11 up that the
  folder doesn't have yet (it may be different for the two). Copy
  files/dinput8.dll to GameData/.

SLOTS
  The 1.3 patch loads custom_gc_11.lvl, custom_gc_12.lvl, ... (and the same
  for user_script_) in order, and stops at the first missing number. Mods
  that each need their own number therefore have to fill 11, 12, 13, ...
  with no gaps. This mod's loaders exist for every number from 11 to 20.
  (10 is the 1.3 patch itself.) If you later uninstall a mod that sits
  below this one, the numbers above it stop loading: re-run the installer.

UNINSTALL
  Windows: Install.bat /uninstall "<game folder>\\GameData"
  Linux:   bash install.sh --uninstall "<game folder>/GameData"
  If another mod's file comes after the loader, the loader is kept (it then
  does nothing), so that mod still loads. Settings stay in
  GameData/Modern_Shell_UI.cfg; delete it too if you like.

ABOUT dinput8.dll
  The menu scripts can't write files, so this small DLL adds two script
  functions that read and write one file, GameData/Modern_Shell_UI.cfg. It
  passes DirectInput straight to Windows' own dinput8.dll and changes
  nothing else. Without it the menus work the same, but settings and saved
  setups reset when the game closes, and the HUD options do nothing.
  For the HUD options, when a map loads the game's one-player HUD, the DLL
  gives the game the mod's copy instead (game files are not changed).
  Source: src/dll/bfm_dinput8.c.

WHAT IT CHANGES
  - Flat dark-and-amber buttons, frames and widgets; one compact top bar.
  - Singleplayer and Multiplayer open on mode cards. Keys 1/2/3 pick a card,
    Tab switches section, Esc on a page goes back to the cards.
  - "Last played" tag, tidier lists, Options order, compact Profile screen,
    new warm charcoal background.
  - Pause menu, in-game options, class select and end-of-match stats restyled.
  - Options > Modern UI: accent color (amber, blue, green, red), start
    screen (mode cards or Instant Action), background (modern or the game's
    own), remember map picks.
  - (1.4) Options > Modern UI can hide the space maps, and eras you don't
    play, in Instant Action. Create Game still lists everything.
  - Instant Action and Create Game remember your ticked modes, eras and
    playlist. Save setup / Load setup keep three named setups, shared
    between the two.
  - With several maps ticked, only eras those maps have are listed.
  - In game: smaller HUD (70% by default, or 85% / 100%), text kept at full
    size; the blue panels behind the weapons and scores are gone (Options >
    Modern UI to bring them back); larger kill feed; lighter team scores.
  - Enter logs in on the GameSpy login page.

COMPATIBILITY
  Works next to mods that use other custom_gc / user_script numbers (see
  SLOTS). Mods that replace the same menus may still clash.

WIDESCREEN (optional)
  Add /resolution 1920 1080 (your screen size) to the game's Steam launch
  options and the main menus fill the screen at full size instead of a 4:3
  box. With gamescope, put it after %command%.
"""

release = dist / f"{NAME}_v{VERSION}.zip"
with zipfile.ZipFile(release, "w", zipfile.ZIP_DEFLATED) as z:
    z.writestr(f"{TOP}/README.txt", README_TXT.replace("\n", "\r\n"))
    for f in lvls + [dll]:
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
files = [root / "README.md", root / "LICENSE", root / "build.sh", root / ".gitignore"]
files += sorted((root / "tools").glob("*.py"))
files += [root / "tools" / "install.sh", root / "tools" / "Install.bat"]
files += sorted((root / "src").glob("*.req"))
files += [root / "haxe" / "build.hxml", root / "haxe" / "ingame" / "build.hxml"] + sorted((root / "haxe" / "src").glob("*.hx"))
files += sorted((root / "src" / "dll").glob("*.c"))
files += sorted((root / "src" / "hud").glob("*.lvl"))
files += sorted((root / "src" / "art").glob("*"))
files += sorted((root / "docs" / "screenshots").glob("*.jpg"))
files += sorted((root / "docs").glob("*.md"))
# what the Haxe part is built with; build.sh looks for it next to the source folder
bf2_haxe = root.parent / "bf2_haxe"
shared = [bf2_haxe / "tools" / n for n in ("haxelua.py", "lua50.py", "shim.lua")]
shared += [bf2_haxe / "lib" / "bf2lib" / n for n in ("LuaTools.hx", "Types.hx")] + sorted((bf2_haxe / "lib" / "menulib").glob("*.hx"))
with zipfile.ZipFile(source, "w", zipfile.ZIP_DEFLATED) as z:
    for f in files:
        z.write(f, f"{TOP} source/{f.relative_to(root)}")
    for f in shared:
        z.write(f, f.relative_to(root.parent))

for f in (release, source):
    print(f"== {f} ({f.stat().st_size} bytes)")
