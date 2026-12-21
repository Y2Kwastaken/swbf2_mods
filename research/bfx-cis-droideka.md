# The BFX droideka: the gun is the nerf

December 19, 2026. Read from `cis_inf_droideka`, `cis_weap_inf_repeater` (shot `_ord`) and `cis_weap_walk_droideka_shield` in the
stock `SIDE\cis.lvl` and BFX's `SIDE\BFX\cis.lvl`. The verdict that BFX turned a machine gun into a toy is from play;
the numbers explain it. Built as `bfx_cis_plus` (the "Improved CIS" column).

## Gun

| | Vanilla | BFX | Improved CIS |
| --- | --- | --- | --- |
| Damage, close / far | 80 / 50 | 220 / 195 | 130 / 110 |
| Shots per second | 8 | 10 | 10 |
| Spread: base, per shot, cap | 0, 0, 6.0 | 1.75, 0.75, 1.5 | 0.6, 0.3, 1.0 |
| Heat per shot | 0.09 | 0.075 | 0.065 (0.09 in 1.0) |
| Cooling per second | 0.5 | 0.3 | 0.5 |
| Speed while firing (`ThrustFactor`) | full | 0.1 | 0.5 |

Same in all: range 24 / 64, no clip (heat-limited), reload 6.0, targets people and droids only.

## Shield

| | Vanilla | BFX | Improved CIS |
| --- | --- | --- | --- |
| `MaxShield` | 3,000 | 2,000 | 3,000 |
| Wear a second while up (`AddShield`) | -100 | 0 | -50 |
| Recharge a second while down (`AddShieldOff`) | 300 (10 s) | 80 (25 s) | 200 (15 s) |
| `ReloadTime` | 0.0 | 6.0 | 6.0 (inherited, not tested) |
| `ThrustFactor` | not set | 0.1 | 0.5 |

## Unit

Health 550 and walk speed 2.5 are the same everywhere. Roll: vanilla `BallMoveSpeed` 6.0, sprint boost 2.0, ball jump 1.27, and
sprint, jump and bowling each cost 30 of 100 energy. BFX has 8.0, boost 1.0, no jump, and everything free. Rolling is the
crouch key (C), not sprint. `bfx_cis_plus` leaves all of this alone.

## Why BFX's gun plays like a toy

- **Spread.** Vanilla's shots all go to the crosshair. BFX's scatter (8 times a rifle's) and widen with each shot.
- **Short bursts, long cooldown.** About 1.3 s of fire, then 2.7 s of cooling against 1.6 s (if heat does not cool while
  firing; unchecked).
- **Rooted.** Vanilla fires at full speed; BFX's gun and shield both slow it to 10%.
- **Damage per hit is not the problem.** 220 kills a clone in 3 hits, but with the spread most shots miss.

## Scale

BFX scaled soldiers up by about 1.3 (health 400 to 520, rifle 75/50 to 100/80, kills still take 6 hits) and left the droideka's
health at 550. Clones now kill it in 6 hits instead of 8, and its shield falls in 20 hits instead of 40. A faithful scale of
vanilla would be about 105 / 65 damage, 715 health and a 4,000 shield. The Improved CIS gun is deliberately stronger than
that: 4 hits to kill a clone (0.3 s) against 5 (0.5 s) if every shot lands, and 110 far damage stays deadly at range. The
droideka's health is not changed.

## Test notes

- If the droideka is still rooted, the shield's `ThrustFactor` is what holds it: comment the gun or the shield out in
  `bfx_cis_plus/src/BfxCisPlus.hx` and test them one at a time.
- Play-tested and kept: spread 0.6 / 0.3 / 1.0 (raised once from 0.25, "feels a lot better"), damage 130 / 110 ("like it where it's at"),
  cooling 0.5 ("the cooldown is much better"). Heat was vanilla's 0.09 in 1.0;
  1.1 has 0.065, for a longer burst (not played yet); at 0.05 it might never overheat, if it cools while firing. Shield wear -50: "a slight shield drain" was asked for, as a price for
  staying still, but less than vanilla's.
- Not known: the heat model, the real spread angles, and what the shield's `ReloadTime` of 6.0 does.
