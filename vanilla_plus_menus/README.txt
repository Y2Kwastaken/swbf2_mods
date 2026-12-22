Vanilla Plus Menus
==================

The stock menus of Star Wars Battlefront II (2005) Classic, made to fit a wide screen, with settings for what the map lists show.

Requires: SWBF2 Classic (PC) and the Unofficial v1.3 patch r129 or newer.
Does not work together with Modern Shell UI: installing this takes that out.

For menus that fill the screen, add your screen size to the game's Steam launch options:  /resolution 1920 1080
(With gamescope, put it after %command%.)

Linux / Steam Deck (Proton): dinput8.dll normally loads by itself. If settings are not saved, add this to the Steam launch options:
  WINEDLLOVERRIDES="dinput8=n,b" %command%

THE PACK'S VERSION
  If you have the Battlefront Plus Pack, its version is at the bottom right of the menus. Everyone in an online match should have the same one.

SLOTS
  The 1.3 patch loads custom_gc_11.lvl, custom_gc_12.lvl, ... in order and stops at the first missing number. If you later uninstall a
  mod with a lower number than this one, run the installer again.

ABOUT dinput8.dll
  Menu scripts can't write files. This small DLL reads and writes one file, GameData/Vanilla_Plus_Menus.cfg, reads the pack's version
  from GameData/modpack_manifest.json, and gives the game the HUD you picked. It passes DirectInput on to Windows' own dinput8.dll. Without it the menus work, but settings reset when the game closes
  and the HUD settings do nothing. Its source is in the repository: vanilla_plus_menus/src/dll/vpm_dinput8.c.
