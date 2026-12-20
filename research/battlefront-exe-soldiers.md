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

`SetMemoryPoolSize` is only the size a pool starts with. One that runs out takes another block from the heap (0x6dc370, growth in pool + 0x38), and
gives nothing back only when the heap is full. So a size that is too small is **not a likely cause of a crash**.
Five BFX Clone Wars Conquest missions set no `Combo` sizes at all (Death Star, Endor, Kamino, Mustafar, Naboo); Kamino ran a whole match with the Captain's
extra combo.

## How it was read

`objdump -d -M intel` of a copy of the program, then by hand from the class names that its RTTI keeps. The program in `GameData` was never changed.
A patch would have had to go in a DLL, find its place by byte pattern, and act on one class only.
