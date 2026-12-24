# How a bot chooses its weapon

Read from `BattlefrontII.exe` (Steam, 1.3 patch) and tried out in hundreds of minutes of `bf2 lab sim`. The chooser is at 0x46ee00, the scores at 0x46e7c0, 0x46e660 and 0x46e510.

1. Of its weapons a bot looks at those that have ammo, may be used on the target (`AITargetPerson`, `AITargetVehicle`...) and fit the distance: `MinRange` < distance < `MaxRange`.
   A `MaxRange` that is not in the file counts twice.
2. A weapon that is **reloading** is left out. One that is **overheated is not**: a bot holds it until it has cooled. It costs them little: the same line-up over
   32 minutes did as well with heat as with reloads (Commando 1.42 before, 1.80 after).
3. The highest score wins, a tie is a coin.

| Weapon | Score |
| --- | --- |
| guns, launchers | damage of the clip ÷ (time to fire it + `ReloadTime`). With `ReloadTime` 0: damage of a salvo ÷ `ShotDelay` |
| grenades | damage × rounds ÷ (delay + reload) |
| swords | 100 |
| detpacks | 1,000 |

The damage is that of the shot plus the `Damage` of its explosions (`Explosion` / `ExplosionImpact` and `ExplosionExpire`). Fire, poison and heat do not count. So a flamethrower or a wrist rocket
that waits long for the next shot never beats a rifle (500 to 800), and bots carry it around for nothing.

## Making them use it

- **`ExplosionExpire` with a big `Damage` on the shot** counts for the score, and goes off only where a shot dies without hitting: far away, or never. `dwt_weap_bot_choice_exp`
  (rocket) and `dwt_weap_bot_choice_flame_exp` (each puff of flame) in `death_watch/assets/dw/odf`. Give the values an order: rocket above flame above rifle. A plain `Explosion` really explodes.
  Not for a bolt (`dwt_weap_wrist_dart`): that one expires where it hits, and killed everybody.
- Then the distances decide: flame 0 to 8 m, rocket 4 to 25 m, Vizsla's blade below 4 m, his flame 4 to 8, his rocket 8 to 25. Without them Vizsla never drew his sword.
- Bots fire by tapping. A flame with `ShotDelay` 0, `SalvoCount` 5 and `SalvoDelay` 0.1 gives half a second for each tap, and still runs smoothly while a player holds the button.
- Ammo 0 is endless. A rocket with endless ammo and a `ReloadTime` of 15 was used more, and hurt less, than two in the pocket: a bot often dies before its second.
- **A long `ReloadTime` on the second hand's weapon breaks the gun.** A soldier has one weapon in use at a time, and one that reloads counts as in use (state 4 at +0xb0 of the weapon,
  picked at 0x4ea0a0, the second hand first). The gun's own reload clock stands still until the other is done: after a wrist rocket with 15 seconds the pistols fired one clip and then
  nothing for 13 seconds. On a sword hero it locks the blade. So the second hand gets **ammo and a reload under 1.5 seconds** (what the user wants, and what Death Watch has now). Where a wait is needed, on a sword hero, it is **heat**: `HeatPerShot` 1, `HeatThreshold` 0.05, `HeatRecoverRate` 0.95 ÷ seconds, `ReloadTime` 0.1.
  Every weapon has its own heat (+0xbc). While it cools the screen says "OVERHEATED!". A weapon cools while it fires, so a flame of 3 seconds at 10 puffs a second and a pause of 3
  is 0.065 a puff.

## Heroes

Bots never spawn as a hero, in any row of the line-up. A script can make them: `SelectCharacterClass(bot, number)`, then `SpawnCharacter(bot, matrix)` (`-spawn` of `lab sim`).

## Combos

A state with `Duration(0)` ends at once. Two states that lead to each other like that, with conditions that stay true, freeze the game (0x6894e0 to 0x68994a), and only some
of the time: a combo with a new state goes through `lab sim -spawn <hero>=1` before anybody plays it.
What the soldier does is a number at +0x744 of the object that `GetCharacterUnit` gives: 0 stands, 3 sprints and dives, 4 jumps and flips.
