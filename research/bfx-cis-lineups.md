# Plan: CIS lineups for each BFX map

December 19, 2026. The lineups below are read from BFX 2.2's 18 Clone Wars Conquest missions (`SIDE\BFX` files and each
mission's team setup). It extends step D of `bfx-cis-overhaul-plan.md`.

**Built in `bfx_cis_plus` 1.0, split more evenly in 1.1, and in 1.2 made a patch of BFX's own missions (below). "How a lineup works" and the tables of BFX's maps are still right; the proposals and the sound-bank rule are history.** What was decided:

- **The BX droids are special: only named maps have them.** The list is in `missions` in `BfxCisPlus.hx`, and in the mod's README. The
  BX Commando (Shadow Droid's row) is on 7 of BFX's maps and 12 addon maps, the BX Captain (MagnaGuard's row) on 8 and 7.
- **The Shadow Droid keeps 6 of BFX's maps** (Death Star, Felucia, Geonosis, Jabba's Palace, Kashyyyk, Naboo) and 20 addon maps. 1.0 left it 2 and 25. It
  went back where the clones bring their own Shadow Trooper (Death Star, Jabba's Palace) and where there is cover.
- **Nine rows stay nine.** No BFX mission has more, so nothing adds a tenth; a swap takes a row that is there.
- **The Droid Marine takes the Super Battle Droid's slot** on Hoth, Mygeeto and Polis Massa, instead of being a second heavy.
- **Version 1.2: no map is guessed any more.** 1.0 and 1.1 told the map by its sound bank and then by its loading screen, and both were wrong in the game: an addon
  map borrows a bank (Alderaan took Mygeeto's, and got BX droids it should not have), and the loading screen is read before the match's script starts, so it was never seen.
  Now the build changes BFX's own 12 missions (`mission.lvl` of the BFX addon, a copy with their compiled scripts patched; BFX's other 70 scripts and everything else are byte for byte
  as they were, and the installer keeps the original in `GameData/mod_backups`). Each mission knows its map. The addons that have BX droids (BFX for Dark Times, Conversion Lite) pick them in
  their own code, `BfxArmies.droids({bxCommando: true})`, which uses them only if BFX CIS Plus has set the global `BFX_CIS_PLUS` in the match (and only after finding its file), and keeps the old droids when it has not.
- **Reading a class late works** (seen in the game with the BX units; the Droid Marine on Hoth, Mygeeto and Polis Massa only in the simulator).

## How a lineup works

- Each mission names the soldiers of both teams itself. **Six slots** are set up first (Trooper, Heavy, Engineer, Sniper,
  Assault, Special), then **three more rows** are added (a recon-type row, an elite row, the commander), then one hero.
  Both sides have nine rows. Nothing is shared between maps: a mission that does not name a class does not load it, and
  naming a class that is not loaded crashes the game.
- **The clones change their look per map.** Seven looks: plain Phase I clones, 501st Legion, 212th Attack Battalion, 327th Star
  Corps, 41st Elite Corps, Coruscant Guard (shock troopers) and Galactic Marines. Most are whole sets of renamed classes
  with their own model and skin; the row of recon-type clones changes too (ARC Trooper, BARC Trooper, Shadow Trooper, Covert
  Ops Trooper, Clone Assassin).
- **The droids hardly change.** Only three things vary, and BFX already does them by hand:
  - the special row: Droideka (10 maps), Aerial Droid (7), Trandoshan Mercenary (Kashyyyk);
  - the sniper: Assassin Droid, or Neimoidian Sniper on the Death Star and Mustafar;
  - the recon row: Shadow Droid, or IG Recon Droid on Dagobah, Endor, Kamino, Mos Eisley and Yavin 4.
- **A droid map skin is a texture, not a class.** On Coruscant, Hoth, Kashyyyk, Mustafar, Polis Massa, Tantive IV and Utapau
  the mission loads a jungle-camouflage droid texture over the normal one, and on Geonosis a desert one. That is why those
  droids look different while the class names are the same.
- Hoth's engineer slot is a Pilot Droid, an odd leftover (the weakest class there is, and the clones have a full engineer).

## Today, map by map

| Map | Clones' look | Clones' extra rows | CIS special | CIS sniper | CIS recon row | CIS skin | Heroes (Rep / CIS) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Coruscant | 501st Legion | Clone Assassin, Republic Commando, Commander | Droideka | Assassin Droid | Shadow Droid | jungle | Cin Drallig / Count Dooku |
| Dagobah | 41st Elite Corps | BARC Trooper, Republic Commando, Commander | Aerial Droid | Assassin Droid | IG Recon Droid | none | Luminara Unduli / Zam Wessell |
| Death Star | Coruscant Guard | Shadow Trooper, Republic Commando, Commander | Droideka | **Neimoidian Sniper** | Shadow Droid | none | Plo Koon / Durge |
| Endor | 327th Star Corps | BARC Trooper, Republic Commando, Commander | Aerial Droid | Assassin Droid | IG Recon Droid | none | Aayla Secura / Jango Fett |
| Felucia | 327th Star Corps | BARC Trooper, Republic Commando, Commander | Aerial Droid | Assassin Droid | Shadow Droid | none | Aayla Secura / Asajj Ventress |
| Geonosis | Phase I clones | ARC Trooper, Republic Commando, Commander | Droideka | Assassin Droid | Shadow Droid | **desert** | Mace Windu / Count Dooku |
| Hoth | Galactic Marines | BARC Trooper, Republic Commando, Marine Commander | Droideka | Assassin Droid | Shadow Droid | jungle | Ki-Adi-Mundi / Count Dooku |
| Kamino | Phase I clones with ARC heavies | ARC Trooper, ARC Heavy Gunner, ARC Captain | Droideka | Assassin Droid | IG Recon Droid | none | Obi-Wan Kenobi / Jango Fett |
| Kashyyyk | 41st Elite Corps | BARC Trooper, Republic Commando, Commander | **Trandoshan Mercenary** | Assassin Droid | Shadow Droid | jungle | Yoda / General Grievous |
| Mustafar | Coruscant Guard | Shadow Trooper, Republic Commando, Commander | Droideka | Neimoidian Sniper | Shadow Droid | jungle | Anakin Skywalker / Darth Maul |
| Mygeeto | Galactic Marines | Covert Ops Trooper, Republic Commando, Marine Commander | Droideka | Assassin Droid | Shadow Droid | none | Ki-Adi-Mundi / Asajj Ventress |
| Naboo | Phase I clones | ARC Trooper, Republic Commando, Commander | Droideka | Assassin Droid | Shadow Droid | none | Shaak Ti / Durge |
| Polis Massa | Galactic Marines | Clone Assassin, Republic Commando, Marine Commander | Aerial Droid | Assassin Droid | Shadow Droid | jungle | Plo Koon / Darth Maul |
| Tantive IV | 501st Legion | Shadow Trooper, Republic Commando, Commander | Aerial Droid | Assassin Droid | Shadow Droid | jungle | Shaak Ti / Durge |
| Mos Eisley | 212th Attack Battalion | Covert Ops Trooper, Republic Commando, 212th Commander | Droideka | Assassin Droid | IG Recon Droid | none | Anakin Skywalker / Darth Maul |
| Jabba's Palace | 212th Attack Battalion | Shadow Trooper, Republic Commando, 212th Commander | Droideka | Assassin Droid | Shadow Droid | none | Mace Windu / Darth Maul |
| Utapau | 212th Attack Battalion | Shadow Trooper, Republic Commando, 212th Commander | Aerial Droid | Assassin Droid | Shadow Droid | jungle | Obi-Wan / General Grievous |
| Yavin 4 | Phase I clones | ARC Trooper, Republic Commando, Commander | Aerial Droid | Assassin Droid | IG Recon Droid | none | Anakin Skywalker / Asajj Ventress |

The other rows are the same on every map: Battle Droid, Assault Droid, Engineer Droid, Super Battle Droid, MagnaGuard, Commander Droid.
Everything above is from the Conquest files.
The clones' commando is always the same Republic Commando, 800 health and a 400 shield.

**Our own addons** (Conversion Lite, BFX for Dark Times II) set their lineups from `BfxArmies.droids({hero, special, sniper, spy,
jungle})`: the same three choices, so they can follow whatever this plan decides with one function.

## Precedent: the other armies already swap rows

From BFX's 18 Civil War Conquest missions (the same three extra rows as the droids and clones):

| Army | Recon-type row | Elite row | Commander |
| --- | --- | --- | --- |
| Clones | **5 kinds**: ARC Trooper, BARC Trooper, Shadow Trooper, Covert Ops Trooper, Clone Assassin | always Republic Commando | always the same |
| Rebels | Bothan Spy (11 maps) **or** Twi'lek Spy (7) | **SpecForce Commando (9 maps) or Wookiee Warrior (9)**, split evenly | always Rebel Commander |
| Empire | **4 kinds**: Shadow Stormtrooper (9), Novatrooper (6), Royal Guard (2), Recon Trooper (1) | always Storm Commando | always Imperial Commander |
| **CIS** | Shadow Droid (13) or IG Recon Droid (5) | **always MagnaGuard** | always Commander Droid |

So BFX's author already rotates **one** of the two special rows for every army, and the Rebels rotate the elite row itself, half and
half, between two unlike units. The droids are the only army whose elite never changes. An "or" for the CIS elite (MagnaGuard
or BX Captain) is exactly what the Rebels have, and a second class in the recon row (Shadow Droid or BX Commando) is what the
Empire and clones have. Both fit the existing shape and need no new rule.

## What the clones have that the droids do not

| Clone row | Droid answer today | Gap |
| --- | --- | --- |
| Clone Trooper | Battle Droid | weaker body, same gun |
| Heavy Trooper | Assault Droid | 350 against 550 health |
| Engineer | Engineer Droid | 350 against 520 |
| Sniper (650 a shot) | Assassin Droid (450 a burst) | cannot one-shot |
| Assault Trooper | Super Battle Droid | fine |
| Jet Trooper (jumps, arc caster, haywire) | Droideka or Aerial Droid | Aerial Droid is a plain shotgun droid |
| ARC, BARC, Shadow, Covert Ops, Assassin: a **different recon-type on every map** | Shadow Droid or IG Recon, **the same one everywhere** | no variety, and a stealth droid with 350 health |
| Republic Commando (800 + 400 shield, three guns) | MagnaGuard | roughly equal |
| Commander (halves damage taken) | Commander Droid (350) | dies before its buff matters |
| Seven looks across the maps | one droid look, a jungle skin and a desert skin | little visual variety |

## Proposed lineup rules

Keep the nine-row shape and the BFX author's own special/sniper/recon choices, then give each row a clone counterpart:

1. **Sniper:** every map gets the real sniper (step B). Neimoidian Sniper stays where it is (Death Star, Mustafar) with the
   same rifle, so two versions exist.
2. **Special row:** Droideka stays on its ten maps. Aerial Droid (7 maps) gets a jump, and the Trandoshan Mercenary
   stays on Kashyyyk. The Droid Marine, which no map uses, goes in as a second heavy on the **Galactic Marine maps** (Hoth,
   Mygeeto, Polis Massa) because the clones bring an extra heavy there.
3. **Recon row:** the Shadow Droid is replaced by the **BX Commando Droid** (new) on the maps where the clones' recon row is a
   commando-style class (BARC, ARC, Clone Assassin, Covert Ops): everywhere except the Phase I maps, where the BX does not
   fit the story (see 5). IG Recon Droid stays where BFX put it.
4. **Elite row:** the clones' elite row is **always the Republic Commando** (17 maps with one skin, 7 with an alternate skin; the same
   class, 800 health and three guns), so the droid elite row is the free place for variety. MagnaGuard (1,200 health, fast, melee)
   stays the default. A **BX Captain** (vibroblade and rifle, ranged and nimble) takes its place on some maps, as the Rebels do with
   SpecForce Commando or Wookiee Warrior. An even split, as the Rebels have, is a fair target; start with Kamino and Utapau and widen it if it plays well. The Clone Assassin
   (1,200 health, jump 3.5, dual vibroblades) is the clones' only other elite-sized unit, in the recon row on Coruscant and Polis
   Massa.
5. **Phase I maps** (Geonosis, Kamino, Naboo, Yavin 4) keep the old droid army: no BX units, plain Droideka or Aerial Droid.
   It is the stat pass and the new sniper only.
6. **Hoth's Pilot Droid** engineer becomes an Engineer Droid, like everywhere else.
7. **Skins:** the existing jungle and desert droid skins stay. A BX skin per map is not planned; it has its own texture.

| Map | Special | Sniper | Recon row | Elite row |
| --- | --- | --- | --- | --- |
| Coruscant, Death Star, Mustafar, Tantive IV, Jabba's Palace, Mos Eisley | as today | new rifle | BX Commando | MagnaGuard |
| Dagobah, Endor, Felucia | Aerial Droid (jump) | new rifle | BX Commando | MagnaGuard |
| Hoth, Mygeeto, Polis Massa | Droideka, plus Droid Marine as a second heavy | new rifle | BX Commando | MagnaGuard |
| Kashyyyk | Trandoshan Mercenary | new rifle | BX Commando | MagnaGuard |
| Utapau | Aerial Droid | new rifle | BX Commando | BX Captain |
| Kamino | Droideka | new rifle | IG Recon Droid | BX Captain |
| Geonosis, Naboo, Yavin 4 | as today | new rifle | as today | MagnaGuard |

The map list in the first column is a first guess for you to move around; the rule is what matters.

## How to do it, in three steps

Which tier each rule needs:

| Tier | Change | What it needs |
| --- | --- | --- |
| 1. Numbers | the stat pass, the new sniper rifle, Aerial Droid's jump | works today (`ScriptMod.unit`, `gun`) |
| 2. Existing droids in new rows | Droid Marine on three maps, Pilot to Engineer on Hoth, Aerial Droid on more maps | a hook on `SetupTeams` and `AddUnitClass`, and loading the class first |
| 3. New droids | BX Commando and Captain | tier 2, plus the unit writer and the Redux assets (`bfx-cis-overhaul-plan.md`) |

How a script would know the map:

- The match's own files tell it: which clones it read (`Match.wasReadNamed`) and which world file (`GEO\geo1.lvl`, `KAS\kas2.lvl`).
  The world file is the best key. Each BFX mission reads exactly one.
- **A class has to be read before a row uses it.** A swap must call `ReadDataFile("SIDE\\BFX\\cis.lvl", "<class>")` first. The mission
  has already read the rest of the file, so a second read for more classes should be fine, but this has not been tried.
- The hook on `SetupTeams` can change the **names** in the six slots (Sniper, Special) before the game sees them. The three
  extra rows are separate calls, so the hook on `AddUnitClass` can swap their class as it goes by.
- For Conversion Lite and BFX for Dark Times II, change `BfxArmies.droids` once (a lineup option for each map) and the addons follow.

## Our own maps (Conversion Lite and BFX for Dark Times II)

About 32 Clone Wars missions in `conversion_lite` (21 maps) and `dt_bfx_addon` (12 maps). They build their armies in Haxe with
`BfxArmies`, using the same clone looks as the BFX maps:

| Clone look | Maps |
| --- | --- |
| 212th Attack Battalion (8) | Naboo Plains, Bespin Cloud City, Haruun Kal, Naboo Prototype, Raxus Prime (both addons), Tatooine Dune Sea, Nar Shaddaa, Tibrin |
| Galactic Marines (8) | Bespin Platforms, Endar Spire, Ord Ibanna, Rhen Var Harbor, Rhen Var Citadel, Fest, Balmorra, Mon Calamari |
| 41st Elite Corps (5) | Kashyyyk Docks, Kashyyyk Islands, Yavin 4 Arena, Taris, Kashyyyk (Dark Times) |
| 327th Star Corps (3) | Alderaan, Methlyn, Imdaar |
| 501st Legion (3) | Naboo Theed, Kamino Tipoca City, Korriban |
| Coruscant Guard (3) | Concord Dawn, Rattatak, Sullust |
| Phase I clones (2) | Geonosis Spire, Dantooine |

The droids come from `BfxArmies.droids({hero, special, sniper, spy, jungle})`, so a map already chooses its special, its sniper, its
recon-row droid and a jungle skin; the elite row is **fixed to MagnaGuard** (the Rebels' version has an `elite` option, the droids' does not).
Dark Times maps use Aerial Droid and IG Recon Droid on a few.

What changes for them:

- **The numbers apply by themselves.** The droideka, stat pass and sniper rifle are `ScriptMod` changes keyed to the class, not to
  the map, so they take effect on any map that reads BFX's droids. The droideka mod already does (its README: "any map where a BFX CIS
  army has it").
- **Lineups are easier here than on BFX's own maps.** Our missions are ours: no hook on `SetupTeams` and no late class read. A
  droid army only needs `droids({elite: cis_inf_bx_captain, spy: cis_inf_bx_commando})`, with the new classes loaded in `load`.
  This removes the biggest unknown of tier 2, so **these maps are the place to try new droid classes first**.
- **Each map's choice is a line in `ConversionLite.hx` or `DarkTimesAddon.hx`.** The same rule as above applies: Phase I maps
  (Geonosis Spire, Dantooine) keep the old army; elsewhere split the elite row between MagnaGuard and BX Captain, and put the
  BX Commando in the recon row. `BfxArmies.droids` gets an `elite` option like the Rebels have.
- **Where the new classes live.** The BX units' model, skins and animations go in a side file of their own (`bfx_cis_plus_bx.lvl`,
  built by the `bfx_cis_plus` project). An addon's mission reads it only if the file exists (`ScriptCB_IsFileExist`), and falls
  back to MagnaGuard and Shadow Droid if it does not, the way each mission's `needs()` already guards against missing addons.
- **Two places to keep in step.** Lineups on BFX's own maps (via the hook) and on ours (via `BfxArmies`) should use one table
  of rules, so the same rule applies. A list of class names per map kept in one Haxe file used by both is enough.

## Unknown, and risks, as seen before building

- **Does a second class read work late?** If it crashes, tier 2 is replaced by the plan of a mod that re-ships the mission
  scripts, which is much more work (37 missions).
- **Spawn rows:** both teams have nine. A tenth CIS row (BX Captain beside MagnaGuard) may not fit on the spawn screen.
- **Memory:** every extra class adds a model, textures and animations. The mission's memory pool sizes may need raising.
- **Heroes and the other modes** (heroes assault, capture the flag) use the same classes on the same maps. Not checked
  beyond the Conquest files.
- **Lore:** the Phase I rule keeps the BX out of Geonosis, Kamino, Naboo and Yavin 4. That is a taste choice, not a game rule.
- **Online:** everyone needs the same version.
