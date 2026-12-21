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

`examples/taris` is a full mission pair (both BFX eras on Dark Times' Taris);
`../dt_bfx_addon` is a whole addon with 26 missions on 13 maps: `DarkTimesAddon.hx` (what is
in it), `Maps.hx` (the maps) and `DarkTimesNames.hx` (names of files, posts and so on).
`../conversion_lite` has 21 maps of its own, with stock and BFX eras.

## Building

Needs Haxe 4.3, Python 3, luajit, Wine and the Mod Tools. Each mission is tried out
before packing. Run `vanilla_plus_menus/build.sh` once first, it sets Wine up.

	./build.py examples/taris             # makes examples/taris/build/addon/BHX
	./build.py examples/taris --install   # and copies it to the game
	./build.py examples/taris --check     # quick: compile and try out only
	./build.py examples/taris --dist      # and zips it, with README.txt, into dist/

Paths go in `build.local` at the root of the repo (one file for every project; the environment works too):

	BF2_MODTOOLS="$HOME/BF2_ModTools"
	SWBF2_GAMEDATA="/path/to/GameData"

## Words

The game's own, used everywhere here:

| | |
| --- | --- |
| addon | a folder in `GameData/addon`, such as `BDX` |
| map | an entry in the map list; its id has 3-4 letters or digits, such as `TIS` |
| era, mode | `CloneWars` is `c` in mission names, `Conquest` is `con` |
| mission | the script for one map, era and mode: `TISa_con` |
| side | a `.lvl` file with units, such as `rep.lvl` |

## A new addon

One project makes one addon. Everything about it is in its Addon class:

```haxe
class MyAddon {
	static function main() {
		final addon = new Addon("ABX", {title: "My Addon", version: "0.1", needs: ["BDT"]});

		// a new map in the list
		addon.addMap("ABC", "My Map", "What the menu says about it.")
			.mission(CloneWars, Conquest, new MyCloneWars())
			.mission(CivilWar, Conquest, new MyCivilWar());

		// more eras for a map of the game or of a needed addon
		addon.extendMap("tat2").mission(CloneWars, Hunt, new MyMosEisley());

		// only another color in the map list (0 to 255 each)
		addon.extendMap("spaA").color({red: 173, green: 216, blue: 230});

		addon.text("my.text", "Hello");
	}
}
```

### A Conquest mission

`ConquestMission` does everything the stock missions repeat (memory, sounds, music, teams,
the objective). You say which map and which two armies, attackers first:

```haxe
static final mosEisley:ConquestMap = {
	files: AddonFiles.game,          // or new AddonFiles("BDT"), or AddonFiles.own
	file: "TAT/tat2.lvl",
	layer: "tat2_con",
	posts: ["cp1", "cp2", "cp3", "cp6", "cp7", "cp8"],
	planet: MosEisley,               // unit sounds and music
	camera: () -> Game.AddCameraShot(0.974338, -0.222180, 0.035172, 0.008020, -82.664650, 23.668301, 43.955681),
};

new ConquestMission(mosEisley, StockArmies.empire(imp_hero_bobafett), StockArmies.alliance(all_hero_hansolo_tat))
```

With BFX units use `BfxConquest` and `BfxArmies`:

```haxe
new BfxConquest(Maps.taris, BfxArmies.legion41(), BfxArmies.droids({hero: cis_hero_zam}))
```

- The map can also have `skies`, `sounds`, `loadingScreen`, `ceiling`, `units`, `start`
  (runs when the battle begins) and more; see `ConquestMap`.
- Your own army is an `Army`; `examples/taris/src/TarisCloneWars.hx` has two.
- Vehicles, only if the map has spots for them. The first line is enough if the map names
  the vehicles itself; `vehicleAt` puts another one on a spot:

```haxe
new BfxConquest(...)
	.vehicles(() -> BfxSides.rep.load([rep_hover_fightertank]))
	.vehicleAt("com_item_vehicle_spawn10", Republic, BfxRep.rep_hover_fightertank)
```

For other modes, or full control, write a class that extends `Mission`.

### Names instead of strings

Nothing checks a string until the build tries the mission out. Names you use more than once
are better kept together as an `enum abstract`: you get completion, and a typo is a compile
error. With `to String` they work wherever a string does:

```haxe
enum abstract MapId(String) to String {
	var Sullust = "SJC";
	var Taris = "TIS";
}

addon.extendMap(MapId.Taris)
```

`../dt_bfx_addon/src/DarkTimesNames.hx` does this for all of Dark Times' names. Do not reuse
the name of a type in the library, such as `SoundBank`: the later import wins.

### Steps

1. Copy `examples/taris` and rename `TarisAddon` (also in `build.hxml`). It is a `BfxAddon`;
   use `Addon` if you do not want BFX units.
2. Give the addon a folder name nobody else uses, then add its maps and missions.
3. If the project sits elsewhere, fix the `lib` path in `build.hxml`.

`needs` lists other addons whose files you read; without them the maps stay out of the
menu. The build makes `addme.script`,
`mission.lvl` and `core.lvl` from this and stops on a missing file, command post or map.

For VS Code (Haxe extension) also add the project's `src` folder to `editor.hxml`, which
covers all projects at once, and run "Haxe: Restart Language Server". Without it there is
no completion, or you get "Type not found". Class names must differ between projects.

Import the whole file, `import bf2lib.Types;`, not one type from it: `Conquest`, `Republic` and
the like are only suggested when they are imported, even though the code builds without.

The build only makes scripts and menu text. Map, sound and side files of your own go
in the addon's `data/_LVL_PC` and are read with `AddonFiles.own.read("MAP/MAP.lvl")`.

## What is in lib/bf2lib

Only the stock game:

| File | |
| --- | --- |
| `Game.hx` | the game's mission functions, under their own names |
| `Events.hx` | `On...` / `Release...` with the right callback arguments |
| `Types.hx` | teams, eras, timers, characters, objects, ... |
| `Objectives.hx` | the stock conquest, CTF, one-flag and deathmatch scripts |
| `ConquestMission.hx`, `StockArmies.hx` | a whole Conquest mission from a map and two armies |
| `LandMission.hx` | what `ConquestMission` is built on: vehicles, walkers, `locals` (a third side, such as Wookiees) |
| `Army.hx`, `Sounds.hx` | a team's units; the sound setup every mission repeats |
| `MenuMod.hx` | a mod that is the main menus' script: `new MenuMod("my_menus", {title: "My Menus"})` |
| `Addon.hx`, `Mission.hx` | what the addon holds, and one mission |
| `AddonFiles.hx` | reads another addon's files: `new AddonFiles("BDT").read("TIS/TIS.lvl", "TIS_conquest")` |
| `Pools.hx`, `Regions.hx` | memory sizes for land maps; code that runs when somebody enters a region |
| `Hooks.hx` | `Hooks.after("custom_ShowHideEra", screen -> ...)` runs your code after one of the game's own functions, `redirect` changes what it is given. `around` gets the whole call: all it is given, what it gives back, and `skip()` to run yours instead. `share` makes yours callable from Lua. The menus and the matches both use it |
| `Call.hx`, `LuaValues.hx`, `Log.hx` | what `Hooks.around` gives you; `Log.print(text)` |
| `Match.hx` | for a script that runs in every match: a match does not guess which map it is on (a sound bank or loading screen says nothing sure; see `ScriptMod.patchMission`); `Match.whenUnitsLoaded(() -> ...)` runs once in each, when the first team gets a unit class; `Match.wasRead(Sides.rep, Rep.rep_inf_ep3_rifleman)` says whether the mission read it |
| `ScriptMod.hx` | a mod that is a script run in every match (no maps), from `user_script_N.lvl`; see below |
| `names/` | every unit and weapon in the stock side files, with its in-game name (generated). `...Parts` are repaints and packs: they can be loaded, not put on a team. `...Weapons` are the guns of that file |

### ScriptMod and guns

```haxe
final mod = new ScriptMod("my_mod", {title: "My Mod", version: "0.1"});
mod.gun(BfxSides.rep, BfxRepWeapons.rep_weap_DC_15_Blaster_Carbine,
	{name: "rifle", label: "My Rifle", damage: 1000, clip: 5}).giveTo(BfxRep.rep_inf_ep3_rifleman);
```

`./build.py <project>` makes the script, a file for each gun and the loaders for `user_script_11` to `20`, plays simulated matches against
the script, and with `--install` / `--uninstall` puts it in the game and takes it out. A gun is a copy of an old one with a few values
changed (`../bf2_tools/weapons.py` writes the file); `SetClassProperty` cannot change a gun's values, only give a unit another gun. The build stops when the
units that get the gun do not carry its parent (the game would crash), or a name is taken. A gun is read only in a match that read one of its units.
The same class in stock and BFX is two guns, each from its own side file (`Sides` / `BfxSides`).

`--dist` zips the mod for others: installers for Windows and Linux (`../bf2_tools/installer`), the files, a loader for every number, and the project's
`README.txt` up to a line that starts with `DEVELOPMENT`.

What else a `ScriptMod` can do; `../bfx_cis_plus` uses all of it:

| | |
| --- | --- |
| `mod.unit(side, unit, {health: 450, speed: 8})` | changes values of a unit class |
| `mod.pack("bx", BfxSides.cis)` | a side file of the mod's own, from the sources in `assets/bx/`: `models/*.msh`, `animations/<bank>/*.msh`, `combos/*.combo`, `textures/*.png` |
| `mod.shot(...)`, `mod.weapon(...)`, `mod.newUnit(...)` | new classes in that file, each a copy of one of the game's with some values said again |
| `mod.patchMission("BFX", "cor1a_con", BfxSides.cis, {swap: [swapUnit(...)], read: [...], packs: [pack]})` | changes a mission of another addon, in its compiled script, when the mod is built: another class where it names one, more names in its read of a side file, a file of the mod read after it. The build writes the addon's `mission.lvl` with the changes (the installer keeps the original in `GameData/mod_backups`, and checks its hash) |
| `mod.announce("BFX_CIS_PLUS", [pack])` | sets a global at the start of each match, only if those files exist: other mods ask `bfxlib.CisPlus.installed()` and use its classes when it is there, and fall back when not |

Things the build cannot check, learned from playing:

- A new gun needs `HUDTag` set to a gun the HUD knows, or its picture fills the screen.
- With a gun and a sword on one unit, the sword's `WEAPONSECTION` goes last, or the grenades move to the reload key.
- A charged weapon repeats `OrdnanceName`, `EnergyDrain` and `NEXTCHARGE`: say all of them again, in order, to change one.
- An animation bank only needs what differs; the game uses its human animations for the rest, if the bones are the same.

## What is in lib/menulib

For the main menus, which run in the same Lua as missions. It covers
changing screens that already exist, screens of your own under the game's tabs, buttons
and pop-up windows. `../vanilla_plus_menus/haxe` uses it; `SettingsPage.hx` there is a
whole screen to learn from.

| File | |
| --- | --- |
| `Element.hx`, `Text.hx`, `Image.hx` | what is on a screen: `moveTo`, `visible`, `setClickArea`, `setTexture`, `Text.create({...})` |
| `Button.hx`, `TextBox.hx` | `Button.create({tag, x, y, width, height})`; its clicks arrive at the screen with its tag |
| `Screen.hx`, `Group.hx`, `ScreenName.hx` | `Screen.create({section, tabs, tab})`, then `screen.center.add(name, ...)` for what is on it and `screen.add(name)`. For every screen: `onEnter`, `onExit`, `onUpdate`, `onClick`, `onKey`, `onLeftRight`: your code next to the screen's own. `Screen.open(InstantAction)` goes to one |
| `ListPopup.hx`, `TextPopup.hx` | windows to choose from a list or type something: `popup.choose(title, names, 0, choice -> ...)`, `popup.ask(title, "Save", text, answer -> ...)` |
| `LuaList.hx`, `LuaMap.hx`, `LuaValue.hx` | the game's own tables: lists that start at 1, named entries, and 1 / nil for yes / no |
| `MenuFunctions.hx` | the game's menu functions, under their own names, and its windows and lists |

To use the parts of someone else's screen, describe them in an `extern class`, with the
real name in `@:native`. Only the names and types, no code; see `PatchMenus.hx` there.

A project without an `Addon` is compiled with `../bf2_tools/haxelua.py <project> <out.lua>`.

## What is in lib/bfxlib

For addons that use units of Battlefront Extreme 2.2. It only holds names; players need
BFX itself. Leave it alone and your addon has nothing to do with BFX.

| File | |
| --- | --- |
| `BfxAddon.hx` | use it in place of `Addon`: it needs BFX and gives the units BFX's names. Also has the eras `BfxCloneWars` (`a`) and `BfxCivilWar` (`b`) |
| `MixedAddon.hx` | for maps with both stock and BFX eras: players without BFX get them with the stock eras only |
| `BfxConquest.hx`, `BfxArmies.hx` | a Conquest mission with BFX units, and the armies from BFX's own missions |
| `Bfx.hx` | the rest a mission with BFX units has to set up |
| `names/` | BFX's units: `BfxSides.rep.load([rep_hero_yoda])`, `BfxRep.rep_hero_yoda` |

Another mod can get a library of its own next to it in the same way.

After a side file changes, or to list a map's command posts:

	python3 -I ../bf2_tools/gen_names.py <GameData>
	python3 -I ../bf2_tools/gen_names.py --posts MyPost map.lvl map_conquest

A function that is missing from `Game.hx` can be added there in one line, or called with
`untyped __lua__("TheFunction({0})", value)`. Use `UnitClass.named("x")` for your own units.

## Files of another mod

An addon can carry files of another mod, if its authors allow it. Name the folders they are in:

    new Addon("CVL", {copyFrom: ["../mods/ConversionPack/app/addon/BF1/data/_LVL_PC"]});

Whatever the missions read with `AddonFiles.own` is then copied from there, with only the layers they name and
without the uncompressed copies of textures (`../bf2_tools/assets.py`). Names of the copied vehicles come along.

Vehicle spots in a copied map can get another vehicle, for that side. The missions then load that one:

    addon.replaceVehicle(Republic, "rep_fly_v19", BfxRep.rep_fly_vwing);

`../conversion_lite` works like this; its `Replacements.hx` has the whole table.

## Kinds of project

`build.py` asks the compiled script what it is (it runs `main` once against a simulated game):

| `main` makes | Builds |
| --- | --- |
| `Addon` | an addon folder: maps, missions, text (`--install`, `--dist`) |
| `ScriptMod` | a script for every match and its guns, with loaders for `user_script_11` to `20` (`--install`, `--uninstall`, `--dist`) |
| `MenuMod` | the main menus' script and loaders for `custom_gc_11` to `20`. The release (HUDs, DLL, installers) is made by `vanilla_plus_menus/build.sh` |

## What is in ../bf2_tools

The build's own parts are there, next to the tools for reading files (`README.md` there).

| File | |
| --- | --- |
| `haxelua.py`, `lua50.py`, `shim.lua` | Haxe to Lua the game can run |
| `sim.lua` | the simulated game that tries each mission out |
| `assets.py` | copies and trims files of other mods |
| `gen_names.py` | writes `names/` from side files, or lists command posts |
| `sim_match.lua` | plays matches against a `ScriptMod` for `build.py` |
| `units.py`, `modl.py`, `anims.py`, `combos.py`, `textures.py` | write and read units, models, animations, combos and textures for `ScriptMod.pack` |
| `installer/` | the installers that `--dist` puts in a `ScriptMod`'s zip |
| `weapons.py` | writes files of new guns for `ScriptMod`; `weapons.py show <side.lvl> <gun>` shows a gun and its parents with their values |
| `modtools.py` | the settings (`build.local`), the Wine prefix, and ScriptMunge / LevelPack |
| `slots.py` | the loader files for `custom_gc_N` and `user_script_N`, free number, uninstall |
| `lvl.py` | chunks, names as numbers (`fnv`), finding a file whatever its case |
| `check_names.py` | confirms that the functions in `Game.hx` and `Events.hx` exist in the game |

`lvlscan.py`, `luaread.py` and `dis50.py` there read the game's files; the build takes the addon's text from `lvltext.py`.

## Good to know

- The game runs Lua 5.0. Haxe writes 5.1, so `../bf2_tools/lua50.py` converts the result
  and `../bf2_tools/shim.lua` adds the missing functions. Bit operations (`&`, `<<`) are not
  available and stop the build.
- Numbers are 32-bit floats: whole numbers are exact up to about 16 million.
- Regular expressions (`EReg`), files and threads do not work in the game.
- `__lua__` code sees the project's own globals; write `_G.Name = ...` to set one
  the game should see.
- A Lua error in the game's log names `<script>:<line>`; look in `build/scripts/`.
- The Mod Tools' `luac` stops at **100 local variables in one function** (`too many local variables (limit=100)`), which `--check` (luajit)
  does not see: only a full build, or `wine ~/BF2_ModTools/ToolsFL/bin/luac.exe -o out.luac build/scripts/<file>.lua`, shows it. `final`s
  inside an anonymous function in a long list (the map lists of `conversion_lite` and `dt_bfx_addon`) become locals of the function around
  it: put them in a static helper function.
- `LandMission.vehicles(...)` sets the `CommandWalker` pool for six-legged walkers and, in Civil War eras, four-legged ones (AT-ATs are command
  walkers); `vehicleAt` puts a vehicle on a map's spot for one side (team 1 is ATK, team 2 DEF in Conquest).
