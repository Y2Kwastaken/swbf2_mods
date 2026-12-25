# The droids of Battlefront Extreme, and why `bfx_cis_plus` changes them

Read from BFX 2.2's side files and missions, and from playing. The final numbers and the list of maps are in `bfx_cis_plus/README.txt`
and `bfx_cis_plus/src/BfxCisPlus.hx`; this is what they are measured against.

## What was wrong

**Health.** The stock soldier has 400. BFX moved clones up by 30% and droids down by 12%, the Assault Droid by 36%:

| Army | Rifleman | Rocketeer | Sniper | Officer | Commander |
| --- | --- | --- | --- | --- | --- |
| Clones (`ep3`) | 520 | 550 | 520 | 520 | 650 |
| Empire | 420 | 420 | 350 | 550 | 650 |
| Rebels | 370 | 500 | 280 | 550 | 370 |
| CIS | 350 | 350 | 350 | 600 (Super Battle Droid) | 350 |

The E-5 was the same gun as the clones' DC-15 (100 close, 80 far, 0.166 s), so nothing made up for it. Hits to kill with it, close / far: 350 and
400 health take 4 / 5, 450 takes 5 / 6, 500 takes 5 / 7, 520 takes 6 / 7.

**Sniper.** The other three armies have 650 damage a shot, which kills any basic soldier. The E-5s fired three shots of 150, which do not kill a clone.

**Droideka.** The gun was the nerf, not the armor. Same everywhere: 550 health, walk speed 2.5, range 24 / 64.

| | Stock | BFX | BFX CIS Plus |
| --- | --- | --- | --- |
| Damage, close / far | 80 / 50 | 220 / 195 | 130 / 110 |
| Shots per second | 8 | 10 | 10 |
| Spread: base, per shot, cap | 0, 0, 6.0 | 1.75, 0.75, 1.5 | 0.6, 0.3, 1.0 |
| Heat per shot, cooling per second | 0.09, 0.5 | 0.075, 0.3 | 0.065, 0.5 |
| Speed while firing (`ThrustFactor`, gun and shield) | full | 0.1 | 0.5 |
| Shield | 3,000 | 2,000 | 3,000 |
| Shield: wear a second while up, recharge a second while down | 100, 300 | 0, 80 | 50, 200 |

Settled by playing: spread, damage and cooling. The shield's wear is the price for standing still. Heat below about 0.05 might never overheat.

## How a lineup works

- A mission names the soldiers of both teams itself: **six slots** in `SetupTeams` (Trooper, Heavy, Engineer, Sniper, Assault, Special), then **three
  rows** with `AddUnitClass` (recon, elite, commander), then a hero. No BFX mission has more than nine rows. A class that is not loaded crashes the game.
- The clones change their look with the map (seven sets of classes of their own) and their recon row (five kinds). The droids hardly change:
  the table has all of it. Battle, Assault, Engineer and Super Battle Droid, MagnaGuard and Commander Droid are on every map.
- A droid skin of a map is a texture read over the normal one, not a class: the last one read is used, so a paint has to come after `cis.lvl` and after
  BFX's own paint (`jungle.lvl` on Hoth, Kashyyyk and Mustafar). BFX CIS Plus paints nine maps that way (`paints` in its source). Rifleman, rocketeer and
  sniper share `cis_inf_battledroid`; engineer `_green`, commander `_yellow`, Aerial `_air`; officer and Droid Marine share `cis_inf_sbdroid`.
- `cis_inf_marine` is on no map of BFX. Hoth's engineer is a Pilot Droid, a leftover.

BFX's own Clone Wars Conquest missions, without the mod:

| Map | Clones | Clones' recon row | CIS special | CIS recon row | Skin | Heroes |
| --- | --- | --- | --- | --- | --- | --- |
| Coruscant | 501st | Clone Assassin | Droideka | Shadow | jungle | Cin Drallig / Dooku |
| Dagobah | 41st | BARC | Aerial | IG Recon | | Luminara / Zam Wessell |
| Death Star | Coruscant Guard | Shadow Trooper | Droideka | Shadow | | Plo Koon / Durge |
| Endor | 327th | BARC | Aerial | IG Recon | | Aayla Secura / Jango Fett |
| Felucia | 327th | BARC | Aerial | Shadow | | Aayla Secura / Ventress |
| Geonosis | Phase I | ARC | Droideka | Shadow | desert | Mace Windu / Dooku |
| Hoth | Galactic Marines | BARC | Droideka | Shadow | jungle | Ki-Adi-Mundi / Dooku |
| Jabba's Palace | 212th | Shadow Trooper | Droideka | Shadow | | Mace Windu / Maul |
| Kamino | Phase I, ARC heavies | ARC | Droideka | IG Recon | | Obi-Wan / Jango Fett |
| Kashyyyk | 41st | BARC | Trandoshan Mercenary | Shadow | jungle | Yoda / Grievous |
| Mos Eisley | 212th | Covert Ops | Droideka | IG Recon | | Anakin / Maul |
| Mustafar | Coruscant Guard | Shadow Trooper | Droideka | Shadow | jungle | Anakin / Maul |
| Mygeeto | Galactic Marines | Covert Ops | Droideka | Shadow | | Ki-Adi-Mundi / Ventress |
| Naboo | Phase I | ARC | Droideka | Shadow | | Shaak Ti / Durge |
| Polis Massa | Galactic Marines | Clone Assassin | Aerial | Shadow | jungle | Plo Koon / Maul |
| Tantive IV | 501st | Shadow Trooper | Aerial | Shadow | jungle | Shaak Ti / Durge |
| Utapau | 212th | Shadow Trooper | Aerial | Shadow | jungle | Obi-Wan / Grievous |
| Yavin 4 | Phase I | ARC | Aerial | IG Recon | | Anakin / Ventress |

The sniper is the Neimoidian on the Death Star and Mustafar, the Assassin Droid elsewhere.

Decided for the mod: the BX droids are special and only on named maps, in place of the Shadow Droid or the MagnaGuard; no tenth row; the BX Commando
is for close to middle range, not a second sniper.

## Where the two armies stand now

Calculated, not measured: close range, every shot hits, no headshots, the first shot at 0 s. The clones are the Episode III ones.

| Role | CIS health | Republic health | CIS weapon | Republic weapon | Ahead |
| --- | --- | --- | --- | --- | --- |
| Basic | 450 | 520 | E-5, 110 | DC-15 Carbine, 100 | even: 0.66 s each (BFX alone: 0.83 s against 0.50 s) |
| Rocket | 500 | 550 | same launcher | same launcher | even |
| Engineer | 450 | 520 | mortar 700, pistol 60 | DC-15 Carbine, 100 | Republic up close |
| Sniper | 450 | 520 | 650 | 650 | even |
| Officer | 600 | 520 | wrist blasters 100 and 220, rockets | DC-15A, 130 | even, the droid is slow |
| Jetpack | 450 + 300 shield | 520 | shotgun 8 x 65 | arc caster, about 700 | CIS, a little |
| Commander | 600 | 650 | SC rifle 130, damage buff | DC-15A 130, defense buff | even |
| Stealth | 500 | 520 | silenced pistol 525, incinerator 40 | DC-19 100 at 0.066 s, silenced 500 | **Republic**, the biggest gap left |
| Elite | 800 + 400 shield (BX Captain) | 800 + 400 shield (Commando) | E-5 130, sword, poison | rifle 130, sniper, anti-armor | Republic at range, CIS up close |

Only the CIS has the BX Commando (600), the droideka and the MagnaGuard (1,200); only the Republic the Clone Assassin (1,200, on two maps).
Droids run faster (8.5 against 6 to 8), sprint for free and strafe better; clones have 50 to 70 more health.

If it ever needs more: a better sidearm for the Engineer Droid, then the Shadow Droid's incinerator. Leave the basic classes alone.

### CIS Plus against BFX's own CIS in bots' matches (2026-12-23)

`lab sim`, all 18 Clone Wars maps, 16 minutes each and version (Jabba's Palace 12 to 13, one copy of four stopped each time, in both versions: very likely a team that lost every command post, see `death-watch.md`). Only to know, nothing was changed.

| | BFX's CIS | CIS Plus |
| --- | --- | --- |
| Droids lost for each clone | 1.39 | 1.12 |
| Maps where the CIS loses less | 0 | 4 (Death Star 0.85, Endor and Mos Eisley 0.93, Polis Massa 0.97) |
| Worst maps | Hoth 1.85, Kashyyyk 1.64 | Kashyyyk 1.55, Hoth 1.43 |

Kills for each death: Battle Droid 0.61 to 0.74, Shadow Droid 0.68 to 1.70, Jetpack 0.87 to 1.16, BX Captain 2.04, BX Commando 1.15. Hardly changed: Engineer (0.36), rocket droids (0.33), snipers (0.63).
