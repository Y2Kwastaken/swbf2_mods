#!/usr/bin/env bash
# Modern Shell UI installer (Linux / Steam Deck; Install.bat does the same on Windows).
#   bash install.sh "/path/to/Star Wars Battlefront II Classic/GameData"
#   bash install.sh --uninstall "/path/to/.../GameData"
# Picks the custom_gc / user_script slot numbers itself: the unofficial 1.3
# patch loads number 11, 12, ... in order and stops at the first missing one,
# so the mod goes in the first free number (or where it already is).
set -euo pipefail

UNINSTALL=
if [ "${1:-}" = "--uninstall" ]; then UNINSTALL=1; shift; fi
G="${1:-}"
SRC="${2:-$(cd "$(dirname "$0")" && pwd)/files}"
L="$G/data/_lvl_pc"
if [ -z "$G" ] || [ ! -d "$L" ]; then
	echo "Usage: bash install.sh [--uninstall] \"<game folder>/GameData\""
	echo "(the folder that holds BattlefrontII.exe)"
	exit 1
fi

# The mod's file: in the list of slots it was put in last time, or (older
# versions, no list) holding one of its names. (Same test as Install.bat.)
LIST="$G/Modern_Shell_UI.slots"
ours() {
	local b; b=$(basename "$1"); b=${b%.*}
	# (a listed .lvl only counts while it is still loader-sized: another mod may
	# have written its own file under that name since)
	{ [ -f "$LIST" ] && grep -qixF "$b" <(tr -d '\r' < "$LIST") &&
		{ [ "${1##*.}" != lvl ] || [ "$(stat -c %s "$1")" -le 4096 ]; }; } ||
		grep -qa -e bfm_LoaderSlot -e bfm_InGameLoaderSlot -e bfmenu_ -e bfm_SaveSettings "$1"
}

# Echo the slot to use for prefix $1: the first number from 11 that is free or
# already holds the mod (a copy after a gap would never load).
pick() {
	local n
	for n in $(seq 11 20); do
		if [ ! -e "$L/$1$n.lvl" ] || ours "$L/$1$n.lvl"; then echo "$n"; return; fi
	done
	echo "none"
}

if [ -n "$UNINSTALL" ]; then
	for p in custom_gc_ user_script_; do
		for n in $(seq 20 -1 11); do # (top down: the mod's extra copies don't hold each other)
			f="$L/$p$n.lvl"
			[ -e "$f" ] && ours "$f" || continue
			if [ -e "$L/$p$((n + 1)).lvl" ]; then
				# (removing it would hide the mods after it from the 1.3 patch;
				# without the data files the loader does nothing)
				echo "kept   $p$n.lvl (another mod uses $p$((n + 1)).lvl; it does nothing now)"
			else
				rm -f "$f"; echo "removed $p$n.lvl"
			fi
		done
	done
	rm -f "$L/modern_shell_ui.lvl" "$L/modern_shell_ui_ingame.lvl" "$L"/modern_shell_ui_hud*.lvl && echo "removed modern_shell_ui*.lvl"
	if [ -e "$G/dinput8.dll" ] && ours "$G/dinput8.dll"; then
		rm -f "$G/dinput8.dll"; echo "removed dinput8.dll"
	fi
	rm -f "$LIST"
	echo "Done. (Your settings are kept in Modern_Shell_UI.cfg; delete it too if you like.)"
	exit 0
fi

for f in modern_shell_ui.lvl modern_shell_ui_ingame.lvl modern_shell_ui_hud100.lvl modern_shell_ui_hud70_nobg.lvl; do
	[ -s "$SRC/$f" ] || { echo "!! $SRC/$f is missing"; exit 1; }
done
for p in custom_gc_10 user_script_10; do
	[ -e "$L/$p.lvl" ] || echo "!! warning: no $p.lvl: the unofficial 1.3 patch doesn't seem to be installed. The mod needs it."
done

GC=$(pick custom_gc_); US=$(pick user_script_)
if [ "$GC" = none ] || [ "$US" = none ]; then
	echo "!! custom_gc / user_script 11-20 are all taken; can't install"
	exit 1
fi
cp "$SRC/modern_shell_ui.lvl" "$SRC/modern_shell_ui_ingame.lvl" "$SRC"/modern_shell_ui_hud*.lvl "$L/"
cp "$SRC/slots/custom_gc_$GC.lvl" "$SRC/slots/user_script_$US.lvl" "$L/"
echo "installed modern_shell_ui.lvl, modern_shell_ui_ingame.lvl"
echo "installed custom_gc_$GC.lvl (main menus), user_script_$US.lvl (in game)"
printf 'custom_gc_%s\r\nuser_script_%s\r\n' "$GC" "$US" > "$LIST.new"
# Older versions put the whole mod in the slot file; any other copy of the mod
# in a slot becomes a loader too (it then does nothing: one loader is enough).
for p in custom_gc_ user_script_; do
	for n in $(seq 11 20); do
		f="$L/$p$n.lvl"
		if [ -e "$f" ] && ours "$f" && ! cmp -s "$f" "$SRC/slots/$p$n.lvl"; then
			cp "$SRC/slots/$p$n.lvl" "$f"; echo "updated $p$n.lvl (older copy of the mod)"
		fi
	done
done

if [ -s "$SRC/dinput8.dll" ]; then
	if [ -e "$G/dinput8.dll" ] && ! ours "$G/dinput8.dll"; then
		echo "!! another mod's dinput8.dll is installed: left it alone. Modern Shell UI"
		echo "   works, but can't save its settings."
	else
		cp "$SRC/dinput8.dll" "$G/"; echo "installed dinput8.dll (settings saving)"
		printf 'dinput8\r\n' >> "$LIST.new"
	fi
fi
mv -f "$LIST.new" "$LIST"
echo "Done. Uninstall: bash install.sh --uninstall \"$G\""
