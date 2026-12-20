BFX CIS Plus
============

The Separatists of Battlefront Extreme, on a level with the Republic, with two new droids. No file of the game or of BFX is
changed. Needs the unofficial 1.3 patch and Battlefront Extreme 2.2 (Clone Wars era of BFX). In an online match everyone needs
the same version.

WHAT CHANGES

  Droids          health 350 -> 450 (Battle, Engineer, Pilot, Assassin and Aerial Droid; Neimoidian Sniper
                  370 -> 450), Assault Droid 500, Commander Droid 600. Battle droids strafe at 6.5 and jump 1.2
  Battle Droid    E-5 100/80 -> 110/88: a clone (520) falls in 5 hits, not 6
  Snipers         the E-5s is a sniper rifle like the other armies': 650 damage, 8 shots, 16x zoom
  Shadow Droid,   500 health, jump 1.38, and a silenced pistol for the old one: 525 damage with no visible bolt, 0.8 s between
  IG Recon Droid  shots, overheats quickly. The clones' stealth troopers had one like it, the droids did not
  Aerial Droid    jumps 4.0 off the ground (0.7), besides its jetpack
  Droid Marine    a faster Super Battle Droid (speed 5.5 -> 6.5), 8 points
  Droideka        gun: spread 1.75 -> 0.6, damage 220/195 -> 130/110, heat and cooling as in the stock game, moves at 50% while firing
                  shield: 2,000 -> 3,000, recharges 200 a second while off, wears down 50 a second while up

  New units (they take a row the mission already has; no map gets more than its nine)
  BX Commando     600 health, jumps 2.2, 16 points, close to middle range: burst rifle (3 shots of 140, 90 past 100 m, 24 shots, 6x zoom),
                  a faster knife (hits after 0.3 s, not 0.5; same damage, less energy), RG-4D pistol, thermal detonators
  BX Captain      800 health and a 400 shield (as the Republic Commando), speed 9, jumps 2.2, 20 points: E-5 (130/110), vibrosword
                  (300 a swing, 400 for the last and the jump), thermal detonators, the MagnaGuard's poison

  Who is where (C: BX Commando for the Shadow Droid, K: BX Captain for the MagnaGuard)
  Coruscant, Death Star, Tantive IV, Jabba's Palace, Utapau     C and K
  Felucia, Kashyyyk, Mustafar                                   C
  Hoth, Mygeeto, Polis Massa                                    C, and the Droid Marine for the Super Battle Droid
                                                                (Hoth also: Engineer Droid for the Pilot Droid)
  Kamino, Mos Eisley, Yavin 4                                   K, and the IG Recon Droid
  Geonosis, Naboo, Dagobah, Endor                               the old army
  Conversion Lite: Bespin Cloud City, Endar Spire               C and K
                   Kashyyyk Docks, Ord Ibanna                   C
                   Kamino Tipoca City, Yavin Arena              K
  BFX for Dark Times: Nar Shaddaa C and K, Corellia C, Balmorra K
  Every other addon map keeps its own army; the changes to droids and guns apply there too.

The BX model, animations, sword and rifle are kinetossimpetus's, from Battlefront Redux by Raigiku.

DEVELOPMENT

One script run in every match by the 1.3 patch (user_script_N.lvl). Why: research/bfx-cis-*.md;
bfx-cis-vs-republic.md has where the two armies stand now. Which maps get the BX droids is one list, `lineups` in src/BfxCisPlus.hx.
The BX units' source files are in assets/bx: models and animations (.msh), textures (.png), the sword's attacks and their damage
(combos/bxsword.combo). The build makes the .lvl from them. assets/make_bx.py lifted them, and running it again overwrites them.

Build and try (in bf2_haxe):
  ./build.py ../bfx_cis_plus --check       compile, make the guns, play simulated matches
  ./build.py ../bfx_cis_plus --install     build, then copy into GameData (close the game first)
  ./build.py ../bfx_cis_plus --dist        build, then zip it for others into dist/ (this file up to DEVELOPMENT, installers, files)
  ./build.py ../bfx_cis_plus --uninstall

Open
  - One crash on Mustafar, 1:45 into a hosted match; cause not found (netfix/NOTES.md).
  - Not confirmed from playing: the burst rifle's pause between bursts, the faster knife, the grenade throw, the addon maps, the Droid Marine.
  - Install.bat was tried under Wine only. Finding its own loader again (update, uninstall) did not work there, since Wine's findstr
    does not read such files; a second loader does nothing.

What to look for
  1. Coruscant as the CIS: the BX Commando Droid where the Shadow Droid was. No T-pose, both guns and the first-person arms show.
  2. Kamino or Utapau: the BX Captain. The rifle first, the sword as the second main weapon. The grenade key throws, reload reloads.
  3. Death Star or Mustafar: the Neimoidian Sniper has the new rifle, and the BX Commando is there.
  4. Hoth: Droid Marine and Engineer Droid in their rows.
  5. If the game closes while loading, a class that is read late is the likely cause: report the map.
  The log (GameData/Vanilla_Plus_Menus_lua.log, with dinput8.dll of Vanilla Plus Menus) says "takes the row of" and "now has".
