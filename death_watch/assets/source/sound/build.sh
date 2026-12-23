#!/bin/bash
# After a change here: makes ../../sound/dw.lvl and dw_voices.lvl again with the Mod Tools.
#   dwt_unit.snd   which line or sound is played when
#   dwt.sfx        the darksaber's sounds, kept in memory
#   dwt_vo.stm     the voice lines, played from the file (too big for memory: the game would drop them all)
set -e
here=$(cd "$(dirname "$0")" && pwd); tools=${BF2_MODTOOLS:-$HOME/BF2_ModTools}/ToolsFL/bin
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
mkdir "$work"/{src,munged,out}; cp "$here"/* "$work/src"; cd "$work/src"
export WINEPREFIX=$HOME/.wine-bf2modtools WINEDEBUG=-all WINEDLLOVERRIDES='mscoree,mshtml=;winex11.drv,winewayland.drv='
{
	wine "$tools/ConfigMunge.exe" -inputfile '*.snd' -platform pc -sourcedir . -outputdir '..\munged' -hashstrings -continue
	wine "$tools/SoundFLMunge.exe" -platform pc -banklistinput dwt.sfx -bankoutput '..\munged\' -resample -checkid noabort -verbose
	wine "$tools/SoundFLMunge.exe" -platform pc -banklistinput dwt_vo.stm -bankoutput '..\munged\' -stream -resample -checkid noabort -verbose
	for r in dwt dwtvo; do wine "$tools/LevelPack.exe" -inputfile $r.req -platform pc -sourcedir . -inputdir '..\munged' -outputdir '..\out' -continue; done
} > "$work/log" 2>&1
if grep -iE 'error' "$work/log" | grep -v MESA; then exit 1; fi
cp "$work/out/dwt.lvl" "$here/../../sound/dw.lvl"; cp "$work/out/dwtvo.lvl" "$here/../../sound/dw_voices.lvl"
