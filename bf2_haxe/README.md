# Haxe for Battlefront II (2005)

Write missions in [Haxe](https://haxe.org) instead of Lua. Typos, a hero from the
wrong side file or swapped arguments are compile errors, not a crash on loading.

```haxe
class MyMission extends Mission {
	public function init() {                 // ScriptInit
		Sides.bfxRep.load([rep_hero_yoda]);  // only classes that are in that file
		Game.SetHeroClass(One, BfxRep.rep_hero_yoda);
	}

	public function postLoad() {             // ScriptPostLoad
		Events.OnObjectKillName((object, killer) -> Game.ShowMessageText("my.text"), "console");
	}
}
```

`examples/taris` is a full mission pair (both BFX eras on Dark Times' Taris).

## Building

Needs Haxe 4.3, Python 3, Wine and the Mod Tools; with `luajit` each mission is also
tried out before packing. Run `modern_shell_ui/build.sh` once first, it sets Wine up.

	./build.py examples/taris             # makes examples/taris/build/addon/BHX
	./build.py examples/taris --install   # and copies it to the game
	./build.py examples/taris --check     # quick: compile and try out only

Paths go in `build.local`:

	BF2_MODTOOLS="$HOME/BF2_ModTools"
	SWBF2_GAMEDATA="/path/to/GameData"

## A new project

Copy `examples/taris`, then:

1. `addon.json`: your own `id` (addon folder), `script` (name of the shared script),
   and `maps`. Each map needs an unused 3-4 character id, its menu name, eras
   (`c` `g`, or `a` `b` with BFX) and modes (`con`, `ctf`, `1flag`, ...).
   `needs` lists other addons that must be installed. With BFX units set `bfx_names`,
   or some keep their stock names. `text` holds your own lines: `{ "my.text": "Hello" }`.
2. `src/Main.hx`: one `Missions.add("IDera_mode", new YourMission())` for each.
3. If the project sits elsewhere, fix the `lib` path in `build.hxml`.

Open the project folder in VS Code with the Haxe extension for completion.
The build only makes scripts and menu text. Map, sound and side files of your own go
in the addon's `data/_LVL_PC` and are read as `"dc:MAP\\MAP.lvl"`.

## What is in lib/bf2

| File | |
| --- | --- |
| `Game.hx` | the game's mission functions, under their own names |
| `Events.hx` | `On...` / `Release...` with the right callback arguments |
| `Types.hx` | teams, eras, timers, characters, objects, ... |
| `Objectives.hx` | the stock conquest, CTF, one-flag and deathmatch scripts |
| `Army.hx`, `Sounds.hx` | a team's units; the sound setup every mission repeats |
| `names/` | every class in the stock and BFX side files (generated) |

After a side file changes, or to list a map's command posts:

	python3 -I tools/gen_names.py <GameData>
	python3 -I tools/gen_names.py --posts MyPost map.lvl map_conquest

A function that is missing from `Game.hx` can be added there in one line, or called with
`untyped __lua__("TheFunction({0})", value)`. Use `UnitClass.named("x")` for your own units.

## Good to know

- The game runs Lua 5.0. Haxe writes 5.1, so `tools/lua50.py` converts the result
  and `tools/shim.lua` adds the missing functions. Bit operations (`&`, `<<`) are not
  available and stop the build.
- Numbers are 32-bit floats: whole numbers are exact up to about 16 million.
- Regular expressions (`EReg`), files and threads do not work in the game.
- `__lua__` code sees the project's own globals; write `_G.Name = ...` to set one
  the game should see.
- A Lua error in the game's log names `<script>:<line>`; look in `build/scripts/`.
