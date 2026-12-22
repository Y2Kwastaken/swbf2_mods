Conversion Lite
===============

21 land maps from the Star Wars Battlefront Conversion Pack, Conquest only, with the
game's own units and vehicles. Every map also gets the two Battlefront Extreme eras.

Maps by the Conversion Pack team:
https://www.moddb.com/mods/star-wars-battlefront-conversion-pack

Green in the map list, from the first Battlefront:
  Bespin: Cloud City, Bespin: Platforms, Geonosis: Spire, Kamino: Tipoca City,
  Kashyyyk: Docks, Kashyyyk: Islands, Naboo: Plains, Naboo: Theed,
  Rhen Var: Citadel, Rhen Var: Harbor, Tatooine: Dune Sea, Yavin 4: Arena

Light blue, new in the Conversion Pack:
  Alderaan, Concord Dawn, Endar Spire, Haruun Kal, Methlyn, Naboo: Prototype,
  Ord Ibanna, Rattatak, Raxus Prime

Needs the unofficial 1.3 patch, and Battlefront Extreme 2.2 for the BFX eras.
The Conversion Pack itself is not needed.

Install: use its own zip or the Battlefront Plus Pack.
Uninstall: with the installer you used.

With BFX CIS Plus, the droids are painted for the snow, jungle and Geonosis maps.

Online, everyone in the match needs it.

Concord Dawn has no stock Clone Wars, and Geonosis: Spire no stock Civil War.

Vehicles: the Conversion Pack's maps came with one vehicle per spot for both sides. Here each side gets its own kind on every spot (on
Concord Dawn, Civil War: rebels get snowspeeders, combat speeders and X-wings; the Empire speeder bikes, hover tanks, TIE fighters and the AT-ATs).

DEVELOPMENT

The lists of vehicles per map are in src/ConversionLite.hx; a long list goes in a function of Rides.hx, because the Mod Tools'
compiler allows only 100 local variables in one function. Build: go-task cvl, cvl:check, cvl:install, cvl:zip. The maps come from
mods/ConversionPack/app (not in git).
