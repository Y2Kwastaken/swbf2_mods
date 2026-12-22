BFX CIS Plus
============

The Separatists of Battlefront Extreme, on a level with the Republic, with two new droids. A patch for BFX's Clone Wars era:
it replaces one file of BFX 2.2 (addon/BFX/data/_LVL_PC/mission.lvl), with 17 of its 18 Clone Wars Conquest missions changed
(who is where and in which paint, below) and the rest of its 85 scripts as they were. The installer keeps the original in GameData/mod_backups,
refuses to touch a file that is not BFX 2.2's, and the uninstaller puts the original back. Needs the unofficial 1.3 patch and
Battlefront Extreme 2.2. In an online match everyone needs the same version.

Other mods can use its droids when it is there: BFX for Dark Times and Conversion Lite do, on the maps below, and keep the old
droids when it is not. If you reinstall or update BFX, install this again after it.

WHAT CHANGES

  Droids          health 350 -> 450 (Battle, Engineer, Pilot, Assassin and Aerial Droid; Neimoidian Sniper
                  370 -> 450), Assault Droid 500, Commander Droid 600. Battle droids strafe at 6.5 and jump 1.2
  Battle Droid    E-5 100/80 -> 110/88: a clone (520) falls in 5 hits, not 6
  Snipers         the E-5s is a sniper rifle like the other armies': 650 damage, 8 shots, 16x zoom
  Shadow Droid,   500 health, jump 1.38, and a silenced pistol for the old one: 525 damage with no visible bolt, 0.8 s between
  IG Recon Droid  shots, overheats quickly. The clones' stealth troopers had one like it, the droids did not
  Aerial Droid    jumps 4.0 off the ground (0.7), besides its jetpack
  Droid Marine    a faster Super Battle Droid (speed 5.5 -> 6.5), 8 points
  Droideka        gun: spread 1.75 -> 0.6, damage 220/195 -> 130/110, fires longer (heat 0.075 -> 0.065), cools faster (0.3 -> 0.5),
                  moves at 50% while firing
                  shield: 2,000 -> 3,000, recharges 200 a second while off, wears down 50 a second while up

  New units (they take a row the mission already has; no map gets more than its nine)
  BX Commando     600 health, jumps 2.2, 16 points, close to middle range: burst rifle (3 shots of 140, 90 past 100 m, 24 shots, 6x zoom),
                  a faster knife (hits after 0.3 s, not 0.5; same damage, less energy), RG-4D pistol, thermal detonators
  BX Captain      800 health and a 400 shield (as the Republic Commando), speed 9, jumps 2.2, 20 points: E-5 (130/110), vibrosword
                  (300 a swing, 400 for the last and the jump), thermal detonators, the MagnaGuard's poison

  Who is where (C: BX Commando for the Shadow Droid, K: BX Captain for the MagnaGuard)
  Coruscant, Tantive IV, Utapau                                 C and K
  Mustafar                                                      C
  Hoth, Mygeeto, Polis Massa                                    C, and the Droid Marine for the Super Battle Droid
                                                                (Hoth also: Engineer Droid for the Pilot Droid)
  Death Star, Jabba's Palace                                    K, and the Shadow Droid
  Kamino, Mos Eisley, Yavin 4                                   K, and the IG Recon Droid
  Felucia, Geonosis, Kashyyyk, Naboo, Dagobah, Endor            the old army
  Conversion Lite: Bespin Cloud City, Endar Spire, Raxus Prime  C and K
                   Bespin Platforms, Concord Dawn, Kashyyyk
                   Docks, Ord Ibanna, Rhen Var Citadel          C
                   Kamino Tipoca City, Yavin Arena              K
  BFX for Dark Times: Nar Shaddaa                               C and K
                      Corellia, Mon Calamari, Sullust           C
                      Balmorra                                  K
  Every other addon map keeps its own army; the changes to droids and guns apply there too.

  Paint: droids in the colors of the map, as the clones have them. Only looks: the same droids, guns and health, and each class keeps the
  color that tells it apart (green Engineer, yellow Commander, orange Aerial Droid)
  Snow      Hoth, Mygeeto                                       white, with a light gray Super Battle Droid or Droid Marine
  Jungle    Dagobah, Endor, Felucia, Kashyyyk, Yavin 4          olive camouflage
  Volcanic  Mustafar                                            charcoal
  Geonosis  Geonosis                                            Engineer and Commander in the red of BFX's Battle Droid there
  With Conversion Lite: snow on both Rhen Var maps, jungle on Haruun Kal, Kashyyyk Docks and Islands and Yavin Arena, Geonosis on the Spire.
  With BFX for Dark Times: snow on Fest and Mon Calamari, jungle on Kashyyyk Treetops and Tibrin, volcanic on Sullust.
  The other maps keep the paint BFX gave them.

The BX model, animations, sword and rifle are kinetossimpetus's, from Battlefront Redux by Raigiku.

DEVELOPMENT

One script run in every match by the 1.3 patch (user_script_N.lvl), and BFX's mission.lvl with 17 missions changed when the mod is built
(`missions` and `paints` in src/BfxCisPlus.hx are the lists of maps; those of the two addons say `paint:` in their own sources). Why, BFX's own numbers and where the two armies stand: research/bfx-cis.md.
The BX units' source files are in assets/bx: models and animations (.msh), textures (.png), the sword's attacks and their damage
(combos/bxsword.combo). The build makes the .lvl from them. They were lifted out of Redux with
assets/bx.json (`bf2 lift`, see bf2/README.md); doing that again overwrites them.
The paints are assets/{snow,jungle,volcanic,geonosis}/textures: BFX's droid skins with the body repainted. Their alpha is the shine: keep it.

Build and try (from the root of the repo):
  go-task cisplus:check       compile, make the guns, play simulated matches
  go-task cisplus:install     build, then copy into GameData (close the game first); cisplus:uninstall takes it out
  go-task cisplus:zip         build, then zip it for others into dist/ (this file up to DEVELOPMENT, installers, files)

Every changed mission was played in the real game by a scripted player, as nearly every class (the lab, 2026-12-22). How these feel is not confirmed by a player yet: the burst
rifle's pause between bursts, the faster knife, the grenade throw, the Droid Marine.

The log (GameData/Vanilla_Plus_Menus_lua.log, with dinput8.dll of Vanilla Plus Menus) says "BFX_CIS_PLUS is set" when the mod has found its file.
