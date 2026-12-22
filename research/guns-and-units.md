# Units and guns: how the game stores and changes them

Read from the Mod Tools' ODFs, the side files and `BattlefrontII.exe` (Steam, base 0x400000). Both ways below work in the game. How to use them from
Haxe is in `bf2_haxe/README.md` (*ScriptMod and guns*); the examples are `bf2_haxe/examples/unit` and `weapon`, the big one is `bfx_cis_plus`.

## Units

A unit is a class that takes what it does not say from its parent: `rep_inf_ep3_rifleman` → `rep_inf_default_rifleman` → `rep_inf_default` →
`com_inf_default`. Stock values are in `BF2_ModTools/data/Common/odfs/com_inf_default.odf`:

| Group | Properties (stock value) |
| --- | --- |
| Health | `MaxHealth` (400), `HealthType`; `MaxShield` and `AddShield` for a shield of the unit's own |
| Movement | `MaxSpeed` (7.0), `MaxStrafeSpeed` (5.25), `MaxTurnSpeed`, `Acceleration` (70), `JumpHeight` (1.78), `JumpForwardSpeedFactor`, `JumpStrafeSpeedFactor`, `RollSpeedFactor` (1.5), `SprintAccelerateTime` |
| Energy | `EnergyBar` (120), `EnergyRestore`, `EnergyRestoreIdle`, `EnergyDrainSprint`, `EnergyMinSprint`, `EnergyCostJump`, `EnergyCostRoll` |
| Aim | `AimValue`, `AimFactorPostureStand/Crouch/Prone/Special`, `AimFactorStrafe`, `AimFactorMove` |
| Said more than once | `ControlSpeed` (stand, crouch, sprint, jet, roll...), `DropItemClass`, `CAMERASECTION`, `WEAPONSECTION` |

- `SetClassProperty(class, "MaxHealth", 450)` changes one class, in stock and BFX alike. Every repaint (501st, 212th...) is a class of its own and needs its own call.
- Do it when the sides are read, at the first `AddUnitClass` (`Match.whenUnitsLoaded`). Soldiers that are alive already most likely keep the old values.
- A mission can set the same property after you: some stock ones do, for heroes.
- For a property that is said more than once a call probably cannot pick which. Not tried for `ControlSpeed`.
- The droideka's shield is a weapon, not a property of the unit.

## Guns

Three classes. BFX's clone rifle:

| Class | Holds | Parent |
| --- | --- | --- |
| unit `rep_inf_default_rifleman` | which guns, how much ammo | `rep_inf_default` |
| weapon `rep_weap_DC-15_Blaster_Carbine` (`wpnc`) | clip, fire rate, model, sounds, which shot | `com_weap_inf_carbine`: clip 50, reload 1.5, delay 0.166 |
| ordnance `rep_weap_inf_carbine_ord` (`ordc`) | damage, speed, color of the bolt | `com_weap_inf_carbine_ord`: damage 100, 80 far away |

- `com_...` parents are shared: `com_weap_inf_carbine` is also behind the E-5, the E-11 and the DH-17.
- Values are stored as text. Each layer of a side file has its own copy of the guns it needs, all the same.

What the program does:

- `SetClassProperty` looks among units, vehicles and objects only (0x591240, list 0x7ec560). Weapons (0x7ec5a8) and ordnance (0x7ec594) have lists of
  their own, so **a script cannot change a gun by its name**. It can give a unit another one.
- **The first weapon under a name stays**, later ones are skipped (0x67a377).
- A weapon looks up its model, ordnance and name while it loads (0x67aac1, 0x67ba06): what it needs must be there first. A missing parent is not checked
  for (0x67a37d) and most likely crashes the game.
- `user_script_N` runs when a mission reads `ingame.lvl` (0x58adbe), before its side files.
- A soldier's guns are two properties of its class (0x5a9143, 0x5a930d): `WEAPONSECTION` picks the slot, one number for the whole game that stays as it
  was last set; then `WeaponName` puts a loaded gun in it, or nothing when there is none by that name.

So a changed gun is a small `.lvl` with a new `wpnc` and `ordc` that name the old ones as parents, read after the sides, and then given to the unit.
The build writes it and checks that the parents are in the side file and that no name is taken. Its name in the menu is the text key `weapons.` + the class name with its first two
`_` as dots.

Seen in the game with BFX's soldiers. Not yet looked at in a match by a person: the stock clones' version of the example.
