#!/usr/bin/env bash
# Builds the menu mod with the SWBF2 Mod Tools under Wine:
#   modern_shell_ui.lvl         main menus
#   modern_shell_ui_ingame.lvl  in-game menus
#   slots/custom_gc_N.lvl, slots/user_script_N.lvl
#                               small loaders the 1.3 patch finds by number
#   dinput8.dll                 settings saving (needs mingw)
#   ./build.sh            build only -> build/out/
#   ./build.sh --install  build, then install with install.sh (picks free slots)
#   ./build.sh --dist     build, then make the release zips in dist/
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
# Keep a copy of everything printed, so the build can be checked afterwards
exec > >(tee "$HERE/build.log") 2>&1
echo "== build started $(date)"
# Paths: set these in the environment, or put them in build.local (not
# shipped) next to this script:
#   BF2_MODTOOLS   the SWBF2 Mod Tools folder (default: ~/BF2_ModTools)
#   SWBF2_GAMEDATA the game's GameData folder (only needed for --install)
[ -f "$HERE/build.local" ] && . "$HERE/build.local"
export BF2_MODTOOLS="${BF2_MODTOOLS:-$HOME/BF2_ModTools}"
BIN="$BF2_MODTOOLS/ToolsFL/bin"
if [ ! -d "$BIN" ]; then
	echo "!! Mod Tools not found at $BF2_MODTOOLS (set BF2_MODTOOLS)"
	exit 1
fi

# Separate Wine prefix so the Mod Tools never touch ~/.wine
export WINEPREFIX="$HOME/.wine-bf2modtools"
export WINEDEBUG=-all
# Skip Mono/Gecko install prompts, and run with no graphics driver: the munge
# tools are console programs, and this avoids the Mesa/EGL display errors.
export WINEDLLOVERRIDES="mscoree,mshtml=;winex11.drv,winewayland.drv="
# The munge tools are 32-bit, so the prefix is only usable once syswow64 exists
if [ ! -e "$WINEPREFIX/drive_c/windows/syswow64/kernel32.dll" ]; then
	if [ -d "$WINEPREFIX" ]; then
		echo "!! $WINEPREFIX exists but is incomplete (no 32-bit syswow64)."
		echo "   Delete it and run this again:  rm -rf $WINEPREFIX"
		exit 1
	fi
	echo "== creating Wine prefix $WINEPREFIX"
	echo "   first run only: this can take several minutes of high CPU, let it finish"
	# Fedora ships no standalone 'wineboot' wrapper, so run it through wine
	if ! wine wineboot --init > "$HERE/wineboot.log" 2>&1; then
		echo "!! Wine prefix setup failed, see $HERE/wineboot.log:"
		tail -20 "$HERE/wineboot.log"
		exit 1
	fi
	wineserver -w || true   # wait for setup to finish before using the prefix
	if [ ! -e "$WINEPREFIX/drive_c/windows/syswow64/kernel32.dll" ]; then
		echo "!! Wine prefix setup finished without the 32-bit part (syswow64)."
		echo "   Last lines of $HERE/wineboot.log:"
		tail -20 "$HERE/wineboot.log"
		exit 1
	fi
	echo "== Wine prefix ready"
fi

rm -rf "$HERE/build"
mkdir -p "$HERE/build/munged" "$HERE/build/out"
cd "$HERE/src"

echo "== texturemunge"
python3 -I "$HERE/tools/make_textures.py" | head -1
wine "$BIN/pc_TextureMunge.exe" -inputfile 'textures\*.tga' -platform PC \
	-sourcedir . -outputdir '..\build\munged' 2>&1 | tr -d '\r'
echo "   munged files: $(ls "$HERE/build/munged" | wc -l)"
[ -f pc_TextureMunge.log ] && { echo "   pc_TextureMunge.log:"; tr -d '\r' < pc_TextureMunge.log; }

# The mod's two data files have fixed names, whatever slot loads them:
#   modern_shell_ui.lvl         main menus: script modern_shell_ui + textures
#   modern_shell_ui_ingame.lvl  in-game menus: script modern_shell_ui_ingame
# Both scripts are written in Haxe (haxe/src). The accent-color textures that
# make_textures.py drew are added to the .req here, and the list of textures
# that have them goes in front of the script, as BFM_ACCENT_TEX.
# The 1.3 patch only loads custom_gc_N.lvl / user_script_N.lvl, so small
# loader files for each slot (build/out/slots) load these (see make_stubs).
echo "== haxe"
mkdir -p "$HERE/build/data/scripts"
SCRIPTS="$HERE/build/data/scripts"
python3 -I "$HERE/../bf2_haxe/tools/haxelua.py" "$HERE/haxe" "$SCRIPTS/modern_shell_ui.lua"
python3 -I "$HERE/../bf2_haxe/tools/haxelua.py" "$HERE/haxe/ingame" "$SCRIPTS/modern_shell_ui_ingame.lua"
python3 -I - "$HERE" <<'PY'
import sys, os
here = sys.argv[1]
def path(*names): return os.path.join(here, *names)
names = open(path("build/accent_textures.txt")).read().split()
variants = open(path("build/accent_variants.txt")).read().split()
lua = open(path("build/data/scripts/modern_shell_ui.lua")).read()
with open(path("build/data/scripts/modern_shell_ui.lua"), "w") as f:
    f.write("BFM_ACCENT_TEX = { " + " ".join(n + " = 1," for n in names) + " }\n" + lua)
req = open(path("src/modern_shell_ui.req")).read()
end = req.rindex("    }")  # end of the texture list
req = req[:end] + "".join('        "%s"\n' % v for v in variants) + req[end:]
open(path("build/data/modern_shell_ui.req"), "w").write(req)
PY
cp "$HERE/src/modern_shell_ui_ingame.req" "$HERE/build/data/"
echo "== scriptmunge (+ $(wc -l < "$HERE/build/accent_variants.txt") accent textures)"
python3 -I "$HERE/tools/make_stubs.py" "$HERE/build/stubs"
(cd "$HERE/build/data" && wine "$BIN/ScriptMunge.exe" -inputfile 'scripts\*.lua' -platform PC \
	-sourcedir . -outputdir '..\munged' 2>&1 | tr -d '\r')
[ -f "$HERE/build/data/ScriptMunge.log" ] && { echo "   ScriptMunge.log:"; tr -d '\r' < "$HERE/build/data/ScriptMunge.log"; }
(cd "$HERE/build/stubs" && wine "$BIN/ScriptMunge.exe" -inputfile 'scripts\*.lua' -platform PC \
	-sourcedir . -outputdir '..\munged' 2>&1 | tr -d '\r')

echo "== levelpack"
mkdir -p "$HERE/build/out/slots"
(cd "$HERE/build/data" && wine "$BIN/LevelPack.exe" -inputfile '*.req' -platform PC \
	-sourcedir . -inputdir '..\munged' -outputdir '..\out' 2>&1 | tr -d '\r')
(cd "$HERE/build/stubs" && wine "$BIN/LevelPack.exe" -inputfile '*.req' -platform PC \
	-sourcedir . -inputdir '..\munged' -outputdir '..\out\slots' 2>&1 | tr -d '\r')

OUT="$HERE/build/out/modern_shell_ui.lvl"
OUT2="$HERE/build/out/modern_shell_ui_ingame.lvl"
for f in "$OUT" "$OUT2"; do
	if [ ! -s "$f" ]; then
		echo "!! build failed: $f was not created"
		ls -la "$HERE/build/munged" "$HERE/build/out" || true
		exit 1
	fi
	echo "== built $f ($(stat -c %s "$f") bytes)"
done
strings "$OUT" | grep "modern_shell_ui (menu mod)" >/dev/null && echo "== script found inside .lvl"
echo "== textures inside .lvl: $(strings "$OUT" | grep -c '^bfm' || true) names"
strings "$OUT2" | grep "modern_shell_ui_ingame (menu mod" >/dev/null && echo "== in-game script found inside .lvl"
NSTUB=$(ls "$HERE/build/out/slots" | grep -c '\.lvl$' || true)
NWANT=$(ls "$HERE/build/stubs" | grep -c '\.req$' || true)
echo "== loader files: $NSTUB of $NWANT"
[ "$NSTUB" = "$NWANT" ] || { echo "!! some loader files were not built"; exit 1; }
cp "$HERE/tools/install.sh" "$HERE/tools/Install.bat" "$HERE/build/out/"

# Smaller in-game HUDs (Options > Modern UI > HUD size), made from the 1.3
# patch's own one-player HUD (src/hud, taken from its ingame.lvl)
python3 -I "$HERE/tools/make_hud.py" "$HERE/src/hud/1playerhud_v13.lvl" "$HERE/build/out" 100 85 70

# Optional settings helper (dinput8.dll): lets the Settings page save.
# Needs a 32-bit Windows C compiler (Fedora: dnf install mingw32-gcc).
CC32="${CC32:-i686-w64-mingw32-gcc}"
DLL="$HERE/build/out/dinput8.dll"
if command -v "$CC32" >/dev/null; then
	"$CC32" -O2 -Wall -Wextra -mincoming-stack-boundary=2 -shared -static-libgcc -Wl,--kill-at -s \
		-o "$DLL" "$HERE/src/dll/bfm_dinput8.c"
	echo "== built $DLL ($(stat -c %s "$DLL") bytes)"
else
	echo "!! $CC32 not found: dinput8.dll (settings saving) not built"
fi

if [ "${1:-}" = "--install" ]; then
	if [ -z "${SWBF2_GAMEDATA:-}" ] || [ ! -d "$SWBF2_GAMEDATA" ]; then
		echo "!! set SWBF2_GAMEDATA to the game's GameData folder to install"
		exit 1
	fi
	# (the same installer the release ships, run on the build folder)
	bash "$HERE/build/out/install.sh" "$SWBF2_GAMEDATA" "$HERE/build/out"
fi

if [ "${1:-}" = "--dist" ]; then
	python3 -I "$HERE/tools/make_dist.py" "$HERE"
fi
