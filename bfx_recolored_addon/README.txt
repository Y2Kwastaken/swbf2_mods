BFX Recolored  v0.1
===================

Shows 13 converted maps that have Battlefront Extreme eras in green in the
map list, instead of the orange that every addon map gets. Nothing else about
the maps changes.

You need the unofficial 1.3 patch and all 13 maps, each in its own folder in
GameData/addon:

  BCC  Bespin: Cloud City        NBT  Naboo: Theed
  BPF  Bespin: Platforms         RVC  Rhen Var: Citadel
  GNS  Geonosis: Spire           RVH  Rhen Var: Harbor
  KSD  Kashyyyk: Docks           TTD  Tatooine: Dune Sea
  KSI  Kashyyyk: Islands         TTM  Tatooine: Mos Eisley
  KTC  Kamino: Tipoca City       Y4A  Yavin 4: Arena
  NBP  Naboo: Plains

Install:    copy the ZRC folder into GameData/addon.
Uninstall:  delete GameData/addon/ZRC.

If any of the 13 maps is missing, all of them stay orange.

Keep the folder name ZRC. It has to come after the maps in the alphabet, so
that they are already in the list when this addon colors them.

No file of the maps is changed, and none of their files are included. The
addon's text file (core.lvl) does hold copies of text: the game's own and the
names and descriptions of these maps.

To change the color, edit MAP_COLOR in src/BFXRecolored.hx and build it again
with bf2_haxe/build.py.
