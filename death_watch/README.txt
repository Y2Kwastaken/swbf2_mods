Death Watch
===========

Death Watch against the Republic on Mandalore: Piazza. Conquest, Instant Action or online.

In the map list: Mandalore: Piazza (blue), then the era Death Watch.

Death Watch:
  Trooper      rifle, pistol, grenades
  Heavy        rocket launcher, pistol, grenades, flamethrower
  Engineer     rifle, repair tool, two boosts
  Sniper       sniper rifle, pistol, mines, flamethrower
  Captain      rifle, rocket launcher, grenades, flamethrower
  Bo-Katan     two pistols, grenades, wrist rocket (only one on the field)
  Pre Vizsla   the hero: darksaber, grenades, mines

The Republic: the game's clones, with Obi-Wan.

Needs the unofficial 1.3 patch. The map comes with it.

Online, everyone in the match needs it.

Map by TK432.

DEVELOPMENT

Not in the Battlefront Plus Pack. Build: go-task deathwatch, deathwatch:check, deathwatch:install, deathwatch:zip. All it needs is in assets:
  SIDE/dw.lvl       the seven units and their weapons
  sound             the darksaber's sounds and the voice lines, made by source/sound/build.sh from the .wav files there
  MNF/MNF.lvl       the map, with only its Conquest layer
  source            what can be edited: sounds and voices, the blade's model and textures, Pre Vizsla's jetpack texture

Death Watch has the place of the CIS in the game's eyes; only on this map the text "CIS" reads "Death Watch". Another map is one more file like
src/Piazza.hx and one more addMap in src/DeathWatch.hx.
