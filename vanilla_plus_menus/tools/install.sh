#!/usr/bin/env bash
# Vanilla Plus Menus installer (Linux / Steam Deck; Install.bat does the same on Windows).
#   bash install.sh "/path/to/Star Wars Battlefront II Classic/GameData"
#   bash install.sh --uninstall "/path/to/.../GameData"
# Picks the custom_gc slot number itself: the unofficial 1.3 patch loads
# number 11, 12, ... in order and stops at the first missing one, so the mod
# goes in the first free number (or where it already is).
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

ours() { grep -qa -e vpm_LoaderSlot -e vpm_SaveSettings "$1"; }

if [ -n "$UNINSTALL" ]; then
	for n in $(seq 20 -1 11); do # (top down: the mod's extra copies don't hold each other)
		f="$L/custom_gc_$n.lvl"
		[ -e "$f" ] && ours "$f" || continue
		if [ -e "$L/custom_gc_$((n + 1)).lvl" ]; then
			# (removing it would hide the mods after it from the 1.3 patch;
			# without the data file the loader does nothing)
			echo "kept    custom_gc_$n.lvl (another mod uses custom_gc_$((n + 1)).lvl; it does nothing now)"
		else
			rm -f "$f"; echo "removed custom_gc_$n.lvl"
		fi
	done
	rm -f "$L/vanilla_plus_menus.lvl" "$L"/vanilla_plus_menus_hud*.lvl && echo "removed vanilla_plus_menus*.lvl"
	if [ -e "$G/dinput8.dll" ] && ours "$G/dinput8.dll"; then
		rm -f "$G/dinput8.dll"; echo "removed dinput8.dll"
	fi
	echo "Done. (Your settings are kept in Vanilla_Plus_Menus.cfg; delete it too if you like.)"
	exit 0
fi

for f in vanilla_plus_menus.lvl vanilla_plus_menus_hud70.lvl slots/custom_gc_11.lvl; do
	[ -s "$SRC/$f" ] || { echo "!! $SRC/$f is missing"; exit 1; }
done
if [ -e "$L/modern_shell_ui.lvl" ]; then
	echo "!! Modern Shell UI is installed. Both change the same menus: uninstall it first"
	echo "   (its install.sh --uninstall). Your saved setups are taken over."
	exit 1
fi
[ -e "$L/custom_gc_10.lvl" ] || echo "!! warning: no custom_gc_10.lvl: the unofficial 1.3 patch doesn't seem to be installed. The mod needs it."

SLOT=
for n in $(seq 11 20); do
	if [ ! -e "$L/custom_gc_$n.lvl" ] || ours "$L/custom_gc_$n.lvl"; then SLOT=$n; break; fi
done
if [ -z "$SLOT" ]; then
	echo "!! custom_gc 11-20 are all taken; can't install"
	exit 1
fi
cp "$SRC/vanilla_plus_menus.lvl" "$SRC"/vanilla_plus_menus_hud*.lvl "$L/"
cp "$SRC/slots/custom_gc_$SLOT.lvl" "$L/"
echo "installed vanilla_plus_menus.lvl, custom_gc_$SLOT.lvl"

if [ -e "$G/dinput8.dll" ] && ! ours "$G/dinput8.dll"; then
	echo "!! another mod's dinput8.dll is installed: left it alone. The menus work, but"
	echo "   can't save their settings, and the HUD settings do nothing."
elif [ -s "$SRC/dinput8.dll" ]; then
	cp "$SRC/dinput8.dll" "$G/"; echo "installed dinput8.dll (settings saving)"
fi

# The first time: the named map setups saved with Modern Shell UI, if any
if [ ! -e "$G/Vanilla_Plus_Menus.cfg" ] && [ -e "$G/Modern_Shell_UI.cfg" ]; then
	if SETUPS=$(tr -d '\r' < "$G/Modern_Shell_UI.cfg" | grep -E '^setup([1-3]|[1-3]_name|_slot)='); then
		printf '# Vanilla Plus Menus settings\n%s\n' "$SETUPS" > "$G/Vanilla_Plus_Menus.cfg"
		echo "took over $(grep -cE '^setup[1-3]=' <<< "$SETUPS") saved setups from Modern Shell UI"
	fi
fi
echo "Done. Uninstall: bash install.sh --uninstall \"$G\""
