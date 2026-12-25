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
| `bake` | gives a copied map the look of a stock one: the game's textures, baked light, objects from other maps, no surfaces that flicker |
| `msh`, `assets`, `hud` | models and animations; copying files of other mods without what is not used; the smaller HUDs |
| `install`, `installcmd` | the install rules (see `../modpack/README.md`), and their command line. `cmd/helper` is only these two, and goes into the installers |
| `release` | the installers, patches and zips; `all.go` is `go-task release` |
| `show`, `names`, `lift` | the commands below |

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

The real game off screen, to try builds out: `../lab/README.md`.

## Lifting models from another mod

`bf2/bin/bf2 lift bfx_cis_plus/assets/bx.json <Redux's SIDE/cis.lvl>` turns compiled models, animations, combos and textures back into the source
files (`.msh`, `.combo`, `.png`) that a build makes a side file from. The `.json` says what to take. **It replaces the folder of that name, with
every change made there**; it is only needed to lift more. With `"everything": true` (`death_watch/assets/dw.json`) it takes the whole file apart, units, guns
(`odf/*.odf`) and effects (`effects/*.fx`) too.

An addon builds its own files from sources (`internal/build/sources.go`): `assets/<name>/` with an `odf` or a `models` folder becomes `SIDE/<name>.lvl`, `assets/menu/textures` a `menu.lvl` that the menus load too, and each `assets/sound/<name>.req`
becomes `sound/<name>.lvl`. Its missions read them with `AddonFiles.own`.
