#!/usr/bin/env bash
# Builds the BFX for Dark Times addon with the SWBF2 Mod Tools under Wine.
#   ./build.sh            build only -> build/out/BDX/
#   ./build.sh --install  build, then copy it to the game's addon folder
#   ./build.sh --dist     build, then make the release zip in dist/
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
VERSION=0.1
[ -f "$HERE/build.local" ] && . "$HERE/build.local"
BF2_MODTOOLS="${BF2_MODTOOLS:-$HOME/BF2_ModTools}"
BIN="$BF2_MODTOOLS/ToolsFL/bin"
COMMON="$BF2_MODTOOLS/data/Common"
[ -d "$BIN" ] || { echo "!! Mod Tools not found at $BF2_MODTOOLS (set BF2_MODTOOLS)"; exit 1; }
# (the Wine prefix modern_shell_ui/build.sh sets up)
export WINEPREFIX="$HOME/.wine-bf2modtools" WINEDEBUG=-all
export WINEDLLOVERRIDES="mscoree,mshtml=;winex11.drv,winewayland.drv="
[ -e "$WINEPREFIX/drive_c/windows/syswow64/kernel32.dll" ] || { echo "!! run modern_shell_ui/build.sh once first (it makes the Wine prefix)"; exit 1; }

B="$HERE/build"
rm -rf "$B"
mkdir -p "$B"/{scripts,mission,munged,addme,out/BDX/data/_LVL_PC}

# The stock scripts a mission.lvl carries come from the Mod Tools (not shipped here)
SHARED="setup_teams gametype_conquest gametype_capture Objective MultiObjectiveContainer ObjectiveCTF ObjectiveAssault ObjectiveSpaceAssault ObjectiveConquest ObjectiveTDM ObjectiveOneFlagCTF SoundEvent_ctf ObjectiveGoto LinkedShields LinkedDestroyables LinkedTurrets Ambush PlayMovieWithTransition"
for s in $SHARED; do cp "$COMMON/scripts/$s.lua" "$B/scripts/"; done
cp "$HERE"/src/bfxdt_*.lua "$B/scripts/"
cp "$HERE/src/addme.lua" "$B/addme/"
cp "$COMMON/mission/ingame_movies.mcfg" "$B/mission/"

python3 -I - "$B" "$SHARED" <<'PY'
import sys, re, os
b, shared = sys.argv[1], sys.argv[2].split()
maps = re.findall(r'^\t(\w+) = \{ --', open(b + "/scripts/bfxdt_maps.lua").read(), re.M)
names = [m + e + "_con" for m in maps for e in "ab"]
def section(kind, items): return '\tREQN\n\t{\n\t\t"%s"\n%s\t}\n' % (kind, "".join('\t\t"%s"\n' % i for i in items))
for m in maps:
    for e in "ab":
        n = m + e + "_con"
        open("%s/scripts/%s.lua" % (b, n), "w").write(
            'ScriptCB_DoFile("bfxdt_common")\nBFXDT_Mission("%s", "%s")\n' % (m, e))
        open("%s/mission/%s.req" % (b, n), "w").write("ucft\n{\n" + section("script", [n]) + "}\n")
own = ["bfxdt_common", "bfxdt_maps", "bfxdt_sides"]
open(b + "/mission.req", "w").write("ucft\n{\n" + section("config", ["ingame_movies"]) + section("script", shared + own) + section("lvl", names) + "}\n")
print("== %d maps, %d missions" % (len(maps), len(names)))
PY

cd "$B"
run() { wine "$BIN/$1" "${@:2}" -platform PC 2>&1 | tr -d '\r' | grep -v '^$' || true; }
run ScriptMunge.exe -inputfile 'scripts\*.lua' -sourcedir . -outputdir munged
run ConfigMunge.exe -inputfile 'mission\*.mcfg' -sourcedir . -outputdir munged -hashstrings
(cd addme && run ScriptMunge.exe -inputfile addme.lua -sourcedir . -outputdir ..\\out\\BDX)
run LevelPack.exe -inputfile 'mission\*.req' -sourcedir . -inputdir munged -outputdir munged
run LevelPack.exe -inputfile mission.req -sourcedir . -inputdir munged -outputdir 'out\BDX\data\_LVL_PC'
cat ./*.log 2>/dev/null | tr -d '\r' || true
rm -f out/BDX/addme.script.req out/BDX/*.log
OUT="$B/out/BDX"
for f in "$OUT/addme.script" "$OUT/data/_LVL_PC/mission.lvl"; do
	[ -s "$f" ] || { echo "!! build failed: $f is missing"; ls -R "$B/out" "$B/munged" | head -60; exit 1; }
	echo "== built $f ($(stat -c %s "$f") bytes)"
done

case "${1:-}" in
--install)
	A="${SWBF2_GAMEDATA:?set SWBF2_GAMEDATA to the game\'s GameData folder}/addon"
	for need in BDT BFX; do [ -d "$A/$need" ] || { echo "!! addon/$need is not installed, this mod needs it"; exit 1; }; done
	mkdir -p "$A/BDX/data/_LVL_PC"
	cp "$OUT/addme.script" "$A/BDX/"
	cp "$OUT/data/_LVL_PC/mission.lvl" "$A/BDX/data/_LVL_PC/"
	echo "== installed to $A/BDX"
	;;
--dist)
	mkdir -p "$HERE/dist"
	Z="$HERE/dist/BFX_for_Dark_Times_v$VERSION.zip"
	rm -f "$Z"
	cp "$HERE/README.txt" "$B/out/"
	(cd "$B/out" && zip -q -r "$Z" BDX README.txt)
	echo "== made $Z"
	;;
esac
