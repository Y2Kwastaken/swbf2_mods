#!/usr/bin/env bash
# @TITLE@ installer (Linux / Steam Deck; Install.bat does the same on Windows).
#   bash install.sh "/path/to/Star Wars Battlefront II Classic/GameData"
#   bash install.sh --uninstall "/path/to/.../GameData"
# The 1.3 patch loads user_script_11.lvl, 12, ... in order and stops at the first missing number,
# so the loader goes in the first free one (or where it already is).
set -euo pipefail
FILES=(@FILES_SH@)
# Addons whose mission.lvl this mod replaces. The original is put in GameData/mod_backups (not in addon/: the game would load
# a copy there too), and only a file that is the one the mod was made for is ever replaced.
PATCHES="@PATCHES_SH@"

UNINSTALL=
if [ "${1:-}" = "--uninstall" ]; then UNINSTALL=1; shift; fi
G="${1:-}"; SRC="$(cd "$(dirname "$0")" && pwd)/files"; L="$G/data/_lvl_pc"
if [ -z "$G" ] || [ ! -d "$L" ]; then
	echo "Usage: bash install.sh [--uninstall] \"<game folder>/GameData\""
	echo "(the folder that holds BattlefrontII.exe)"
	exit 1
fi
if pgrep -f '[G]ameData.BattlefrontII' >/dev/null; then echo "!! Close the game first."; exit 1; fi
ours() { grep -qa -e @VAR@ "$1"; }
sha() { sha256sum "$1" | cut -d' ' -f1; }
mission() { find "$G/addon" -ipath "*/addon/$1/data/_lvl_pc/mission.lvl" -print -quit 2>/dev/null; }
BK="$G/mod_backups"

if [ -n "$UNINSTALL" ]; then
	for n in $(seq 20 -1 11); do
		f="$L/user_script_$n.lvl"
		[ -e "$f" ] && ours "$f" || continue
		if [ -e "$L/user_script_$((n + 1)).lvl" ]; then
			echo "kept    user_script_$n.lvl (another mod uses the next number; it does nothing now)"
		else
			rm -f "$f"; echo "removed user_script_$n.lvl"
		fi
	done
	for f in "${FILES[@]}"; do rm -f "$L/$f"; done
	for P in $PATCHES; do
		M="$(mission "$P")"
		if [ -n "$M" ] && [ -e "$BK/${P}_mission.lvl" ]; then
			cp "$BK/${P}_mission.lvl" "$M" && rm -f "$BK/${P}_mission.lvl" && echo "put back the original mission.lvl of $P"
		else echo "!! no copy of the original mission.lvl of $P: it stays as it is. Reinstall $P to get it back."; fi
	done
	rmdir "$BK" 2>/dev/null || true
	echo "Removed @TITLE@."
	exit 0
fi

for f in "${FILES[@]}"; do [ -s "$SRC/$f" ] || { echo "!! $SRC/$f is missing: unzip the whole folder first"; exit 1; }; done
[ -e "$L/user_script_10.lvl" ] || { echo "!! The unofficial 1.3 patch is not installed. The mod needs it."; exit 1; }
for f in @NEEDS_SH@; do [ -n "$(find "$L" -ipath "*/_lvl_pc/$f" -print -quit)" ] || { echo "!! $L/$f is missing. The mod needs what it is from (see README.txt)."; exit 1; }; done
for P in $PATCHES; do
	M="$(mission "$P")"; D="$SRC/patches/$P"
	[ -n "$M" ] || { echo "!! The addon $P is not installed. The mod needs it (see README.txt)."; exit 1; }
	[ -s "$D/mission.lvl" ] || { echo "!! $D/mission.lvl is missing: unzip the whole folder first"; exit 1; }
	CUR="$(sha "$M")"
	if [ "$CUR" != "$(cat "$D/original.sha256")" ] && [ ! -e "$BK/${P}_mission.lvl" ] && [ "$CUR" != "$(cat "$D/patched.sha256")" ]; then
		echo "!! The missions of $P are not the version this mod was made for (see README.txt). Nothing was installed."; exit 1
	fi
done
SLOT=
for n in $(seq 11 20); do
	if [ ! -e "$L/user_script_$n.lvl" ] || ours "$L/user_script_$n.lvl"; then SLOT=$n; break; fi
done
[ -n "$SLOT" ] || { echo "!! user_script 11 to 20 are all taken"; exit 1; }
for f in "${FILES[@]}"; do cp "$SRC/$f" "$L/"; done
cp "$SRC/slots/user_script_$SLOT.lvl" "$L/"
for P in $PATCHES; do
	M="$(mission "$P")"; D="$SRC/patches/$P"
	if [ "$(sha "$M")" = "$(cat "$D/original.sha256")" ] && [ ! -e "$BK/${P}_mission.lvl" ]; then mkdir -p "$BK"; cp "$M" "$BK/${P}_mission.lvl"; fi
	cp "$D/mission.lvl" "$M"; echo "Patched the missions of $P (the original is in $BK)."
done
echo "Installed @TITLE@ (loader: user_script_$SLOT.lvl)."
