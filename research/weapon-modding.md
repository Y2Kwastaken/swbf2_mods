# Changing guns, stock and BFX

December 19, 2026. Read from the side files and from `BattlefrontII.exe` (addresses below). Nothing has been tried in the game.

## Answers

- **Haxe library:** a moderate addition. Scripts alone can't do it; the build also has to write a small `.lvl` with the changed guns.
- **Every map or one file:** one file. The 1.3 patch's `user_script_N.lvl` runs on every map.
- **BFX or stock:** the method is the same. BFX has no public source files, so its values are read from its `.lvl` files.

## How a gun is stored

Three classes, each with a parent it takes missing values from. BFX's clone rifle:

| Class | Holds | Parent |
| --- | --- | --- |
| unit `rep_inf_default_rifleman` | which guns, how much ammo | `rep_inf_default` |
| weapon `rep_weap_DC-15_Blaster_Carbine` (`wpnc`) | model, sounds, which shot | `com_weap_inf_carbine`: clip 50, reload 1.5, delay 0.166 |
| ordnance `rep_weap_inf_carbine_ord` (`ordc`) | laser color | `com_weap_inf_carbine_ord`: damage 100, 80 far away |

- **Damage is in the ordnance**, fire rate and clip in the weapon.
- **`com_...` parents are shared.** `com_weap_inf_carbine` is also behind the CIS E-5, the E-11 and the DH-17.
- Values are stored as text, so they are easy to read and write. 846 of the 864 property numbers seen have a known name.
- Each layer of a side file has its own copy of the guns it needs, up to 19 in one file. All copies within a file are the same.

## What the program does

- `SetClassProperty` looks a name up among units, vehicles and objects only (0x591240, list 0x7ec560). Weapons have another
  list (0x7ec5a8), ordnance too (0x7ec594). So **a script can't change a gun by its name**.
- **The first weapon loaded under a name stays**; later ones are skipped (0x67a377).
- A weapon looks its model and ordnance up while it loads (0x67aac1, 0x67ba06). Loaded too early, it finds none.
- A parent that isn't loaded yet most likely crashes the game: the result isn't checked (0x67a37d).
- `game_interface`, and with it `user_script_N`, runs when a mission reads `ingame.lvl` (0x58adbe). Stock, BFX and Dark Times
  missions do that before their side files; so does `LandMission`.
- A soldier's guns are set by two properties of its class: `WEAPONSECTION` (the slot, 1 is the main gun) and `WeaponName`
  (0x5a9143, 0x5a930d). The slot is one number for the whole game, set by the last class or script that set it. `WeaponName`
  looks the gun up among the loaded weapons and stores it in the slot, an empty slot if there is none. So a script gives a unit
  another gun with `SetClassProperty(unit, "WEAPONSECTION", 1)` and then `SetClassProperty(unit, "WeaponName", gun)`.
  Soldiers that spawn afterwards should have it. (Not seen in a match yet.)

## Ways to do it

| | How | Good for | Unknown |
| --- | --- | --- | --- |
| **A. New gun** | Load a child of the old gun with other values after the sides, then give it to the unit as above | one unit or army | whether the swap works, and the gun's name on the HUD |
| **B. Load first** | Load a changed `com_...` parent under its own name before the sides | every gun of that kind | effects and textures the parent names |
| **C. Edit the side files** | Change the values in every copy, in the player's own files | anything | nothing about loading, but it replaces BFX's files |

A needs no models or textures, so nothing of BFX's is shipped. Start with it.

## Built so far (December 19, 2026)

Method A, as `bf2_haxe/examples/weapon` with `bf2lib.ScriptMod` / `Match` and `bf2_tools/weapons.py` (first as a separate `matchlib`, `guns.json` and `weapon_test/build.py`; moved into `bf2lib` and `bf2_haxe/build.py` on December 19, 2026). **Confirmed in the game (December 19, 2026, BFX clones):** the unit took the new gun, with a 5-round clip and 1,000 damage per shot. The gun's name was missing in the menu: the game looks up `weapons.<class name with its first two _ as dots>`, and `weapons.py` now writes that text (the gun's `label`) into the gun file. Not yet seen: the stock clones, and the new name text.

- The script runs from `user_script_N` and waits for the mission's first `AddUnitClass`, when all sides are read. A hook on `ReadDataFile` tells whether BFX's or the stock clones are in the match, because a gun file whose parent is not loaded most likely crashes the game.
- The build checks that every parent is in the side file, that no name is taken and that an ordnance comes before its weapon.
- Open: the name text, the stock clones, and what the other repaints (501st and so on) need. The HUD shows no icon for the rifle, as the original has no `IconTexture`.

## What the library needs (was)

1. A writer for `wpnc` and `ordc` chunks: done, `../bf2_tools/weapons.py`.
2. `gen_names.py` also listing weapons: done, `...Weapons` files for `bf2lib` and `bfxlib`.
3. Haxe types for a changed gun and for giving it to a unit: done, `ScriptMod.gun(...).giveTo(...)`.
4. A build for `user_script_N.lvl`: done, `bf2_haxe/build.py` builds a `ScriptMod` project.
5. In the simulator: `../bf2_tools/sim_match.lua` plays matches (what is read, when); that a parent is loaded before its child is checked at build time by `weapons.make`.

## Test first (this is `bf2_haxe/examples/weapon`)

One gun, the BFX clone rifle: child ordnance with damage 1000, child weapon with a clip of 5, given to `rep_inf_ep3_rifleman`.
The clip shows on the HUD and the damage in one shot. Then the same for the stock clone, on a second map.

Repainted units are classes of their own and need the swap too. Online, everyone needs the same version.

This also answers the weapon question in `bfx-cis-balance.md`: the droideka's shield and gun need one of these ways.
