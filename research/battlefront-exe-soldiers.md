# BattlefrontII.exe: soldiers, keys and memory pools

Read from a disassembly of the Steam program (base 0x400000, not encrypted). Network code is in `netfix/NOTES.md`, guns and
`SetClassProperty` in `guns-and-units.md`.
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

`ForceMode` has nothing to do with it: that is about the camera.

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
- **Seen** on Mustafar (`mus1a`, BFX Clone Wars): five BFX Clone Wars Conquest missions set no `Combo` sizes (Death Star, Endor, Kamino, Mustafar,
  Naboo). BFX alone fits. With the BX Captain's sword the pools were full (State 100/100, Transition 85/85), and Darth Maul, the last to be read, had no
  combo: a crash each time he spawned. `ScriptMod.roomForCombos` makes room in every match, and the build refuses a `ScriptMod` with units of its own without it.
- The room it makes (`Pools.hx`): Combo 50, State 650, Transition 650, Condition 650, Attack 550, DamageSample 6000. The most that any of the pack's 175
  missions uses: 11, 213, 182, 139, 185, 1650.

## A soldier in memory

Used by `bf2 lab try` and `lab drill` (`bf2/internal/lab/dll/player.c`). Steam program, base 0x400000. Seen to fit in every unit of the drills.

| Where | What |
| --- | --- |
| `*0x1e579a0` | the match's Lua state; `lua_pushcclosure` 0x69bf30, `lua_pushstring` 0x69c080, `lua_settable` 0x69c3d0 |
| `*0x1e30334` + i * 0x1b0 | the characters, `*0x1e30330` of them: + 0x148 the body (Controllable), + 0x130 is 0 or more for a human |
| body + 0xe8, + 0xec, + 0xf0 | the direction it aims (the body's own angle does not follow it) |
| body + 0x4e0 | a soldier's list of weapons; in a droideka it is elsewhere, so look for pointers whose + 0x6c is the body |
| list + 0x20, + 0x21 | the chosen weapon of channel 0 and 1 |
| entity + 0x144, + 0x148 | health and its maximum |
| weapon + 0x64, + 0x6c | its class (the name through 0x652030), its owner |
| weapon + 0x88 | rounds: first the clip's size, + 0xc spare clips, + 0x10 what is left as a part of a clip |
| weapon + 0x8c | heat: + 4 what is left, + 8 bit 0 too hot |
| weapon + 0xb0, + 0xb4, + 0xb8 | state (0 idle, 1 and 2 fires, 3 charges, 4 reloads, 5 too hot, 6 no rounds), time in it, its length |

The default keys are set at 0x4014d0. In a profile an entry is at 0x4e + 6 * (43 * mode + function), with the modes soldier, vehicle, flyer, Jedi, turret.

**Sound**: the game mixes effects into one looping 48 kHz stereo buffer itself; music, ambience and voices have buffers of their own. Its sound thread looks at the write
cursor about every 25 ms and fills one round ahead.

## How it was read

`objdump -d -M intel` of a copy of the program, then by hand from the class names that its RTTI keeps. The program in `GameData` was never changed.
`netfix/re/xref.py` and `dref.py` find where a text or an address is used.
