# Changing unit attributes (health, speed, jump, energy)

December 19, 2026. Read from the Mod Tools' ODFs and stock scripts and from this repo's notes. `SetClassProperty` on soldiers is confirmed in the game.

## Answers

- **Scripts alone are enough** for single-value properties such as health, speed and jump height.
- **Every map or one file:** one file. The 1.3 patch's `user_script_N.lvl` runs on every map.
- **BFX or stock:** same method. Each repainted unit is a class of its own and needs its own call.
- **Weapons and shields** are not unit properties. They need the gun route in `weapon-modding.md`.

## Where attributes live

A unit is an ODF class that inherits from a parent: `rep_inf_ep3_rifleman` → `rep_inf_default_rifleman` →
`rep_inf_default` → `com_inf_default`. The stock values are in `BF2_ModTools/data/Common/odfs/com_inf_default.odf`:

| Group | Properties (stock value) |
| --- | --- |
| Health | `MaxHealth` (400), `HealthType` |
| Movement | `MaxSpeed` (7.0), `MaxStrafeSpeed` (5.25), `MaxTurnSpeed`, `Acceleration` (70), `JumpHeight` (1.78), `JumpForwardSpeedFactor`, `JumpStrafeSpeedFactor`, `RollSpeedFactor` (1.5), `SprintAccelerateTime` |
| Energy | `EnergyBar` (120), `EnergyRestore`, `EnergyRestoreIdle`, `EnergyDrainSprint`, `EnergyMinSprint`, `EnergyCostJump`, `EnergyCostRoll` |
| Aim | `AimValue`, `AimFactorPostureStand/Crouch/Prone/Special`, `AimFactorStrafe`, `AimFactorMove` |
| Drops | `DropItemClass`, `DropItemProbability` (repeated) |
| Camera | `CAMERASECTION` blocks (repeated) |
| Speed by posture | `ControlSpeed` lines for stand, crouch, prone, sprint, jet, jump, roll, tumble (repeated) |

Values are in meters and seconds. 

## Three ways

| | How | Good for | Unknown |
| --- | --- | --- | --- |
| **A. `SetClassProperty`** | `SetClassProperty(class, "MaxHealth", 450)` from a script | Single-value properties on any unit class | Confirmed on soldiers in the game (December 19, 2026) |
| **B. New gun file** | `ScriptMod.gun(...).giveTo(unit)`, built and seen working | Damage, clip, fire rate, shields (weapon side) | Stock clones |
| **C. Edit the side `.lvl`** | Rewrite the ODF values in the player's files | Anything, repeated properties too | Replaces BFX's files; avoid |

## Route A in detail

- **Evidence it works on units:** stock scripts do it: `SetClassProperty("rep_hero_cloakedanakin", "MaxHealth", 2200)`
  (`cor1c_c.lua`), `("cis_hero_grievous", "MaxHealth", 3000)` (`uta1c_c.lua`), `("all_hero_leia", "MaxHealth", 1500)`
  (`tan1g_c.lua`), `("jed_knight_01", "MaxHealth", 1500)` (`dea1g_c.lua`). This repo already uses it for vehicle speeds
  (`conversion_lite/src/Rides.hx`).
- **Lookup:** the program looks the name up among units, vehicles and objects only (0x591240, list 0x7ec560).
- **Timing:** run from `user_script_N`, after the first `AddUnitClass`, when all sides are read. `bf2lib.Match` already
  waits for that.
- **Soldiers already alive** most likely keep their old values; the ones that spawn afterwards get the new ones. At the
  start of a match nobody has spawned.
- **Parents:** a call changes the one class. Changing every soldier means one call per class. `bf2 names write` has the
  class names for `bf2lib` and `bfxlib`.
- **Typing:** `Game.SetClassProperty(unit:String, property:String, value:PropertyValue)` takes any text name. Typed names
  would belong in `Types.hx`.

## Limits and unknowns

- **Repeated properties** (`ControlSpeed`, `DropItemClass`, `CAMERASECTION`): a script call probably cannot pick one entry.
  Sprint speed through `ControlSpeed` is untested. `MaxSpeed` and `RollSpeedFactor` are single-valued.
- **Shields and guns** are weapons; see `weapon-modding.md`.
- **Online:** everyone in the match needs the same version.
- **Hero stats** from stock scripts are set per mission, so a mod that runs earlier may be overwritten by a mission that
  sets the same property. Check by reading the mission script.
