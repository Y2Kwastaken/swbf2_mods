# Plan: overhauling the BFX CIS

December 19, 2026. Numbers are read from BFX 2.2's `cis.lvl`, `rep.lvl`, `all.lvl`, `imp.lvl`, the stock `cis.lvl`, BFX's 37
Conquest-type missions and Battlefront Redux Snapshot 4 (`mods/`).

**This is the plan as it was made, kept for its reasons. `bfx_cis_plus` 1.0 is the result**: its README has the final numbers,
`bfx-cis-vs-republic.md` the comparison. What became of each step:

| Step | Outcome |
| --- | --- |
| A. Stat pass | built as planned |
| B. Sniper | built: the E-5s itself became a 650-damage rifle. No repeater in slot 2, no turret |
| C. BX droids | built, with other weapons than below. The Commando was too close to the Assassin Droid as a marksman, so it got a burst rifle and a fast knife. The Captain has a rifle and a real combo sword, 800 health and a 400 shield |
| D. Roles | Aerial Droid's jump, the Droid Marine on three maps. Not built: its rocket, the commander's armor buff, repaints |
| E. Droideka | built and played, "polished" |
| F. Reinforcements | not built, not needed so far |

The sword clash feared in step C is none: BFX's `human_sabre` differs from Redux's in one animation, for using a throwable with the sword out; it is there,
only shorter. The unknowns at the end are answered: new classes load, and no row was added.

## What is wrong

### 1. A blanket nerf

BFX health (`MaxHealth`), basic infantry:

| Army | Rifleman | Rocketeer | Sniper | Officer | Commander |
| --- | --- | --- | --- | --- | --- |
| Clones (`ep3`) | 520 | 550 | 520 | 520 | 650 |
| Empire | 420 | 420 | 350 | 550 | 650 |
| Rebels | 370 | 500 | 280 | 550 | 370 |
| **CIS** | **350** | **350** | **350** | **600** (SBD) | **350** |

- The stock soldier has 400 and the stock CIS rocketeer 550. BFX moved clones up 30% and the CIS down: the basic droid
  by 12%, the rocketeer by 36%. The clone-to-droid gap is about 1.5x, where stock is close to 1.0x.
- The E-5 is the **same gun** as the clone's DC-15 (`com_weap_inf_carbine`, 100 close / 80 far, 0.166 s). The droid has a weaker
  body and nothing to make up for it.
- Droid kit: 8.5 run speed but no sprint (`EnergyDrainSprint 0`), jump 0.7 against 1.38.
- Hits to kill (100/80 rifle): health 350 is 4 close / 5 far, 450 is 5 / 6, 500 is 5 / 7, 520 (a clone) is 6 / 7. 400 is
  wasted: the same as 350.

### 2. The sniper

| | Clone, Rebel, Empire | **CIS E-5s** |
| --- | --- | --- |
| Damage per trigger pull | 650 (kills any basic soldier) | 3 x 150 = 450 (does not kill a clone) |
| Clip, shot delay | 8, 0.8 s | 25, 0.1 s salvo of 3 |
| Shot speed, zoom | 2000, 16x | 500, 8x |

The E-5s is a sniper-rifle child with a repeater's parts. The other three armies share one rifle under three names.

### 3. Variety

- Both teams get 9 class slots on a BFX Clone Wars map. The clones then multiply: 16 to 18 distinct `rep_inf_*` classes on
  most maps (212th, 501st, 327th, Marine, Shock, ARC, BARC...). The CIS has 9 to 12, mostly the same 9 droids everywhere.
- Classes BFX built for the CIS that almost no map uses (over 37 missions): airdroid 7, `recon_alt` 5, Neimoidian sniper 2,
  mercenary 2, pilot 1, **marine 0**.
- BFX ships blue, green, yellow and air battle-droid skins. Only a few maps use a repaint (`cis_inf_geo_*`, `cis_inf_kas_*`).
- The droideka is the only "special", and a walker. Nothing plays like the jet trooper.

### What is fine

Super battle droids; heroes (1,500 health both sides, Grievous and Durge 2,500); tanks (8,000); reinforcements and team
sizes (equal on all 18 BFX Clone Wars Conquest maps, except Dagobah 28 against 32).

## Steps, in order

### A. Stat pass

- Droid `MaxHealth` **450** (rifleman, rocketeer, engineer, assassin, shadow, pilot, aerial); **500** rocketeer; commander **600**.
- `JumpHeight` 0.7 to 1.2, `MaxStrafeSpeed` 5.5 to 6.5.
- E-5 child gun at **110 / 88**, so a clone also dies in 5 hits. Try health and gun alone first; a 450-health, 110-damage droid is
  an even duel on hits and keeps its speed.
- Do not make droids match clones. Keep the gap at one hit.

### B. A real sniper

Replace the E-5s on `cis_inf_sniper` with a child of `all_weap_X-45_Sniper_Rifle` (already in BFX's `cis.lvl`, so no new
files): 650 damage, 0.8 s, clip 8, zoom 16, shot speed 2000, red bolt. Keep the old repeater in slot 2 as the close-range
weapon; test the stock `cis_weap_inf_autoturret_dispenser` for slot 4. Same change for the Neimoidian sniper.

### C. BX Commando Droid, new

Battlefront Redux (Raigiku; the BX model, animation, sword and rifle are by kinetossimpetus) has it. Take **assets only**. Redux's
classes name its own parents and use a 100 to 150 health scale, and two `cis.lvl` files cannot be loaded together.

| Redux asset | Use |
| --- | --- |
| `modl cis_inf_droidcommando` (500 KB), `tex_ bx_commando`, `bx_officer`, `bx_sword` | the body and skins |
| `modl cis_weap_inf_bx_sniper_rifle`, `modl cis_weap_inf_sword` | gun and vibroblade models |
| animation bank `bx` (2 `zaf_`, 2 `zaa_`) | its own walk and fire set; self-contained, not in BFX |
| `human_sabre` combos (+3 KB over BFX's) | the sword attacks; BFX's copy of the bank would win |

| | BX Commando | BX Captain |
| --- | --- | --- |
| Health, speed, jump | 600, 8.5, 2.2 | 700, 8.5, 2.2 |
| Weapons | marksman rifle: 270 a hit (two kill a clone), 0.4 s, clip 10, zoom 10; RG-4D pistol; thermal | E-5 child at 110, vibroblade, thermal |

It takes the shadow droid's slot (`cis_inf_recon`) through a hook on `AddUnitClass`, or a 10th row if the screen allows.

Risks: the sword combos clash with BFX's `human_sabre` (fix: rename the Redux bank and name it in the weapon's
`ComboAnimationBank`); the model has its own skeleton, so it must come with the `bx` animations; Redux's `bx_commando` skin
was not compared with the Clone Wars series look.

### D. Roles other armies have (per-map lineups: `bfx-cis-lineups.md`)

| Gap | Fix |
| --- | --- |
| No jet-trooper-like special | Aerial Droid (7 maps already): jump 4+, shotgun |
| SBD and Marine are the same model and stats | Marine (0 maps) as a second heavy with a rocket wrist, speed 6.5 |
| Commander has nothing to carry | 600 health, squad-armor buff next to the rage buff |
| Mercenary, pilot, Neimoidian sniper barely appear | rotating slot repaints through the same hook |
| Repaints | per-map B1 skins from BFX's own textures (and Redux's), as new classes |

### E. Droideka: done, see `bfx-cis-droideka.md`

### F. Last

CIS reinforcements +10 to 15% on maps where the CIS still loses. Each mission sets its own count, so it needs a hook, not a
value.

## Tooling to add

| Part | Why |
| --- | --- |
| `bf2_tools/units.py`: writes an `entc` (new unit class) like `weapons.py` writes `wpnc` | steps C and D need new classes |
| `bf2_tools/assets.py`: lift named `modl`, `skel`, `tex_`, `zaf_`, `zaa_` from another `.lvl`, first DXT copy only, with a prefix | Redux assets |
| `ScriptMod.swap` / `addClass`: a hook on `AddUnitClass` and `SetupTeams` | fill a slot with another class, or add one |

Unknown at the time: whether a new class loads, how many rows the spawn screen holds (the clones have 9), and whether the AI uses a 10th.
Memory pools may need a raise for the extra model, textures and animations. Online, all players need the mod.
