# bf2

The program behind the Taskfile: it builds the mods, makes the releases, holds the install rules, and looks inside the game's files.
`go-task bf2` compiles it to `bf2/bin/bf2`; run it from anywhere in the repo, without arguments to see every command. Go's standard library only.

| Package (`internal/`) | |
| --- | --- |
| `repo` | where things are: `mod.json`, `pack.json`, `build.local` |
| `build` | a project to the game's files: addons, match scripts with their guns, units and side files, menus, DLLs |
| `haxe` | Haxe to Lua the game can run (`lua50.go`, `shim.lua`), and the simulated game that tries it out (`sim.lua`, `sim_match.lua`) |
| `modtools` | Pandemic's Mod Tools under Wine |
| `lvl` | `.lvl` files: chunks, names as numbers (`FNV`), finding a file whatever its case, tables of text (`core.lvl`) |
| `luac` | compiled Lua 5.0 scripts: reading, small changes (the names a call is given, one more file read), and the two listings |
| `classes` | units, guns and shots of side files |
| `msh`, `assets`, `hud` | models and animations; copying files of other mods without what is not used; the smaller HUDs |
| `install`, `installcmd` | the install rules (see `../modpack/README.md`), and their command line. `cmd/helper` is only these two, and goes into the installers |
| `release` | the installers, patches and zips; `all.go` is `go-task release` |
| `show`, `names`, `lift`, `lab` | the commands below |

## Looking inside files

These never change the file they read.

```
bf2/bin/bf2 show scripts some.lvl                      the scripts in it, with their sizes
bf2/bin/bf2 show extract <folder> some.lvl             each one to <folder>/<name>.luac
bf2/bin/bf2 show lua mission.lvl cor1c_con             a script so that it reads almost like Lua
bf2/bin/bf2 show bytecode mission.lvl cor1c_con        the same script exactly, one line for each instruction
bf2/bin/bf2 show class rep.lvl rep_inf_ep3_rifleman    a unit, gun or shot, with its parents and their values
bf2/bin/bf2 show map cor1.lvl vehicle_spawn controlzone    which vehicle stands where, who holds which post
```

- `show scripts` also reads an addon's `addme.script`, which is the same kind of file. `show lua` and `show bytecode` also read a `.luac`.
- `show map` needs `-a` to list the properties whose names are not known.
- Other people's scripts are theirs: read them to make mods work together, but don't ship them.

### show lua

The one to start with. It puts whole expressions back together:

```
 16:
r0 = ScriptCB_IsFileExist("vanilla_plus_menus.lvl")
if (r0 == 0) skip
goto 25
```

- `if ... skip` means: if this is true, the next line is skipped. Here: if `r0` is 0, don't go to 25.
- `goto 25` goes to the line marked ` 25:`.
- `r0`, `r1` are values without a name, `p0`, `p1` a function's parameters, and `up_x` is a variable from the function around it.
- The output is for reading. It is not Lua that you can run, and it can be wrong in complicated places. Check those with `show bytecode`.

### show bytecode

Longer and harder to read, but it shows exactly what the game runs:

```
    16 [   0] GETGLOBAL r0 = ScriptCB_IsFileExist
    17 [   0] LOADK     r1 = "vanilla_plus_menus.lvl"
    18 [   0] CALL      r0(args r1..+1) -> 1
```

Each line has the instruction's number, the line in the original script (0 if that was left out), the instruction, and what it does.
`args r1..+1` means one argument, starting at `r1`; `-> 1` means it gives back one value. Functions inside the script come after it, as
`main/0`, `main/1` and so on.

## Names for the editor

```
bf2/bin/bf2 names write                                  bf2_haxe/lib's lists of units and weapons, from the installed game
bf2/bin/bf2 names posts MyPost map.lvl map_conquest      an enum of a map's command posts
bf2/bin/bf2 names check                                  do the functions in Game.hx and Events.hx exist in the game?
```

## The real game, off screen

```
bf2/bin/bf2 lab setup                        a throwaway copy of the installed game in build/lab, with no network and no Steam
bf2/bin/bf2 lab play pol1a_con CRAXa_con     plays missions one after another, as every class of both teams, with a picture of each
```

### Does everything work? `lab drill`

```
bf2/bin/bf2 lab drill -addon death_watch/build/addon/DWM MNPm_con       (-all prints every measurement, unit names at the end drill only those)
```

Every unit of both teams empties its gun, uses its gadgets three times (and the gun while they cool down), switches, runs, sprints, rolls, jumps and flies. Twenty units take
about half a minute. It lists what is out of line: reloads and cooldowns above 8 seconds, a gun held up by a gadget, shots that take no round, silent guns and jetpacks, a unit that
dies. Run it after every build that touches a unit or a gun. It judges by rough limits, so read each line before believing it: long cooldowns can be meant.
It does **not** see pictures, wrong sounds, icons, damage, or what bots do.

### One unit, move by move: `lab try`

```
bf2/bin/bf2 lab try geo1c_con "rep_inf_ep2_rifleman: turn 180, roll left, fire empty, ready, second"
bf2/bin/bf2 lab try -addon new/DWM -against old/DWM -every 150ms MNPm_con "rep_inf_cw_vizsla: roll left, fire x3"
```

The player is that unit and presses those keys. It prints how far and fast it moves, each weapon's shots, reload and cooldown, and how loud each step is, and leaves a strip of
pictures (a row for each step) and a `.wav` for each unit in `build/lab/try` (`-out` for another folder). `-against` puts an older build in the row above. `-h` explains the steps.
A picture has to be looked at: that is how a blade that stays lit in a roll, a missing second pistol or a broken texture is found.

- How: the same `dsound.dll` (`internal/lab/dll`) presses the keys, reads the soldier and its weapons from the game's memory on every step (`research/battlefront-exe-soldiers.md`) and is
  the sound card, so the recording fits the pictures to the frame. The Steam program only. The game's own default keys apply, not the player's.
- The units cannot die unless told so, and there are no bots without `-bots`.

### Fast matches of bots: `lab sim`

```
bf2/bin/bf2 lab sim -addon death_watch/build/addon/DWM -minutes 10 -out before.json MNPm_con
(change something, build)
bf2/bin/bf2 lab sim -addon death_watch/build/addon/DWM -minutes 10 -compare before.json MNPm_con
```

40 minutes of matches in about 40 seconds: four games at once, each on one processor core, nothing drawn and no sound. It prints who wins, and for each class its
kills, deaths and jumps, how far away its enemies are, and what it does with each weapon. The result has been checked against matches in real time.

- `-swap old=new:2` another unit in the place of one, `-count unit=4` more of one, `-weapon unit:3=gun:2` another weapon, `-set unit.MaxSpeed=8` any property of a unit: all
  without a build. `-spawn hero=1` makes a bot play a hero (bots never choose one). `-speed 4` is a limit for the speed, `-draw` draws, `-h` lists the rest.
- One match says nothing (its losses run from 0.6 to 1.5 for each enemy). For a claim about balance play 32 matches of 8 minutes over several maps: that is good to about 10%.
- `-addon` wants the folder under the name it has in the game (`DWM`). Under another name the installed one would be played, so it stops with an error.
- It also finds freezes: a copy that stands still is reported.
- How: `internal/lab/dll/lab.c`, a `dsound.dll` for these copies only, gives the game a clock of its own (a fixed step for each picture) and leaves out the drawing. It needs
  `i686-w64-mingw32-gcc`. The copies are `build/lab_sim1` to `4` and are made when they are missing; `-fresh` makes them again after the installed game has changed.

Linux only (gamescope and Proton). `BF2_LAB=<folder>` is another copy, to play in several at once. **Do not `cp` over a file in the copy**: most are hard links
to the installed game. `bf2 pack install --game build/lab/GameData` puts a build there.

## Lifting models from another mod

`bf2/bin/bf2 lift bfx_cis_plus/assets/bx.json <Redux's SIDE/cis.lvl>` turns compiled models, animations, combos and textures back into the source
files (`.msh`, `.combo`, `.png`) that a build makes a side file from. The `.json` says what to take. **It replaces the folder of that name, with
every change made there**; it is only needed to lift more. With `"everything": true` (`death_watch/assets/dw.json`) it takes the whole file apart, units, guns
(`odf/*.odf`) and effects (`effects/*.fx`) too.

An addon builds its own files from sources (`internal/build/sources.go`): `assets/<name>/` with an `odf` or a `models` folder becomes `SIDE/<name>.lvl`, `assets/menu/textures` a `menu.lvl` that the menus load too, and each `assets/sound/<name>.req`
becomes `sound/<name>.lvl`. Its missions read them with `AddonFiles.own`.
