---
name: swbf2-modding
description: Everything learned so far about modding Star Wars Battlefront II (2005, "Classic") on PC - its Lua 5.0 scripts, the unofficial 1.3 patch, the menus, widescreen, missions and addons, .lvl files, the Mod Tools under Wine, the Haxe pipeline in bf2_haxe, the proxy DLLs, and how to test. Use it before changing anything in this repo or answering questions about how the game, its menus, maps, eras, sides, HUD or online play work.
---

# Modding Star Wars Battlefront II (2005)

What was learned while building this repo. Most of it was seen in the running game or read from the game's scripts;
what is only likely says so. The game is the Steam/GOG PC version with the unofficial 1.3 patch, r129, run through Proton.

`GameData` below is the folder with `BattlefrontII.exe`. The README in each folder says how to build and use it,
`netfix/NOTES.md` has the network findings.

## What is in the repo

| Folder | Addon id, or where it goes | |
| --- | --- | --- |
| `Taskfile.yml` | | the one way to build, check, install and release: `go-task` lists it (`task` outside of Fedora), see `README.md` |
| `bf2_haxe` | | Haxe library, and examples |
| `bf2` | | the Go program behind the Taskfile: builds, install rules, releases, and looking inside files (`bf2 show`); its `README.md` lists the packages |
| `modpack` | `Battlefront Plus Pack` | Inno Setup installers (a main release and patches) for all of these plus BFX 2.2 and Dark Times II; see `modpack/README.md` |
| `conversion_lite` | `CVL` | 21 land maps of the Conversion Pack, Conquest, stock and BFX eras |
| `bf2_haxe/examples/weapon` | `user_script_N.lvl` | test mod: a new gun for the clone rifleman, stock and BFX (seen working for BFX clones) |
| `bfx_cis_plus` | `user_script_N.lvl`, BFX's `mission.lvl` | BFX's CIS rebalanced, two new BX droids with their own models (played) |
| `last_stand` | `user_script_N.lvl` | a team is not beaten while a human on it is alive (see *How a match is lost*) |
| `death_watch` | `DWM` | Death Watch against the Republic on nine maps, with its own units, voices and sounds, all built from sources; not in the pack (played) |
| `lab` | | the real game off screen, a Go program of its own for any mod: `drill`, `look`, `try`, `sim`, `play`, `where`; its `README.md` says which finds what |
| `research/` | | `bfx-cis.md`: BFX's droids, its line-ups and where the armies stand; `guns-and-units.md`: what a unit and a gun are made of; `bots-and-weapons.md`: how bots choose a weapon; `battlefront-exe-soldiers.md`: keys, slots and memory pools in the program; `decomp.md`: the community's source of the game |
| `dt_bfx_addon` | `BDX` | BFX eras on 13 Dark Times II maps (`BDT`) |
| `vanilla_plus_menus` | `custom_gc_N.lvl`, `dinput8.dll` | menus |
| `netfix` | `dsound.dll` | online fixes |
| `mods/` (not in git) | | unpacked copies of other people's mods, read by builds |

## Words

Use the game's own: **addon** (a folder in `GameData/addon`), **map** (an entry in the map list, id of 3-4 characters),
**era** and **mode** (`c`/`g`, `con`/`ctf`/`hunt`...), **mission** (the script for one map, era and mode: `TAT2c_con`),
**side** (a `.lvl` with units), **shell** (the main menus). The game has no concept of a "mod".

## Lua in this game

- **Lua 5.0.2**, numbers are 32-bit floats: whole numbers are exact only up to 2^24.
- No `#`, `%`, `...` as a value, `string.match`, `string.gmatch`, `select`, `math.fmod`, `math.huge`. Use `table.getn`,
  `math.mod`, the `arg` table (with `arg.n`), `string.find`, `string.gfind`.
- At most 32 upvalues, and **100 locals per function**: the game could take 200, but the Mod Tools' `luac` (ScriptMunge) stops with
  `too many local variables (limit=100)`. `go-task <mod>:check` does not see it (it only runs luajit): run `wine ToolsFL/bin/luac.exe -o out.luac file.lua`
  on the munged script, or a full build. Haxe turns `final`s inside an anonymous function in a big list into locals of the function around
  it, so keep per-map lists in static helper functions (`Rides.concordDawn*`).
- `for k, v in t do` (no `pairs`) works and the game's scripts use it.
- **List lengths are remembered.** `table.insert` / `table.setn` store the length, and `table.getn` trusts it from then on.
  The game and many mods append with `t[table.getn(t) + 1] = x`, which does not update it. So one `table.insert` into a
  list others append to makes their entries overwrite each other. This hid 12 of 13 maps once: never `table.insert` into
  `sp_missionselect_listbox_contents` / `mp_missionselect_listbox_contents`, and never hand the game a list with an `n` field.
- Pass variable arguments on with `unpack(arg)`. Padding a call with extra nils crashed the game at startup
  (`ScriptCB_DoFile`).
- The scripts cannot open files: `io` exists, `io.open` is nil. Saving needs a DLL (`vanilla_plus_menus/src/dll`).
- `print` goes nowhere in the normal game, see *Testing*.
- A script error while a file loads stops that file only. The game carries on without the rest of it.
- The shell and a match are separate Lua states. The shell's is made anew after every match, so globals do not survive
  one; `ScriptCB_GetGameRules()` still says what was just played (`instantaction`, `metagame`, `campaign`, `mp`).

## Files

- A `.lvl` is a tree of chunks: 4 character tag, little-endian size, body, padded to 4 bytes. `scr_` is a compiled script
  (`NAME`, `INFO`, `BODY`), `tex_` a texture, `hud_` a HUD, `Locl` text, `wrld` a world, `lvl_` a layer: the number of its
  name, the size of the rest, then chunks. Layers are what the extra names of `ReadDataFile` pick.
- **Names are stored as numbers** in many places (layers, text keys, properties): 32-bit FNV-1a over the bytes, each with
  `| 0x20`, so upper and lower case are the same. `lvl.FNV` in `bf2/internal/lvl`. Unknown ones can only be guessed and compared.
- A `tex_` can hold the same picture several times (`FMT_` chunks), compressed (DXT) and not. Keeping only the first compressed
  one, with the list in the texture's `INFO` cut to match, saves a lot: part of why Conversion Lite is so much smaller than the pack.
- A world is `wrld` → `inst` for each object → `INFO` (`TYPE`, `NAME`) and `PROP` (number of the property, then its value as text,
  ending in a zero). Properties can be rewritten in place like this: `world` in `bf2/internal/assets`.
- Sound `.lvl` files are read with a bank: `ReadDataFile("sound\\spa.lvl;spa1gcw")`. Copy them whole, do not trim them.
- `ReadDataFile("x.lvl")` loads everything in one, `ReadDataFile("x.lvl", "a", "b")` only the named parts.
  `ScriptCB_DoFile("name")` runs a loaded script. `ScriptCB_IsFileExist("x.lvl") == 0` means missing.
- Give your own textures and scripts a prefix of their own: names are shared by everything that is loaded.
- Read other people's files with `bf2/bin/bf2 show`: `scripts` and `extract` (list, extract scripts), `lua` (a compiled script, readable),
  `bytecode` (exact), `class` (a unit or gun), `map` (a map's objects). The Mod Tools have source for most of the stock game,
  **but the 1.3 patch replaces many menu scripts**: check the patched `shell.lvl`, not the Mod Tools, before trusting it.
- PC versions of menu scripts are in the Mod Tools' `assets/Shell/scripts/PC` and `assets/scripts/PC`; the ones beside
  those folders are often for consoles.
- On Linux keep to the existing lower-case folders. Installers use `DATA/_LVL_PC`, and copying that as it is makes a
  second folder the game does not look in. Unpack Inno installers with `innoextract`, never run them.

## Mod Tools under Wine

- `BF2_ModTools/ToolsFL/bin`: `ScriptMunge.exe`, `pc_TextureMunge.exe`, `LevelPack.exe`. They run on Linux with Wine, one
  after the other: munge into one folder, then pack with a `.req` that lists what goes in. `bf2/internal/modtools` runs them (and
  makes the Wine prefix on first use); `bf2/internal/build` is the example.
- Paths in their arguments are relative and with backslashes: `-inputfile 'scripts\*.lua' -sourcedir . -outputdir '..\munged'`.
- They return 0 on errors. Read their output and the `.log` files, and check that the `.lvl` exists.
- They need a prefix with 32-bit support (`syswow64`) and no display (`WINEDLLOVERRIDES="winex11.drv,winewayland.drv="`).
  The MESA-EGL warnings are harmless.
- ScriptMunge checks syntax only. `luajit -bl file.lua` finds the same mistakes faster.

## The 1.3 patch

- Replaces `common.lvl`, `ingame.lvl` and `shell.lvl`, and adds `addon/AAA-v1.3patch`. Never replace those files yourself.
- **Main menus**: loads `data/_lvl_pc/custom_gc_N.lvl` and runs the script of the same name, 0 to 10, then 11, 12, 13...
  It stops at the first missing number. 10 is its own.
- **In a match**: the same with `user_script_N.lvl`, on every map, at the start of `game_interface.lua`.
- So two mods cannot both be 11, and a gap hides everything after it. Dark Times II uses `custom_gc_11`. Ship small loader
  files for many numbers and let the installer pick (`bf2/internal/build/loaders.go` writes them, `bf2/internal/install` picks).
- `custom_gc_N` runs after `interface_util` and `ifelem_*`, and before any screen is made. `user_script_N` runs *before*
  `interface_util`, so colors set there are overwritten: hook `ScriptCB_DoFile` and set them again after it.
- Its era and mode code is in `ifs_era_handler` (`custom_*` functions). Both Instant Action (`ifs_missionselect`) and
  Create Game (`ifs_missionselect_pcMulti`) are made by the same functions and share `ifs_mspc_MapList_layout` and
  `ifs_mspc_PlayList_layout`. Put back anything you change in those.
- In the map list: orange is an addon's map, yellow Dark Times II's, red a picked one.

## Menus

### How a screen lives

- A screen is a table from `NewIFShellScreen { ... }`, added with `AddIFScreen(screen, "name")`, which must also be the name
  of a global. `AddIFScreen` goes through the table and makes an engine object for each part: text, image, border,
  container.
- **Before** `AddIFScreen` you change fields (`x`, `texture`, `string`). **After** it the object exists as `part.cp` and
  fields do nothing: call `IFObj_fnSetPos`, `IFObj_fnSetVis`, `IFImage_fnSetTexture`, `IFText_fnSetUString`...
- Hooking `AddIFScreen` is the way to change any screen without replacing its script: look at the name, change the table,
  pass it on.
- `DoPostDelete` then replaces the game's screens and pop-ups with **copies** without what only building needed. Do not
  keep references to parts; look them up from the screen your function is given. A part marked `inert` is gone after it.
- `Enter`, `Exit`, `Update(dt)`, `Input_Accept` (a click), `Input_Back`, `Input_GeneralLeft/Right/Up/Down` are functions of
  the screen. `NewIFShellScreen` fills in defaults for most, not for `Exit`.
- Clicks arrive as `Input_Accept` with the button's tag in `CurButton`. Handlers call each other by global name, so a hook
  has to be in place before the screen is made to be picked up everywhere.
- **On PC, Esc is not `Input_Back`**: keys arrive as `Input_KeyDown(key)` with 27 for Esc, 13 or 10 for Enter, 9 for Tab,
  ASCII codes for the rest. Leave keys alone while `gCurPopup` or `gCurEditbox` is set, but note that `gCurEditbox` can
  stay set after a screen is left.
- The PC game never shows `ifs_main`. It starts with the legal pages (`ifs_legal`), then the profile (`ifs_login`), then
  Singleplayer's Campaign page. Screens are changed with `ScriptCB_SetIFScreen(name)` and put on top with
  `ifs_movietrans_PushScreen(screen)`.

### Parts

- `ScreenRelativeX/Y` (0 to 1) is what part of the screen `x`, `y` count from; inside a container they count from the
  container. Leave them out for children.
- `ZPos`: 0 is in front, 255 behind. It only orders things within one container: to put a button over a picture, both
  have to be in the same one.
- Images are a rectangle `localpos_l/t/r/b` around `x`, `y`.
- `string` is a key into the game's text, `ustring` your own text through `ScriptCB_tounicode`.
- Plain text takes `ColorR/G/B`; text with `flashy` (the default, it fades in) takes `textcolorr/g/b`.
- Buttons: `NewRoundIFButton` (lists), `NewPCIFButton` (push buttons), `NewClickableIFButton` (tabs). The background of a PC
  button is drawn 16 wider than `btnw`, centered on `x`.
- **Click areas** (`fHotspotX/Y/W/H`) count from the label's top left corner, which is at `-btnw/2, -btnh/2`. The game's own
  default for PC buttons is half a button too high. Right is `-8, 0, btnw + 16, btnh`.
- `ScriptCB_IFObj_MouseOver(cp, x, y)` takes screen pixels and gives back where in the object that is, as fractions 0 to 1.
- Lists: a `Layout` table with `showcount`, `FirstShownIdx`, `SelectedIdx`, `CursorIdx` and `PopulateFn`, driven by
  `ListManager_fn*`. Clicking below the last row of a list gives an error about `CursorIdx`: that is the game's own bug.
- Tabs: `ifelem_tabmanager_*` with layouts such as `gPCMainTabsLayout`, `gPCOptionsTabsLayout`. A row can be hidden by moving
  it far off screen, but it has to exist.
- The stock prompt with a text box (`Popup_Prompt`) draws far too large in widescreen; `menulib.TextPopup` is ours.

### Restyling everything at once

Screens set their textures again while running, so changing tables is not enough. Every button background, frame and
picture passes through `ScriptCB_IFFlashyText_SetBackground`, `ScriptCB_IFBorder_SetTexture` and
`ScriptCB_IFImage_SetTexture`, with or without an object as the first argument. Hook those and swap the names. Text colors
are the globals `gSelectedTextColor`, `gUnselectedTextColor`, `gTitleTextColor` (lists of three) and their `...Alpha`.

### Widescreen

- The menus are laid out on 800x600 and shown in a 4:3 box. With `/resolution 1920 1080` after the program in the launch
  options they get the whole screen, but at one unit per pixel, so tiny.
- The fix in `vanilla_plus_menus` is to scale at the border: wrap the engine functions that take positions and sizes
  (`SetPos`, `SetRect`, `CreateHotSpot`, `SetTextBox`, `SetTextScale`...) and divide what the getters return. Screens not made
  for it are built as if the screen were 800 wide and centered.
- Parts in the "safe zone" sit 4% of the width in and 30 down. `UseSafezone = 0` (tabs, backgrounds) turns that off.
- The in-game menus use the real resolution already.

### HUD

- The HUD is a `hud_` chunk, loaded by the engine. Loading a second one draws both, so a replacement has to be swapped in
  while the game loads its own: `dinput8.dll` does that. `bf2/internal/hud` edits the compiled chunk.
- The patch's HUD differs from the Mod Tools' source.

## Missions and addons

- `addon/XXX/addme.script` (an `addme.lua` put through ScriptMunge) runs when the menus load: it adds maps to the lists
  and calls `AddDownloadableContent("BES2", "bes2g_con", 4)` for each mission. The rest is in `addon/XXX/data/_LVL_PC/`: `mission.lvl` with the
  mission scripts, `core.lvl` with text, and what they load.
- Addon folders load in alphabetical order: to extend another addon's maps, sort after it (`BDX` after `BDT`).
- A mission has `ScriptInit` (load files, teams, memory pools) and `ScriptPostLoad` (objectives, rules).
- **While an addon's map runs, the game uses the addon's `core.lvl` in place of its own.** It must hold all of the game's
  text too, or the loading screen says `[NULL]`. `bf2/internal/lvl/text.go` builds one. Text from `ReadDataFile` only adds new keys.
- Paths into the game from a mission: `SIDE\\rep.lvl` is the game's, `dc:SIDE\\rep.lvl` the addon's own. Other addons' files are
  reached with `..\\..\\addon\\...`; `AddonFiles` in `bf2lib` writes those.
- A class has to be loaded from the side file it is in before a team can use it. A wrong name is a crash on loading, not
  an error: this is what the generated names in `bf2_haxe` are for.
- **A team's symbol** is in four places: the era's icon in the menus (a texture the menus have loaded: `assets/menu/textures` of an addon), `SetTeamIcon`
  (a texture, after `SetupTeams`), and one model for the command posts, the spawn screen and the end of the match, which the program finds by
  a fixed name (`com_icon_CIS`, `com_icon_republic`...). The first model loaded under a name wins, so read your own before `ingame.lvl` (`death_watch`).
- **A copied map that flickers or looks flat**: `addon.bake(map, settings)` (`bf2/internal/bake`, example `death_watch/assets/plaza/plaza.json`). Of surfaces that lie in one plane it keeps one, puts the game's own
  textures on, works light out ahead and stores it in new meshes, and adds or removes objects. Textures only from stock maps, untouched: recolored ones looked cheap. The bar is stock Coruscant.
  `streets/streets.json` is the one for a night map: `Glow` makes signs bright and lets them light the street in their own colors, `Keep` leaves a picture as it lies, `Clear` leaves see-through parts alone, and
  `Street` turns flat terrain into a floor that takes light (terrain itself has a point every 8 m, too few). Not for terrain with hills.
  A map whose textures are good and whose light is not needs no baking: leave out `Bake` and give `Units`, `Sun`, `Terrain` (`Detail`, `Least`, `Gray`), `Add`, `Swap`, `Fog`
  (`galidraan/galidraan.json`, `nal_hutta/nal_hutta.json`). **An object that is pitch black** mostly wants a detail or bump texture that the map does not have: `lab drill` lists some,
  the models' `TNAM` all of them, and `Add` takes them from the game's file (Nal Hutta's crashed ship wanted `tat2_bldg_common_detail`).
- Points of neighboring models have to be on one grid (`weld`): the game reads them as 65,535 steps across the model's box, and a millimeter apart shows as dots of background.
- Locals (Wookiees, Gungans...) are a third and fourth team: `LandMission.locals`.
- A repaint (a side layer that changes a unit) needs the original unit loaded first. The other way around most likely crashes the
  game while loading (BFX's Empire snow units on Fest and Mon Calamari). the build checks the order.
- `SetMemoryPoolSize` is the size a pool starts with; copy the numbers of a stock mission of the same kind. Most pools grow when they are full
  (0x6dc370). **The `Combo` pools do not**: a mod that adds a unit with a sword to somebody else's mission has to make room (`mod.roomForCombos()`), or the next hero crashes the
  game when it spawns (Mustafar, Darth Maul). `research/battlefront-exe-soldiers.md` has the numbers.
- A black soldier on the spawn screen is a class that is not unlocked yet, not a broken model.
- Battlefront Extreme (BFX) only adds files: units in `data/_lvl_pc/side/BFX`, its eras are the letters `a` (Clone Wars) and
  `b` (Civil War).
- BFX 2.2 adds no maps of its own, only its two eras on the stock ones. Converted maps with BFX eras came from separate addons.
- BFX gives some stock units other names, and **the first text read for a key stays**. An addon with both stock and BFX eras
  has to leave those keys out of its `core.lvl` and read them in each mission: `bfxlib.MixedAddon`.
- `AddDownloadableContent` for a mission that needs a missing addon must not run, or the player picks a mission that crashes. Here
  each mission has `needs()`, and `addme` checks that those addons' `mission.lvl` exist.
- A map's color in the list is `.color({red, green, blue})` in `bf2lib`. The 1.3 patch's `shell.lvl` draws it. **Orange (255, 128, 0) is what every addon map gets without a color**, or with all colors
  switched off: `addon/AAA-v1.3patch/settings/noColors.txt` exists (an option in the 1.3 patch's installer). It is a setting of each PC. In use: orange other addons, yellow Dark Times II, red
  picked, green and light blue Conversion Lite.
- An era can have a name of its own on a map: `.eraName(Era.named("m"), "Death Watch", "cis_icon")`, the 1.3 patch's `change` in the map's list entry. Letters without a
  meaning in the patch: i, j, u, v, z.
- A side of its own (`death_watch`): it takes the place of one of the four the game knows (here the CIS), and the addon's text `common.sides.cis.name` gives it its name on
  that addon's maps. Announcer lines: `SetBleedingVoiceOver` and the like, and `SetProperty(post, "VO_CIS_CISCapture", ...)` for each command post.
- **Many voice lines must be streamed**: an 18 MB sound file read into memory was dropped without an error, with all its sounds. `OpenAudioStream("dc:sound\\x.lvl", "stream")`
  works for an addon's own file.
- `AddCameraShot(w, x, y, z, px, py, pz)`: a rotation (yaw times pitch, the camera looks along -z, negative x looks down) and a place in the map file's own numbers. A converted
  map may still have another map's cameras, which look at a wall behind the team screen. About 5 above a command post is a safe place.
- Change only what you need. A mission that reads another addon's world in place needs no copy of it, and must not ship
  other people's files.

- **Pure black ground** is a bug of the game that depends on the maps played before. A map's `tern` chunk names one detail texture (`DTLX`).
  When that is empty, the game uses its plain one (`null_detailmap`, in `core.lvl`) by the address it noted while it loaded the last map with
  terrain, which is freed by then. So the first such map after starting the game looks right, and one played after a BFX or stock map with
  terrain is black. Seen and cured in the real game on 2026-12-21: Raxus Prime, Methlyn, Concord Dawn, Haruun Kal, and a corner of Alderaan. The build
  (`terrain` in `bf2/internal/assets`) writes `null_detailmap` into every copied map that names none. A new map from the Mod Tools should name a detail texture.
- **Plants of a layer the map does not define crash the game, depending on the maps before.** The terrain (`FOLG`, four bits a spot) can mark spots for a layer that the
  map's `prp_` chunk does not have. The game keeps a model pointer per layer and does not clear it between maps, so after a map with four layers it draws freed memory: "CRASH?"
  at 7174a4, 71749e or 7172a6, a few seconds after loading. Found 2026-12-23 on Galidraan as the sixth map of a playlist (after Nal Hutta). `terrain` in `bf2/internal/assets` clears such spots in every
  copied map; Methlyn, Naboo: Theed and Prototype, Bespin: Cloud City and Geonosis: Spire had them too. The game's own maps and Dark Times have none.
- **To name the object in a crash inside the engine**: the program has its class names (RTTI: the word before an object's table of functions points to it). In a temporary copy of
  `netfix.c` let `on_exception` also log the memory at `esi` and `edi`, put that `dsound.dll` in a lab, and play the owner's exact playlist in four labs at once: such crashes are partly luck.

### Vehicles

- Where they stand is in the map: objects of type `com_item_vehicle_spawn` with `ClassRepATK`, `ClassRepDEF` (and `Cis`, `All`, `Imp`),
  `ControlZone` and so on. What is named there must be loaded by the mission, or the spot stays empty.
- From a script: `SetProperty(spot, "ClassRepATK", class)` in `ScriptPostLoad`. It needs the spot's name, and maps often use one name
  for several spots. For a copied map, rewrite the world instead (`addon.replaceVehicle`).
- The Conversion Pack's maps come from Battlefront 1: a spot names **one vehicle for both sides** (`ClassAllATK` = `ClassImpATK`), and
  which side gets it depends on who holds the spot's `ControlZone` post (its `Team` property at the start). Concord Dawn gave the Empire the
  rebels' snowspeeders and X-wings and the rebels the AT-ATs. Give each side its own kind with `at` (`vehicleAt`: `ClassAllATK`, `ClassImpDEF`;
  team 1 is always ATK) and check the spots with `bf2/bin/bf2 show map <map.lvl> vehicle_spawn controlzone`. Seen working in the game on Concord Dawn's Civil War eras.
- AT-ATs and AT-TEs are command walkers: next to `AddWalkerType` the stock missions set `SetMemoryPoolSize("CommandWalker", n)` (`LandMission` does).
- Walkers need room: `AddWalkerType(legPairs, count)`, 0 for droidekas, 1 AT-ST, AT-XT and kaadu, 2 AT-AT and spider walker,
  3 AT-TE. The AT-TE also needs the pool `CommandWalker`.
- The stock `_sc` fighters have the same takeoff and landing values as ones made for land, but are faster, and BFX's are about twice as
  fast again. `SetClassProperty(class, "MinSpeed" / "MidSpeed" / "MaxSpeed" / "BoostSpeed", n)`; 20 / 45 / 75 / 95 is about what the
  Conversion Pack has on land. They sound right with a bank of `sound\\spa.lvl` (`spa2cw`, `spa1gcw`). Conversion Lite plays with these; nobody has reported how they fly.
- Leave out on land: `*_gunship_sc`, the stock `cis_fly_droidgunship` and `imp_fly_trooptrans`. They are big command ships with 25000 health.
- `rep_fly_gunship` is in the stock `rep.lvl` but not in BFX's; `gun_walk_kaadu` only in the stock `gun.lvl`. Load those from the stock file in BFX eras too.
- A turret on a map can be a building of its own, not a vehicle spot: `bes_bldg_aaa_turret` on Bespin: Platforms. Its class has to be loaded for the map.

## How a match is lost

Read from the Mod Tools' `Objective.lua` and seen in the logs of real matches.

- **Every death takes a ticket from its team, a human's too** (`OnCharacterDeath` in `Objective.lua`: `AddReinforcements(team, -1)` while the count is above 0). The HUD number is that count.
- **At 0 the match is lost on the spot**: `OnTicketCountChange` calls `MissionDefeat(team)`, a plain global, with the human and bots still alive. So a script can hold it back
  by hooking `MissionDefeat` (`Hooks.around` and `call.skip()`) and set the count again with `SetReinforcementCount`. That is all `last_stand` does, each time and
  not once per team. With no human alive at 0 the call goes through.
- The ticket event comes after the death event, so a death handler sees the count from before the death. `GetNumTeamMembersAlive(team)` includes humans.
- The game spawns no bot while the units alive are as many as the tickets (alive never went above tickets in 100+ readings); a human can still spawn above that, while the count is above 0.
  So there is no need for `AllowAISpawn` to keep bots out of a last stand.
- **Who is human and alive**: scan `GetTeamSize` / `GetTeamMember` / `IsCharacterHuman` / `GetCharacterUnit` (nil when not in the world). Counting spawn and death events drifted in a real
  match (a human's death arrived as a bot's), so do not.
- Capturing every command post ends a Conquest match another way (`Objective:Complete`, then `MissionVictory`): a mod that holds the ticket loss does not hold that one, on purpose.
- `user_script_N` mods can hook the engine's globals once the match's units are loaded (`Match.whenUnitsLoaded`); wrap `ScriptPostLoad` (`Hooks.after`) to be sure the mission has set up.

## Guns

Seen working in a match for BFX's clone rifle: a new gun given with `WEAPONSECTION` + `WeaponName` after the units load, 5 shots and 1,000 damage (`research/guns-and-units.md`, `bf2_haxe/examples/weapon`). Its name in the menu is the text key `weapons.` + class name with its first two `_` as `.` (`rep_weap_inf_rifle` is `weapons.rep.weap.inf_rifle`); a `Locl` chunk in the gun file adds it, placed before the guns: a weapon looks its name up once while it loads.

- A gun is three classes with parents: the unit (`WEAPONSECTION` / `WeaponName`), the weapon (`wpnc`: clip, delay, model) and the
  ordnance (`ordc`: damage, speed, color). Damage is in the ordnance. Many guns share `com_...` parents.
- `SetClassProperty` only finds units, vehicles and objects, so it cannot change a weapon's values. A new gun is a file with a
  `wpnc`/`ordc` chunk that names its parent (`BASE`) and itself (`TYPE`); `bf2/internal/classes` writes it.
- **Gun and sword on one soldier: the sword's `WEAPONSECTION` goes last.** The game gives weapons their keys in the order of the sections
  (BattlefrontII.exe 0x4dedc0): those of channel 1 (grenades) after a `melee` weapon of channel 0 get the reload key, those before it the grenade
  key. Which key settings a player gets depends on section 1 alone: Jedi if it is `melee`, else soldier (0x61a388). Read in the program, and
  seen working on the BX Captain. `ForceMode` has nothing to do with it.
- The first class under a name stays, and the parent must be loaded already: read the file after the units, only when they
  are in the match. `user_script_N` runs before the mission reads anything: wait for the first `AddUnitClass` (`bf2lib.Match`). In Haxe: `ScriptMod` in `bf2lib` (`mod.gun(side file, parent weapon, {...}).giveTo(unit)`); the build makes the files and loaders.

- **A match cannot tell its map.** An addon's map borrows the game's sound banks, and the loading screen is read before `user_script_N` starts (a simulator that starts
  the mod early hides this). So nothing in a match guesses: to change a mission's units, patch the mission (`ScriptMod.patchMission`, compiled
  scripts changed by `bf2/internal/luac` when the mod is built, in the addon's `mission.lvl`), or let the addon's own code choose (`bfxlib.CisPlus`).
- **A rifle for bots needs `BarrageMin`, `BarrageMax` and `BarrageDelay`** (BFX's: 3, 8, 1). Without them bots hold the trigger and land a quarter less: 1.15 lost for each enemy became 0.94.
- **A gun the HUD does not know is drawn huge**: set `HUDTag` to one it does (`cis_weap_inf_sniperrifle`). The icon's model has to be loaded too: `rep_weap_inf_*` is in `rep.lvl`, `cis_weap_inf_*` in `cis.lvl`.
- **A weapon's icon is a model** with the name in its `HUDTag`, or the weapon's own name. The HUD (`hud_` in `ingame.lvl`) has a place, turn and size (`MeshInfo`) for
  each model name it knows, one list for weapon 1 and another for weapon 2 (channel 1), and a few names it swaps (`NameMesh`: `cis_weap_inf_wrist_rocket` is
  `hud_cis_wristrocket`). The model has to be loaded: many are in one side's file only. For an icon of your own, make a copy of the gun's model as large as a
  known one that the map does not load, under that name (`death_watch/assets/icons`). Take one whose `MeshInfo` has a `Scale`: the others come out much too big.
- **A flame that is held down** should have `InitialSalvoDelay` and `SalvoDelay` 0 and `ShotDelay` 0.1: 10 shots a second, seen in the lab on a hero with a sword. The
  `InitialSalvoDelay` counts again before every shot, so 0.2 gave weak puffs, about 4 a second.
- **Which movement a second weapon plays**: grenades play `shoot_secondary2` (the overhand throw), and so does any weapon with `FireAnim` 1 or more. `FireAnim` 0, the default
  of a `cannon`, plays `shoot_secondary`. A bank with its own `shoot_secondary2` changes the grenade throw with it (Death Watch threw with a rifle swing). A movement that a
  bank leaves out is the human one. Do not copy the Mod Tools' human movements into a bank with other bones: the bodies bend over backward.
  Film each class that gets a weapon: the same one was an arm raised, a rifle blow and a pistol swing on three of them.
- **Firing in the lab**: a copy of `dinput8.dll` whose `GetDeviceState` for the mouse sets button 2 (byte 13) works; `xdotool` clicks do not. The same for the keyboard: key 47 (V) shows the player from behind. `SetClassProperty(class,
  "WEAPONSECTION", n)`, `WeaponName`, `WeaponAmmo`, `WeaponChannel` before each `SpawnCharacter` puts any loaded gun on a class, to try versions side by side.
- Some values repeat, and all of them count: `WEAPONSECTION`, and `OrdnanceName` / `EnergyDrain` / `NEXTCHARGE` for the charges of a weapon such as BFX's knife
  (`com_weap_melee_attack`, a `cannon` on channel 1). Never put them in a dict.

### New units

Seen in the game: BX Commando and BX Captain (`ScriptMod.pack`, `newUnit`, `patchMission` in `bfx_cis_plus`).

- A new class is a child of one the match has loaded. It can be read late, in the hook on `SetupTeams`, and then takes a row the mission has. Both teams have nine.
- `SetupTeams` sets six slots; the mission adds its other rows with `AddUnitClass`. Its world file is read only after both.
- Models, animations, combos and textures of a side file can be turned back into sources and built again (`bf2 lift`, with a
  settings file like `bfx_cis_plus/assets/bx.json`). Skeleton names are not unique: a model belongs to the `skel` just before it. Animations and combos keep only a number for a name.
- **No compiled files (`.lvl`) in a mod's `assets/`**: sources only. An addon's `assets/<name>/{odf,effects,textures,models,animations,combos}` is built into its `SIDE/<name>.lvl`,
  `assets/sound/*.req` into `sound/*.lvl` (`death_watch` is the example). Finished files of other people stay in `mods/`, outside git.
- `PointsToUnlock` above 0 on every class of a team means a player can never spawn. The lab sets it to 0, so it does not show there; the build checks it for an addon's own units.
- A bank needs only its own movements, the rest come from the human ones. Check lifted ones: Redux's grenade throw was a 13-frame jab.
- `WeaponAmmo` is **everything there is**, not what is left besides the loaded clip: 2 is two rockets. 0 is endless.
- **The first class read under a name stays, also between sides.** The Republic's side is read first, so a unit of the other side can use BFX's own weapons from it
  (cloak, detpack, supply packs), but a weapon of ours under a name BFX has (`com_weap_inf_wrist_rocket`) silently becomes BFX's. Give ours a prefix (`dwt_`).
- A new paint without a new model: copy the `.msh`, replace the texture names in it (`TX0D`, and the sizes of the chunks around), add the pictures (Death Watch's Saboteur, Commando, Nite Owl).
- `SetClassProperty(unit, "WeaponName", ...)` with a name that is not loaded freezes the game.
- **To feel like BFX, copy more than the damage.** All of its guns have `StandStillSpread` 0.2, `StandMoveSpread` 0.4, `CrouchMoveSpread` 0.2 (stock-like guns have 0), and its rocket
  launchers have `AITargetPerson` 0, so its bots do not fire rockets at soldiers.
- **Balance is measured with bots, not guessed**: `lab/bin/lab sim -addon <mod>/build/addon/XXX -minutes 10 -out before.json <mission>` plays 40 minutes of bots in about 40 seconds and says
  who wins, how good each class is and what it does with each weapon; `-compare before.json` after a change, `-h` for the options (`bf2/README.md`). It plays four copies, half of them with the command posts swapped. **The side without the human wins about 1.4 to 1**, so play half of
  them with the player in the other team (`SelectCharacterTeam`) and add both up. `research/death-watch.md` has how it went.
- **Bots ignore flamethrowers, wrist rockets and the like** unless their score beats the rifle's: `research/bots-and-weapons.md` says how they choose, and the harmless trick that makes them.
- **A new combo state can freeze the game** (`Duration(0)`, two states that lead to each other). Run `lab sim -spawn <hero>=1` after every change to a combo: a copy that stands still is the freeze.
- `TurnOffLightsaber()` hides only a blade that the game draws (`LightSaberTexture`), not one in the model. Such a drawn blade is added light, so it cannot be black.
- A second pistol in the left hand is a part of the soldier's model on `bone_l_hand` (Nite Owl, Bo-Katan); in first person only the right one shows.
- How long a stab takes is both the weapon (`InitialSalvoDelay`, `ShotDelay`) and the animation (`shoot_secondary2`, 41 frames).
- `go-task <mod>:zip` makes a zip of one mod with installers for Windows and Linux. Every mod needs a `mod.json` (`bf2/internal/repo`); its version is only there.

## Haxe instead of Lua

`bf2_haxe` compiles Haxe to Lua the game can run. **New scripts here are written in Haxe**, menus included; typed names
instead of raw strings, and as little as possible to write for a normal case.

- Steps: `haxe` (Lua 5.1 output) → `bf2/internal/haxe/lua50.go` (turns syntax into 5.0, or stops the build) → `shim.lua` there in front
  (missing library functions) → ScriptMunge.
- The output runs in its own environment, so its classes do not clash with the game's globals. To share something with
  Lua, set it in `_G`.
- `bf2lib`: the stock game, and what missions, menus and matches share (`Hooks`, `Match`, `ScriptMod`). `bfxlib`: BFX. `menulib`: menus. Anything about one mod stays out of `bf2lib`.
- After a change in `lib/` or `bf2/`, build everything: `go-task mods taris weapon unit`. `:check` empties the
  project's `build/`, not `dist/` or the installed copy.
- The simulator finds missing files, layers, classes and command posts, and script errors. It does not know speeds, memory or
  looks: only the real game shows those.
- Class names must differ between projects (they share the editor setup): `ConversionMaps`, not a second `Maps`.
- `go-task <mod>:check` compiles an addon and runs every mission against a simulated game. `go-task <mod>:install` does that first too.
- Strings have no methods in Lua 5.0 (`s:sub(1)` is an error, `string.sub(s, 1)` works). Haxe's own library has a few of
  those; `lua50.go` fixes `startsWith` and `endsWith`. "attempt to index a string value" in the log is another one.
- A function given to `__lua__` can be pasted in place: write `({0})(x)`, not `{0}(x)`.
- Not available: bit operations (and so `StringTools.hex`), whole numbers above 2^24.
- Haxe arrays start at 0 and objects carry a `__fields__` table. Give the game `LuaTools.plain({...})` and `LuaList.from([...])`.
- The game's yes and no are `1` and `nil`, never `false` in some places: use `LuaValue`.
- A function in an anonymous object gets an extra first argument when Lua calls it. Assign callbacks to fields of an
  `extern class` afterwards; those compile to plain functions.
- The types describe the game's tables, they do not check them. The patch's screens are only known from decompiling.
- `editor.hxml` at the root of `bf2_haxe` is for the VSCode extension and includes every project.

### Hooks

**Several of our mods hook the same functions in one match, so `Hooks` goes by the mod's id** (`Hooks.mod`, set by `ScriptMod` and `MenuMod`: make those first), or the
second mod's hook replaces the first one's without a word. In a working BFX Clone Wars match the Lua log has lines such as
`bfx_cis_plus: cis_inf_sniper slot 1 now has bfx_cis_plus_e5s`. The build plays each script mod's matches with Last Stand before and after it too.

Use `bf2lib.Hooks`, not a wrapper by hand. It keeps the original, does not hook twice when scripts load again, and
logs an error in your code without stopping the menu. A function that is not defined yet cannot be hooked: the game's
scripts define theirs as they load, so hook after `ScriptCB_DoFile` of the script in question.
`after` is enough for most; `around` sees and changes everything a function is given and gives back, and can replace it.

### Where things are in vanilla_plus_menus

All of it is Haxe: `VanillaPlus.hx` starts the rest, only in the main menus. Each screen passes
through `VanillaPlus.addScreen` just before the game adds it. Every start of the menus, also after a match, is a fresh
Lua state.

## DLLs

- A DLL named after one the game imports and put next to the program is loaded by it, and passes calls on:
  `dinput8.dll` (settings file, HUD swap, log) and `dsound.dll` (network fixes, separate on purpose).
- Under Proton `dinput8` loads from the game folder by itself. `dsound` needs Wine to be told to prefer the
  game folder's copy (`WINEDLLOVERRIDES="dsound=n,b" %command%`, or the same override for the program in the prefix's
  registry).
- Build 32-bit with mingw and `-mincoming-stack-boundary=2`: the game does not align the stack.
- Find places in the program by byte pattern and check that there is exactly one match (`dinput8.dll`), or use the Steam program's addresses and check the
  bytes there first (`dsound.dll`). Do nothing when they do not fit.
- Online play goes through GOG Galaxy's peer-to-peer network, not plain UDP, although scripts still say GameSpy. Drops
  happen on servers hosted by players, not on dedicated ones.

## Testing

- **After moving or changing anything in a map, photograph that place up close** (`lab map -plain`, 3 m away) before calling it fixed. A walk over it and the flicker count do not see a floor that
  shows through a step.
- **After a crash**, copy the logs before the game starts again, it overwrites them: `swbf2_netfix.log`, `Vanilla_Plus_Menus_lua.log`, and `~/steam-6060.log`, which
  has the address if `PROTON_LOG=1` is in the launch options. The last "This map's code" in the Lua log is the map.

- **Log**: with `dinput8.dll` installed, an existing (empty) `GameData/Vanilla_Plus_Menus_lua.log` gets everything scripts
  print, and load errors. It starts over each time the game starts, and stops at 8 MB.
- **Offline**: a menu script runs under `luajit` with stand-ins for the game's functions. When replacing code, run old and new
  through the same few hundred random sessions and compare every call: this found more than playing did. Also run the
  new one with `table.getn`, `unpack` and the library cut down to 5.0.
- **In the game**: a second `custom_gc_N` that loads *before* the mod can wrap the engine functions and print the final state
  of every element, and walk through the screens by itself: `ScriptCB_SetIFScreen`, and for clicks the
  global `gHandleMouse(gCurPopup or gCurScreenTable, x, y)` every frame, in pixels, followed by `Input_Accept`. (The
  screen's own `HandleMouse` alone is not enough.) Simpler, and enough to open every page: from the screen's `Update`, `this.CurButton = tag` and `this:Input_Accept(1)`.
  Accept the profile first (`_accept` on `ifs_login`), then click tabs (`_tab_options`, `_tab_vpm`): a page opened before the profile is loaded gives errors
  that no player sees. The game's Career page logs an error each frame by itself, also without our mods. Compare that log between two builds. Fade-in times of text are random
  in a match, and so are bots' names.
- **The real game, off screen**: `lab/bin/lab setup` makes a throwaway copy of the installed game in `build/lab` with its own Wine folder, no network and no
  Steam. `lab/bin/lab play pol1a_con CRAXa_con` plays missions one after another in one run and takes a picture of each, about 17 seconds a map. Play a
  map alone *and* after others: that shows what an earlier map does to a later one. Use it before calling something fixed: a guess was once released as
  a fix without it. It puts the player into the match as every class of both teams for a moment,
  heroes too, and logs each ("LAB: team 1 cis_inf_rifleman health 450"). To try a build: `bf2 pack install --game build/lab/GameData`. **Never `cp` over a
  file there**: the copy is made of hard links, so that writes into the real game (`cp --remove-destination` is safe). `BF2_LAB=<folder>` is another copy:
  six play at once on this PC. For online play somebody has to play.
- **Matches of bots at 60 times the speed**: `lab/bin/lab sim`, see *New units* and `lab/README.md`. For balance, bots and freezes; not for looks.
- **How the lab works** (`lab/`): `run.sh` starts the game with Proton's own Wine inside `gamescope --backend headless` (the graphics card
  draws every frame, no window opens), in `unshare` spaces of its own: no network, its own `/tmp`, and all its processes end with it. `SteamAppId=6060` with no
  Steam there makes it start offline. `lab.go` puts two scripts into free slots of the 1.3 patch: `menu.lua` (`custom_gc_N`) starts the mission,
  `play.lua` (`user_script_N`) spawns the player as each class and quits to the menus for the next one. They `print` "LAB: shown" and "LAB: done"; `dinput8.dll` of
  Vanilla Plus Menus writes that to `Vanilla_Plus_Menus_lua.log`, `lab.go` waits for it there and then calls `gamescopectl screenshot`.
- **A silent vehicle or native** on a map ("sound ... not found" in `lab drill`): the map's planet does not have that sound. Name another planet in the map's
  `also: {cloneWars: [Geonosis], civilWar: [Hoth]}`. Banks are only tables of under a megabyte; the sounds are in `common.bnk`.
- **A command post that nobody sees** can be under the ground, or far from its capture region: `addon.moveObject(file, "cp1", x, y, z)` moves it in the map file.
  `SetEntityMatrix` in a match leaves its hologram behind.
- **After every change to a unit, gun, sound or movement: `lab/bin/lab drill -addon <mod>/build/addon/XXX <mission>`** (half a minute, all units). It finds 15-second reloads, a gadget that
  keeps the gun from loading, endless clips, silent jetpacks and guns, guns that kill far too fast or slowly. Then `lab/bin/lab try` with the moves that changed, and **look at the strip of pictures**; `-against <older build>` shows both.
  Neither knows whether a sound is the *right* one, or icons on the spawn screen. `lab/README.md` has a table of what finds what.
- **After every change to a model, texture or icon: `lab/bin/lab look`** and look at the sheets. `drill`, `look` and `try` list every texture, sound, model and effect that was named but not found.
- **The game's source** is in `mods/swbf2decomp` (community decomp of the same Steam program, with addresses): search it for a property or a Lua function before experimenting. `research/decomp.md`.
- **Every new or changed map: `lab/bin/lab walk`** (soldiers feel out the whole ground: endless falls, pits, spawn points without a way out). `FallNet.start()` in the map's `start` ends endless falls; pits without a way out go in the map's `pits` (whoever is in one for ten seconds dies); not on maps
  with aircraft, for a dive looks the same.
- **A map**: `lab/bin/lab map` takes pictures of it without bots and marks what flickers.
- **Baked light is what makes a stock map look good**: Coruscant's buildings carry a color in each point (`VBUF` flags 0x322, material flag 0x200) that multiplies the texture; the Conversion-era maps have none.
  For meshes of our own: a `modl`'s `INFO` holds the number of its segments (third number; a wrong one hangs the game) and its cost (the last), which counts against a shared budget: over it, props
  drop to their low version. A `gmod` without `LOWD` is not drawn beyond the near scene; it may name the same model as `LOD0`.
- **A freeze or crash**: `lab/bin/lab where <swbf2_netfix.log or address>` names the functions.
- **When the owner names a move, ask or look up its key first**: "roll" is Alt with a direction (`roll left` in `lab try`). The lab has the game's default keys, not the owner's.
- Judging a color: enlarge the picture (a bacta canister in front of a droid looked like green paint). BFX's own missions have plain names in the lab (`hot1a_con`, not `BFXhot1a_con`).
- **An endless clip**: a weapon whose parent uses heat (`com_weap_rocketlauncher`) takes no round for a shot, even with `RoundsPerClip`. It needs `AmmoPerShot = "1"` too.
- **The player by script**: `SelectCharacterTeam(c, team)`, `SelectCharacterClass(c, class)` (0 = the first `AddUnitClass`), `SpawnCharacter(c, matrix)`
  works while the team page is still up; `GetEntityMatrix` of a bot is a good place. `SetClassProperty(class, "PointsToUnlock", 0)` for the special ones.
  A full team or a full class (its `max`) refuses the player: kill a bot of it first. `KillObject(GetCharacterUnit(c))` is a real death: the ticket goes, `OnCharacterDeath` runs.
- Under gamescope, `gamescopectl screenshot file.png` takes pictures and `xdotool` works on its display (`DISPLAY` of the game's process, such as
  `:2`): `keydown`, wait 0.15 seconds, `keyup`. Mouse events did not reach the game.
- Space, Enter, Esc or a click skip the logos at the start. The first page (the rating, 5 seconds) cannot be skipped.
- A map that does not show in the list may only be hidden by *Options > Vanilla Plus* (eras, space maps): look there first.
- Install only while the game is closed; check with `pgrep -f '[G]ameData.BattlefrontII'` (the brackets keep it from
  finding itself).
- A match log with every death and ticket change (`Vanilla_Plus_Menus_lua.log`) answers rules questions better than reading scripts: write a mod that only logs, have the owner play one match, read it.
- Before replacing or deleting anything in `GameData`, keep a copy outside `addon/`, or the game loads the copy too.

## Publishing

The Battlefront Plus Pack (`modpack/`) also ships BFX 2.2 (from its installer) and Dark Times II, by the owner's decision.
`conversion_lite` has the Conversion Pack's maps in it, and `bfx_cis_plus` the BX model and movements from Redux. Everything else of other people is read from where the player
installed it. `go-task release` makes everything that is handed out, raises the versions and tries both installers (`modpack/README.md`); it takes minutes, so run it in the background; `go-task release:patch` leaves the big Setup out and is the one for small updates; then commit the versions and `modpack/releases/<version>.json`. Nothing is uploaded by a build: the owner hands releases out. Credit in readmes is one link, no lists of names. `build/`, `dist/`, `build.local`, logs (they can hold player ids) and the game's program stay out of git.
