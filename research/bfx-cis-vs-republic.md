# BFX: the CIS with `bfx_cis_plus` against the Republic

December 19, 2026, `bfx_cis_plus` 1.0. Read from BFX 2.2's side files and the mod's build. The Republic is the Episode III clones; regiments have the
same numbers, except ARC Troopers (650 health). **Times to kill are calculated**: close range, every shot hits, no headshots, the first shot at 0 s. They were not measured.

## Verdict

About even in a straight fight. A Battle Droid and a clone kill each other in 0.66 s; in plain BFX it was 0.83 s against 0.50 s.
The biggest gap left is the clones' stealth trooper.

## Role by role

| Role | CIS health | Republic health | CIS weapon | Republic weapon | Edge |
| --- | --- | --- | --- | --- | --- |
| Basic | 450 | 520 | E-5, 110 | DC-15 Carbine, 100 | even |
| Rocket | 500 | 550 | same launcher | same launcher | even, CIS faster |
| Engineer | 450 | 520 | mortar 700, pistol 60 | DC-15 Carbine, 100 | **Republic** up close |
| Sniper | 450 | 520 | 650 | 650 | even |
| Officer | 600 (Super Battle Droid) | 520 | wrist blasters 100 and 220, rockets | DC-15A, 130 | even; the droid is slow (5.5 against 6.5) |
| Jetpack | 450 + 300 shield | 520 | shotgun 8 x 65 | arc caster, about 700 | slight CIS |
| Commander | 600 | 650 | SC rifle 130, damage buff | DC-15A 130, defense buff | even |
| Stealth | 500 (Shadow Droid) | 520 | silenced pistol 525, incinerator 40 | DC-19 100 at 0.066 s, silenced 500 | **Republic** |
| Elite | 800 + 400 shield (BX Captain) | 800 + 400 shield (Republic Commando) | E-5 130, sword, poison | rifle 130, sniper, anti-armor | Republic at range, CIS up close |
| Only CIS | 600 (BX Commando) | | burst rifle 3 x 140, fast knife | | |
| Only CIS | 550 + 3,000 shield (droideka) | | 130 at 10 a second | | |
| Only CIS | 1,200 (MagnaGuard) | | electrostaff, poison | | |
| Only Republic | | 1,200 (Clone Assassin) | | dual vibroblades, cloak | |

## Seconds to kill the opposite number

| | CIS kills | Republic kills |
| --- | --- | --- |
| Basic, plain BFX | 0.83 | 0.50 |
| Basic, now | 0.66 | 0.66 |
| Officer | 0.56 | 0.56 |
| Commander | 0.56 | 0.56 |
| BX Commando against a stealth trooper | 0.35 to 0.55 | 0.33 |
| BX Captain against a Republic Commando | 1.49 | 1.35 |

The BX Commando has a range because it is not known whether `ShotDelay` counts from the start or the end of a burst.

## General

- **CIS ahead:** run speed (8.5 for most droids, 6 to 8 for most clones), sprint for free, strafe 6.5 against 5.25, pistol 60 against 45.
- **Republic ahead:** 50 to 70 more health on most basic classes; the DC-19 (a Battle Droid in 0.26 s); one commando for every range.

## If it needs more

1. The Engineer Droid: a better sidearm. It has only the 60-damage pistol once an enemy is inside the mortar's range.
2. The Shadow Droid's incinerator: about 0.8 s for a clone, at flamethrower range. Play against the stealth trooper first.
3. Leave the basic classes alone.
