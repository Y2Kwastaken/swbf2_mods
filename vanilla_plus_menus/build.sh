#!/usr/bin/env bash
# Builds the menu mod. The script and its loaders are made by bf2_haxe/build.py (it knows the Mod Tools and Wine);
# this adds the parts only this mod has, and the installer:
#   haxe/build/out/vanilla_plus_menus.lvl         the menus
#   haxe/build/out/slots/custom_gc_N.lvl          small loaders the 1.3 patch finds by number
#   haxe/build/out/vanilla_plus_menus_hud*.lvl    smaller in-game HUDs
#   haxe/build/out/dinput8.dll                    settings saving (needs mingw)
#   ./build.sh            build only
#   ./build.sh --install  build, then install with install.sh (picks free slots)
#   ./build.sh --dist     build, then make the release zips in dist/
# Paths (BF2_MODTOOLS, SWBF2_GAMEDATA) are in build.local at the root of the repo, or in the environment.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
# Keep a copy of everything printed, so the build can be checked afterwards
exec > >(tee "$HERE/build.log") 2>&1
echo "== build started $(date)"
[ -f "$HERE/../build.local" ] && . "$HERE/../build.local"
OUT="$HERE/haxe/build/out"

python3 -I "$HERE/../bf2_haxe/build.py" "$HERE/haxe"
[ -s "$OUT/vanilla_plus_menus.lvl" ] || { echo "!! build failed: $OUT/vanilla_plus_menus.lvl was not created"; exit 1; }
strings "$OUT/vanilla_plus_menus.lvl" | grep "vanilla_plus_menus: ready" >/dev/null && echo "== script found inside .lvl"
cp "$HERE/tools/install.sh" "$HERE/tools/Install.bat" "$OUT/"

# Smaller in-game HUDs (Options > Vanilla Plus > HUD Size), made from the 1.3
# patch's own one-player HUD (src/hud, taken from its ingame.lvl)
python3 -I "$HERE/tools/make_hud.py" "$HERE/src/hud/1playerhud_v13.lvl" "$OUT" 100 85 70

# Optional settings helper (dinput8.dll): lets the Settings page save.
# Needs a 32-bit Windows C compiler (Fedora: dnf install mingw32-gcc).
CC32="${CC32:-i686-w64-mingw32-gcc}"
DLL="$OUT/dinput8.dll"
if command -v "$CC32" >/dev/null; then
	"$CC32" -O2 -Wall -Wextra -mincoming-stack-boundary=2 -shared -static-libgcc -Wl,--kill-at -s \
		-o "$DLL" "$HERE/src/dll/vpm_dinput8.c"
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
	bash "$OUT/install.sh" "$SWBF2_GAMEDATA" "$OUT"
fi

if [ "${1:-}" = "--dist" ]; then
	python3 -I "$HERE/tools/make_dist.py" "$HERE"
fi
