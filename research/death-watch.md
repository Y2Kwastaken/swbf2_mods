# Death Watch, measured against Battlefront Extreme

The goal: the depth and strength of BFX's clones, and still Mandalorians. Numbers read from BFX 2.2 (`bf2 show class`), results from matches of bots in the lab.
The values themselves are in `death_watch/assets/dw/odf`.

## What BFX's clones have

Nine classes with four to six tools each, 520 health (Heavy 550, Commander 650, Commando 800 + 400 shield), both heroes 1,500.

| Class | Main gun | Besides |
| --- | --- | --- |
| Rifleman, 520 | DC-15 carbine 100 / 80, 0.166 s | pistol, 4 thermal detonators, melee |
| Heavy, 550 | 4 rockets, blast 1,200 | pistol, 3 crack grenades, detpack |
| Engineer, 520 | carbine | mine, E-Web, 2 supply packs, repair tool |
| Sniper, 520 | 650 a shot | pistol, 2 thermals, recon droid |
| Officer, 520, 8 points | DC-15A 130 / 110, 0.14 s | DC-17, 3 EMP, 3 crack grenades |
| Jet Trooper, 520, 12 points | arc caster 525 | DC-17, 2 EMP, time bomb |
| Shadow Trooper, 520, 16 points | DC-19 | silenced mode 500, cloak, 2 detpacks |
| Commando, 800 + 400, 20 points | DC-17m rifle 130, sniper, anti-armor | 2 sonic grenades, vibroblade |
| Commander, 650, 24 points | DC-15A | 4 pulse grenades, defense boost, recon droids |

BFX's own Mandalorian, the hero Jango Fett: 1,500 health, two WESTAR-34, 2.4 seconds of flame in all (25 damage, 25 times a second), 3 wrist rockets (650),
3 poison darts, one rocket from the backpack.

`WeaponAmmo` is everything there is, not what is left besides the loaded clip: 2 is two rockets.

## What Death Watch got

480 health for the basic soldiers, 40 less than a clone: they have jetpacks. Officer, jet, recon, commando and commander ranks cost the same points as the clones'.

| Class | Main gun | Besides |
| --- | --- | --- |
| Trooper, 480 | rifle 105 / 84, 0.166 s | pistol 55 / 45, 3 grenades (650), melee |
| Heavy, 520 | 5 rockets, blast 1,000 + 500 direct, 4 s each (bots: at soldiers only from 35 to 70 m) | pistol, 3 tanks of flame (3 s each), 2 grenades |
| Engineer, 480 | rifle | repair tool, 2 supply packs, 2 damage boosts, 2 defense boosts |
| Sniper, 450 | 650 a shot | pistol, 3 poison darts (150 + 40 a second for 5 s), 2 mines |
| Captain, 520, 8 points | heavy rifle 130 / 110, 0.14 s | launcher (6 s to recharge), 3 grenades, 2 tanks |
| Nite Owl, 480, 12 points | two pistols 75 / 60 | 2 grenades, 3 darts, flies |
| Saboteur, 480, 16 points | rifle | silenced pistol 525 (overheats after 2), cloak, 2 detpacks, time bomb |
| Commando, 800 + 400, 20 points | heavy rifle | pistol, 3 wrist rockets (blast 400 + 100 direct, was 650 + 200), 3 darts, 2 tanks |
| Bo-Katan, 650, 24 points, one at a time | two pistols 100 / 80 | 3 grenades, 2 tanks of flame (was: 2 wrist rockets), damage boost, flies |

Pre Vizsla, before and after, beside Jango:

| | before | now | BFX's Jango |
| --- | --- | --- | --- |
| Health | 1,200 | 1,500 | 1,500 |
| Wrist rockets | 5 | 3 (400) | 3 (650) |
| Flame | 40 s | 6 s, 1,900 damage in all, 13 m far (8 until 2026-12-25) | 2.4 s, 1,500 damage in all |
| Blade | as Obi-Wan's, swing for swing | the same | none |
| Speed | 9.0 | 8.2 (Obi-Wan 9.0) | |

### Jetpacks (round of 2026-12-23)

The same keys for each: three presses of the jump key in 1.5 seconds, running. Meters above the start.

| | highest | then | `JetJump`, `JetFuelCost`, recharge |
| --- | --- | --- | --- |
| Pre Vizsla, first | 16.8 | stays up | 17, 0.08, 0.14 |
| Pre Vizsla, now | 10 | falls at once | 17, 2.0, 0.8 |
| Obi-Wan's jumps | 17.0 | falls | |
| Bo-Katan | 5.4 | falls | 15, 0.1, 0.1 |
| Nite Owl | 5.1 | falls | 14, 0.1, 0.09 |
| BFX's jet trooper | 4.0 | falls | 13 |

Vizsla must not hover: a sword does not swing while the jetpack burns. What the program does with a sword soldier (0x4eddb0, 0x4eb9ca):

- Without `JetType` the leap is a plain jump: the sword swings, but no exhaust is drawn.
- With `JetType = "hover"` there is exhaust, and no gravity, until the key is let go or the fuel is out. `JetPush` does nothing then.
- So: hover, with a `JetFuelCost` of 2 a second. The burn is over in half a second, held or tapped. Recharge 0.8, `JetFuelMinBorder` 0.6: ready again after about a second.
- `CollisionScale` 0 as the other fliers and Obi-Wan have it, or each landing hurts.

### Pistols of the Nite Owl and Bo-Katan

Their hands are shorter and sit further out than the men's, so the pistol floated in front of the fingers. They have a copy of the model, `dwt_weap_pistol_w`, moved by
0.035, 0, -0.065 (moving `hp_weapons` in the two models was not tried), and the left one, part of their models, is moved the same way.

## The matches

The first numbers were tuned on the Piazza alone, in real time, and came out even there (565 to 568). That was not enough, see *Bursts*.
**The side without the human wins, about 1.4 to 1, whichever it is**: play half of the matches with the player on the other team (`SelectCharacterTeam`).

Bots do not show how strong the things are that only people use: the cloak, rockets at soldiers, the silenced pistol.

### With `lab sim` (2026-12-23)

40 minutes for each line, four copies.

| | Republic lost | Death Watch lost | flame, damage a minute | wrist rocket | poison darts |
| --- | --- | --- | --- | --- | --- |
| before: bots ignore flame | 1,215 | 1,079 | 78 | 469 (three units) | 361 |
| after | 1,045 | 1,071 | 1,074 | 332 (the Commando only) | 198 |

After that the Heavy's launcher was opened to soldiers far away: from 0.47 to 0.72 kills a death, 849 to 884 in 32 minutes. Without the distance it was 92% of its damage: too much.

Heroes, one bot each (`-spawn`), 24 minutes: Obi-Wan 5.0 kills a death, Pre Vizsla 2.1. Without Obi-Wan in the match Vizsla has 4 to 6. Most of Obi-Wan's come from the thrown
saber, which bots throw all the time; bots make little use of a jetpack. So this says less than a person playing.

### Bursts (2026-12-23)

The owner: "the mandelorians are getting dogged on". Bots' matches agreed: 1.15 Death Watch soldiers lost for each clone over all eight maps (412 matches of 8 minutes), although the Piazza,
where the balance was made, was even. The clones' rifles tell bots to fire 3 to 8 shots and then wait a second (`BarrageMin`, `BarrageMax`, `BarrageDelay`), so their aim settles. Ours had
none of it: 2.7 hits in a burst for 3.6. With the same three lines in `rep_weap_blasterrifle_B` (the heavy rifle is its child) 3.4 hits, and 0.94 lost for each clone (0.85 to 1.04, 32
matches). It changes nothing for people. With 520 health for Trooper and Engineer on top: 0.90, not needed. Bots no longer pick the rifle butt either (`AITarget...` 0), as the clones' do not.

**The Heavy's launcher never used a round** until 2026-12-24 (its parent works with heat; `AmmoPerShot` was missing), so a held key fired rockets without end. `lab drill` found it. With a
rocket every 4 seconds the Heavy goes from 0.60 to 0.34 kills a death, and the armies stay even: 0.94 before, 0.96 after (32 matches of 8 minutes each, all eight maps, error 0.05).

**32 matches are the least for a claim**: single matches run from 0.6 to 1.5, so 12 say nothing. Take the error from match to match, not from the number of deaths.
**`lab sim -addon` puts the folder into the copy under its own name.** Test builds named `x_DWM` lay unused beside the installed `DWM` for hours. It stops with an error now.

### The blade off in a roll and in a sideways flip

**The roll is the Alt key** (scan code 56) while moving forward, left or right. It is not strafe and jump, which is a flip. Testing the wrong one released a fix that did nothing for the owner.
In both, the game turns off the blade it draws and plays the sound; ours is a part of the model and stayed lit. `obiwan_sabre_diveforward_full.msh` (the roll, for all directions; from
`human_rifle`, there is none for swords) and `obiwan_sabre_jump_left_full.msh`, `..._right_full.msh` (the flips, from `human_sabre`) have the sword's bone, `hp_weapons`, 60 m under the ground
in every frame, so the whole sword is gone meanwhile. They are not from a lift: `bf2 lift` with `dw.json` would delete them. In a jump backward the sword stays, as a Jedi's does.

`TurnOffLightsaber()` in a combo is no way to do this: it only takes away a blade that the game draws itself (`LightSaberTexture`), and that one is added light, so it cannot be black.

## The era's maps (2026-12-23)

| Map | From | Why it fits |
| --- | --- | --- |
| Mandalore: Piazza | TK432 | the capital |
| Mustafar | the game | Black Sun's fortress, where Death Watch lands in "Eminence" (season 5) |
| Jabba's Palace | the game | stormed in the same episode; the guards are a third team, as in BFX |
| Jedi Temple | the game | House Vizsla stole the darksaber there; Death Watch is team one |
| Nal Hutta: Slums | EraOfDesann | Death Watch and Maul go to the Hutts, same episode |
| Galidraan: Snowcapped Forest | bobfinkl | older lore: Death Watch tricked the Jedi into killing Jango Fett's Mandalorians here |
| Coruscant: Streets | Rends | not from their story: a city for the jetpacks |
| Carlac | Conversion Lite, Rhen Var: Citadel | the snow camp ("A Friend in Need"). A stand-in: no Carlac exists for this game. The Harbor is made for tanks |

- **The 501st stopped the game on the Temple** as soon as the bots came: the Saboteur's cloak and bombs are the recon clone's (`rep_inf_ep3_recon`), and the 501st has a Clone Assassin in
  that place. An army that borrows a weapon has to read the class that brings it itself. The build's simulated game does not see this; `lab sim` does within half a minute.
- `lab sim` on Jabba's Palace once stopped one of four copies with BFX's own armies. Very likely no freeze: matches there end after 2 to 5 minutes because a team loses every
  command post, which the lab could not tell apart until 2026-12-24. Eight matches since then: all ended that way, none froze.
- **Galidraan crashed as the sixth map of a playlist** (the owner's, 2026-12-23): its terrain marks 141 spots for a fourth layer of plants that the map does not have, and the game then uses the one that an
  earlier map left behind (Nal Hutta has four). The build clears those spots now (`terrain` in `bf2/internal/assets`). The map alone never crashed.
- **Jetpacks were nearly silent** (the owner, 2026-12-23): Vizsla had no jet sound at all and seven troop classes had no `EngineSound`. Every jetpack of the game and BFX sets four values: `EngineSound`
  (`rep_inf_Jetpack_engine_parameterized`), `TurnOnSound`, `TurnOffSound` and `TurnOffTime`. All ten classes have them now. Recorded in the lab: Vizsla's leap went from no change to 10-12 dB over the background.
- **Falling forever** (found by the owner on the Piazza): that map, Galidraan and Nal Hutta have no death region. The game itself removes bots about 3 seconds into a fall, but a human
  falls on at 40 m/s, as any class, so bots' matches do not show it. `bf2lib.FallNet` ends every fall longer than 120 m without a landing. It goes by the fall and not by the height: a valley
  or a cellar may be far below the command posts.
- The `.rar` of Nal Hutta does not open with Fedora's 7-Zip (no RAR in it); the system's `libarchive` reads it.

## Other maps (searched 2026-12-23; ModDB, GameFront and Steam refuse automated reading, so from search results)

- Set on Mandalore, for this game: only Mandalore: Piazza (TK432, in use) and Mandalore: Planetary Defense (Pi314, 2006, 14.5 MB, "very empty yet somewhat fun"). Not tried.
- About Death Watch: Endor: Death Watch Bunker 3.0 (AQT), Death Watch against the Empire. **Looked at on 2026-12-23** (`mods/DeathWatchBunker`): Endor's forest outside
  and a well made bunker inside, eight command posts, Conquest, CTF, Hunt, a small campaign, only in the Civil War era. Its units are all its own: Bloodguards in red armor, a Wraith, B1 and
  B2 droids, an "Overlord" as the hero; the side file is 217 MB, the world 164 MB. It loads and every class spawns in the lab. Picture: `pictures/death_watch_mod/6_maps/death_watch_bunker.jpg`.
- Never released as far as found: the maps of "Mandalorian Civil War" (Galidraan, Korda VI, Mandalore).
- Sundari exists for Jedi Academy only: Sundari Palace on Mandalore (Alvar007, day, twilight, night) and Sundari Throne Room (Reepray, the one room), both on JKHub. Bringing one over
  means turning its `.bsp` into models, then collision, command posts, bots' paths and light by us. Not tried.
- Already here and close in looks: Alderaan (white curved walls, teal glass) and Bespin: Cloud City from Conversion Lite.

## The flamethrower, 2026-12-24

The wrist flamethrower made no sound: it named `flame`, which no sound file has. It now uses `flame_on`, as Battlefront Extreme's own do, and does 18 damage a step instead of 12
(Pre Vizsla's keeps 25). Measured with `lab try` at 4 m: the captain's tank did 518 damage, now 698, and the shot is 5 dB louder. The bot matches in the next section have it.

## The Plaza's new look, 2026-12-24

The owner found the Piazza hard to look at: 13,000 square meters of its blocks lie in one plane with another block and flicker, and nothing on it has light of its own. It is now baked by the build
(`assets/plaza/plaza.json`): textures from Coruscant, Polis Massa, Utapau and Naboo, sun and shade in the points, Naboo's fountain, benches and lampposts with Death Watch banners. Only the
picture changed: what stops feet and bullets is TK432's, plus the new objects. `lab map` from 8 places along the plaza: 0.01% flickers; what is left elsewhere is the fine pattern of rocks, bark and
grass. Bots cope with it: 56 soldiers lost a minute before (40 minutes of matches), 57 after
(34 minutes). Republic to Death Watch losses went from 1.41 to 1.06 to 1, but single matches differ far more than that, so it says little. The file grew from 10 to 31 MB.

### Trees and banners, 2026-12-25

- The trees were Naboo's own model with other leaves: a picture that is 95% solid instead of 34%, so each clump was a cube. `Props.Classes` now brings Naboo's tree and puts it in the place of the map's copy.
- The banner's pole ran through the emblem. `Props.Apart` moves both sides of the cloth 13 cm out, in front of the pole. The cloth is the Jedi Temple's carpet (`cor1_bldg_carpet`), darker,
  with the emblem from the owner's logo picture. The owner wants nothing generated or drawn by an AI: everything on the map comes from the game, from TK432's map, or from that logo.

## More flame, 2026-12-25

The owner: "nerfed it into the ground a little too heavy". A tank did 233 damage a second within 7 m, the Captain's rifle does 900. Now 36 a step (18), burning on 50 a second (30), reach 8 m (7);
Measured at 4 m, all rounds: Captain 707 to 1,362.
Pre Vizsla's went to 45 a step (3,135 in all): too much, the owner said, reach instead. Back to 25 (1,935 in all), but 13 m far in a narrower cone (35 degrees), the same damage at 4 and at 12.5 m.
Its fire is the game's own effect with faster parts (`dwt_sfx_flame_long.fx`), or it would end at 10 m. Bots do use it. 40 minutes of matches each, Republic to Death Watch losses:
Mustafar 1.10 to 1.06, Nal Hutta 1.14 to 1.22, the Plaza 1.06 to 1.41 before and 1.30 after. Kills a minute with it: Captain 0.46 to 0.83, Heavy 0.36 to 0.91 (Mustafar).

## Grenades from the wrist, 2026-12-25

The grenade is a red glowing shot with a trail, and it was thrown overhand: a hand full of fire. `dwt_weap_inf_wrist_grenade` fires the same shot (650, 1.8 s between two) with the arm raised, like the
wrist rocket. It is called Wrist Grenade. The Trooper has a version with `FireAnim` 1, `dwt_weap_inf_trooper_grenade`: movement 0 is the blow with the rifle, so the arm is `shoot_secondary2` there, as for the
Sniper's dart. Nite Owl and Bo-Katan had no such movement and swung a pistol, at the dart and the flame too: their bank (`jango`) now has the Captain's. Republic to Death Watch losses after all of this:
the Plaza 1.27 to 1.18, Mustafar 1.06 to 1.09.

## A staircase too high, 2026-12-25

`rhn_ruin_interiorstairs6` on the Plaza stood 30 cm above the floor it leads to (its twin on the other side does not), so nobody got onto it from the top. `Move` in `plaza.json` lowers it by 20 cm, as its twin.
27 cm was wrong and was in the game for an hour: the top step is tilted, and the floor showed through the middle of it. Walking over it and the flicker check found nothing, the owner did. The build now
stops when a floor shows through another one that looks different (`walked` in `bf2/internal/bake/cross.go`). It found the same in the original at four more stairs, 2 to 4 cm: moved by 2 to 6 cm. Seen with `lab try -at=-112.5,0,-33,-130,-33`: stuck after 3.8 m before, 17 m now.
