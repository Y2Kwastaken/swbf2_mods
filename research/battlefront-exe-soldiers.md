# BattlefrontII.exe: soldiers, keys and memory pools

December 19, 2026. Read from a disassembly of the Steam program (base 0x400000, not encrypted), to find out why the BX Captain threw
grenades with the reload key. Network code is in `netfix/NOTES.md`, guns and `SetClassProperty` in `weapon-modding.md`.
**Seen** means it was also seen in the running game; the rest is only read.

## Which keys a soldier gets

1. **Section 1 picks the key settings.** Each frame `PlayerController::Update` (0x61a2b0) asks the weapon of the first slot
   `IsMelee` (0x61a388 to 0x61a3ba). Yes: the Jedi keys (mode 3, 0x61a40e). No: the soldier keys. **Seen**: with the sword first, the Captain had no gun
   to reload and Jedi keys. The profile keeps five sets: 0 soldier, 1 vehicle, 2 flyer, 3 Jedi, 4 turret.
2. **The order of the sections picks the key of each weapon.** When a soldier is made, a loop (0x4dedc0) goes through its
   `WEAPONSECTION`s and gives each a trigger:
   - channel 0 (main weapons): the fire key;
   - channel 1 (grenades, gadgets): the grenade key, **unless a `melee` weapon of channel 0 came earlier in the list**; then the
     reload key, which is the "use power" key of a Jedi.

   The loop sets a flag on the soldier at a melee weapon (0x4deed5, soldier + 0x472 bit 0) and reads it for each later weapon (0x4dedd2).

**So a soldier with a gun and a sword lists: gun, grenades, sword.** Everything keeps its normal key, with the sword in hand too. No patch to the
program is needed. **Seen** on the BX Captain.

Tried and wrong: `ForceMode` (about the camera), taking the inherited knife away, and the idea that channel 1 cannot fire
beside a sword (it did, on the reload key).

## Where things are

| | |
| --- | --- |
| 0x7ad808 | vtable of `PlayerController`; + 4 is what it controls, for a soldier `EntitySoldier` + 0x240 |
| 0x79d114, 0x79cf2c | vtables of `EntitySoldier`: main, and the controllable part at + 0x240 |
| Controllable + 0x4e0 | its weapons, 8 of them; + 0x500 is the selected one of each channel (2 bytes) |
| Controllable + 0x200 | its class; class + 0x768 the weapon classes, + 0x788 the channel of each, + 0x790 how many |
| Controllable + 0x38, + 0x3c, + 0x40 | triggers: fire, grenade, reload. Other buttons follow up to + 0x64 (not all known) |
| weapon vtable + 0x54 | `IsMelee`: 0x687c40 says yes (`WeaponMelee`), 0x677740 no (every other) |
| 0x43a950 | sets a trigger to pressed or not |

While the flag is set, a soldier's code clears the reload trigger in several movement states (0x4e9e60, 0x4eb411...), next to the fire and
grenade triggers. What else the flag changes was not followed.

## Memory pools

`SetMemoryPoolSize` is only the size most pools start with. One that runs out takes another block from the heap (0x6dc370, growth in pool + 0x38), and
gives nothing back only when the heap is full.

**The `Combo` pools do not grow.** Their code asks "used >= size?" before each one (0x4756a5, 0x475d00, 0x475d20, 0x475d80; used is pool + 0x3c, size + 0x34) and
gives nothing when full. A soldier's sword then has a combo without states, and the game crashes the moment that soldier spawns: access violation at
**0x68bc6e**, reading 1c. The sizes when a mission sets none: Combo 32, State 100, Transition 85, Condition 70, Attack 120, DamageSample 1200.
- Seen 2026-12-22 on Mustafar (`mus1a`, BFX Clone Wars): five BFX Clone Wars Conquest missions set no `Combo` sizes (Death Star, Endor, Kamino, Mustafar,
  Naboo). BFX alone fits. With BFX CIS Plus's own file the pools are full (State 100/100, Transition 85/85), and Darth Maul, the last to be read, has no
  combo: a crash each time he spawns. BFX CIS Plus 1.2.2 makes room in every match (`ScriptMod.roomForCombos`), and the build refuses a `ScriptMod` with
  units of its own that does not.
- Mustafar with the fix: Combo 7, State 120, Transition 105, Condition 78, Attack 115, DamageSample 1478. The room (`Pools.hx`): 50, 650, 650, 650, 550, 6000.

## How it was read

`objdump -d -M intel` of a copy of the program, then by hand from the class names that its RTTI keeps. The program in `GameData` was never changed.
A patch would have had to go in a DLL, find its place by byte pattern, and act on one class only.
