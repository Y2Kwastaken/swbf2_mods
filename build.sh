#!/usr/bin/env bash
# Builds the menu mod with the SWBF2 Mod Tools under Wine:
#   custom_gc_11.lvl   shell menus (loaded by the 1.3 patch's shell)
#   user_script_11.lvl in-game menus (loaded by the 1.3 patch in every map)
#   ./build.sh            build only -> build/out/
#   ./build.sh --install  build, then copy both .lvl files into the game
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
GAME_LVL="${SWBF2_GAMEDATA:+$SWBF2_GAMEDATA/data/_lvl_pc}"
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

echo "== scriptmunge"
wine "$BIN/ScriptMunge.exe" -inputfile 'scripts\*.lua' -platform PC \
	-sourcedir . -outputdir '..\build\munged' 2>&1 | tr -d '\r'
echo "   munged files: $(ls "$HERE/build/munged" | tr '\n' ' ')"
[ -f ScriptMunge.log ] && { echo "   ScriptMunge.log:"; tr -d '\r' < ScriptMunge.log; }

echo "== texturemunge"
python3 -I "$HERE/tools/make_textures.py" | head -1
wine "$BIN/pc_TextureMunge.exe" -inputfile 'textures\*.tga' -platform PC \
	-sourcedir . -outputdir '..\build\munged' 2>&1 | tr -d '\r'
echo "   munged files: $(ls "$HERE/build/munged" | wc -l)"
[ -f pc_TextureMunge.log ] && { echo "   pc_TextureMunge.log:"; tr -d '\r' < pc_TextureMunge.log; }

echo "== levelpack"
wine "$BIN/LevelPack.exe" -inputfile custom_gc_11.req -platform PC \
	-sourcedir . -inputdir '..\build\munged' -outputdir '..\build\out' 2>&1 | tr -d '\r'

OUT="$HERE/build/out/custom_gc_11.lvl"
if [ ! -s "$OUT" ]; then
	echo "!! build failed: $OUT was not created"
	ls -la "$HERE/build/munged" "$HERE/build/out" || true
	exit 1
fi
echo "== built $OUT ($(stat -c %s "$OUT") bytes)"
strings "$OUT" | grep -q "custom_gc_11 (menu mod)" && echo "== script found inside .lvl"
echo "== textures inside .lvl: $(strings "$OUT" | grep -c '^bfm_' || true) names (expect 57)"

echo "== levelpack (in-game)"
wine "$BIN/LevelPack.exe" -inputfile user_script_11.req -platform PC \
	-sourcedir . -inputdir '..\build\munged' -outputdir '..\build\out' 2>&1 | tr -d '\r'
OUT2="$HERE/build/out/user_script_11.lvl"
if [ ! -s "$OUT2" ]; then
	echo "!! build failed: $OUT2 was not created"
	exit 1
fi
echo "== built $OUT2 ($(stat -c %s "$OUT2") bytes)"
strings "$OUT2" | grep -q "user_script_11 (menu mod" && echo "== in-game script found inside .lvl"

if [ "${1:-}" = "--install" ]; then
	if [ -z "$GAME_LVL" ] || [ ! -d "$GAME_LVL" ]; then
		echo "!! set SWBF2_GAMEDATA to the game's GameData folder to install"
		exit 1
	fi
	cp "$OUT" "$GAME_LVL/custom_gc_11.lvl"
	cp "$OUT2" "$GAME_LVL/user_script_11.lvl"
	echo "== installed to $GAME_LVL: custom_gc_11.lvl, user_script_11.lvl"
	echo "   (uninstall: delete those two files)"
fi

if [ "${1:-}" = "--dist" ]; then
	python3 -I "$HERE/tools/make_dist.py" "$HERE"
fi
