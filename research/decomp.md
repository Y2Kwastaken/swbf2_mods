# The game's source, as the community rebuilt it

<https://github.com/Gametoast/swbf2decomp> (looked at in December 2026). Clone it into `mods/swbf2decomp`; `lab where` reads it there. Nothing of it is in this repo.

**It is made from the same program that we play**: the Steam `BattlefrontII.exe` with sha256 `3bfdb0931885de776126957aa4883b691fc391b58126ff639e36592309d75e90`. Every function names its address
(`// FUNCTION: SWBF2 0x00663970`), and so do the globals. By its own count 99.4% of the functions are written and 96% of the code matches. Every address that we had found by hand before was right in it.

## What it is good for

- **Answers instead of experiments.** Why did the Heavy's launcher never use a round? `WeaponClass::PostReadInit`: with `AmmoPerShot` 0 a shot takes nothing. Why does a bot not
  spawn by script? `Character::Spawn` returns when `AllowAISpawn` is off. Before, such a question meant reading machine code.
- **What a property does**, and which exist: search for its name in `src/Battlefront2/Source`. What a Lua function really takes: `LuaCallbacks_*.cpp`.
- **Freezes and crashes**: `lab where <log>` turns addresses into function names.
- **Hooks**: our DLLs and the lab's need an address, the arguments and the fields of a class. All are there.

## What it is not

- Not a new program for us to hand out. It says itself that it is not finished and may have faults online; it needs Visual Studio 2013, and everyone in a match would need it.
- Not proof: 4% differs. For something that matters, check the bytes in the program too.

## Useful places

| Address | |
| --- | --- |
| 0x726e00, 0x726e50 | `PblHashTableCode::_Find` and `PblHash`: nearly everything with a name is looked up here |
| 0x5382a0 | `GameSound::SetID`: a sound that is not found is type 0, silent |
| 0x663970, 0x663af0 | `UnitController::UpdateHighLevel`, `UpdateLowLevel`: a bot thinks. Returning at once makes all bots stand still |
| table 0x797178, slot 2 | `ChaseCamera::SetupCamera`; 0x6cbef0 `RedCamera::SetMatrix` |
| 0x8eed8c, 0x93ebdc, 0x1ebd144, 0x99e80c, 0x9a0a2c | textures, models, effects, animations, skeletons (the hash table is 4 bytes further) |
| 0x1f6df0c | `StringDB`: numbers back to names, for what has been read as text |
