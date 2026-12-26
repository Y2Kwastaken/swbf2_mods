Death Watch
===========

Death Watch against the Republic on nine maps from its story. Conquest, Instant Action or online.

The era Death Watch is on these maps, and this is who they fight there. The game's own maps have it next to their other eras; the rest are
new in the map list, in blue.
 The game's own:
  Mustafar                        212th, Obi-Wan
  Jabba's Palace                  212th, Mace Windu; Jabba's guards shoot at everyone
  Coruscant (the Jedi Temple)     501st, Cin Drallig; Death Watch attacks
 New:
  Mandalore: Piazza               212th, Obi-Wan
  Coruscant: Streets              shock troopers, Anakin
  Nal Hutta: Slums                327th, Aayla Secura
  Galidraan: Snowcapped Forest    Galactic Marines, Plo Koon
  Death Watch Bunker              41st, a base under a forest (its own map, not the game's Endor)
  Carlac                          Galactic Marines, Ki-Adi-Mundi (Rhen Var: Citadel, only in the list with Conversion Lite installed)

Death Watch, nine classes and a hero:
  Trooper      rifle, pistol, 3 grenades, melee
  Heavy        5 heavy rockets, pistol, flamethrower, 2 grenades
  Engineer     rifle, repair tool, 2 supply packs, a boost for damage and one for defense (everyone near, 20 seconds)
  Sniper       sniper rifle, pistol, 3 poison darts, 2 mines
  Captain      heavy rifle, rocket launcher, 3 grenades, flamethrower                                         8 points
  Nite Owl     two pistols, 2 grenades, 3 poison darts, and a jetpack that really flies                      12 points
  Saboteur     rifle, silenced pistol (525 a shot, overheats after two), cloak, 2 detpacks, a time bomb       16 points
  Commando     800 health and a shield: heavy rifle, pistol, 3 wrist rockets, 3 poison darts,
               flamethrower                                                                                  20 points
  Bo-Katan     two strong pistols, 3 grenades, flamethrower, the damage boost, flies (only one)              24 points
  Pre Vizsla   the hero: darksaber, 3 wrist rockets, 6 seconds of flame. A little slower than a Jedi on foot, but his jetpack throws him up
               and drops him right away, ready again when he lands. The saber swings in the air
Nite Owl and Bo-Katan fly in short, strong boosts. Whoever does not fly leaps with the jetpack: two leaps, then about 7 seconds for each new one.

The Republic: Battlefront Extreme's clones and Jedi, as BFX has them.

Needs the unofficial 1.3 patch and Battlefront Extreme 2.2; Carlac also needs Conversion Lite. The maps come with it.

Online, everyone in the match needs it.

Maps: Mandalore: Piazza by TK432, Galidraan: Snowcapped Forest by bobfinkl, Nal Hutta: Slums by EraOfDesann, Coruscant: Streets by Rends,
Death Watch Bunker by AQT.

DEVELOPMENT

Not in the Battlefront Plus Pack. Build: go-task deathwatch, deathwatch:check, deathwatch:install, deathwatch:zip.

assets has only sources, the build makes the game's files from them:
  assets/dw         the units (SIDE/dw.lvl): odf (health, guns, damage, points: plain text), textures (.png), models and animations (.msh),
                    effects (.fx) and combos (the darksaber's moves)
  assets/logo       the logo as a model, for the command posts and the spawn screen; assets/menu has it as a picture
  assets/icons      the weapons' icons at the bottom left, under names that the game's HUD knows (HUDTag)
  assets/sound      the darksaber's sounds and the voice lines: .wav, and which one is played when (dwt_unit.snd)
  assets/plaza, assets/streets, assets/galidraan, assets/nal_hutta   how these maps get their textures and light (bf2/internal/bake)
  assets/dw.json    how assets/dw was once taken out of a finished file (bf2 lift)

Five maps are other people's finished files, so they are not in git. The build takes from them what is needed (the Conquest layer):
  mods/MandalorePiazza/MNF/MNF.lvl, and the unpacked downloads mods/Galidraan-Snowcapped-Forest, mods/NalHuttaSlums, mods/rends_coruscantstreets2,
  mods/DeathWatchBunker
The others are read where they are, in the game (src/StockMaps.hx) and in Conversion Lite (src/Carlac.hx).

How the numbers were chosen, and how the bots' matches went: research/death-watch.md. The Saboteur's cloak and bombs and the Engineer's supply packs
are BFX's own classes, out of the Republic's side file (Death Watch reads the clone that has them itself: the 501st has none). Names that BFX has too must not be used for our own: the first one read stays.

Death Watch has the place of the CIS in the game's eyes; only on this addon's maps the text "CIS" reads "Death Watch". Another map is one more
entry in src/OtherMaps.hx and one more add in src/DeathWatch.hx.
