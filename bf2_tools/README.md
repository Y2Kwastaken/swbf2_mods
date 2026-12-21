# bf2_tools

Small Python scripts for looking inside `.lvl` files, and the parts that `bf2_haxe/build.py` builds with. They need Python 3 and
nothing else (the build also needs Haxe, luajit and Wine). Run them from the root of the repo. The readers do not change the file they read.

| Tool          | What it does                                                          |
| ------------- | --------------------------------------------------------------------- |
| `lvlscan.py`  | Lists the scripts in a `.lvl`, or extracts them                       |
| `luaread.py`  | Prints an extracted script so that it reads almost like Lua           |
| `dis50.py`    | Prints an extracted script as bytecode, one line for each instruction |
| `lvl.py`      | Chunks, names as numbers, finding files. Not a command: every other script here uses it |
| `lvltext.py`  | Reads and writes a `core.lvl` with text. Not a command |
| `modtools.py`, `slots.py` | Settings and the Mod Tools under Wine; loader files for the 1.3 patch. Not commands |
| `worldscan.py` | list the objects of a map's world with their properties (`worldscan.py CDN.lvl vehicle_spawn controlzone`): which vehicle stands where, who holds which post |
| `luac50.py` | read and change the compiled Lua 5.0 scripts of the game (a mission's `scr_` chunk): swap the names a call is given, add names to a `ReadDataFile`, add a read after one; `lvl.edit_scripts` puts them back in a `mission.lvl` |
| `haxelua.py`, `lua50.py`, `shim.lua`, `sim.lua`, `sim_match.lua` | Haxe to Lua the game can run, and the simulated game; see `bf2_haxe/README.md` |
| `weapons.py`, `units.py` | `show <side.lvl> <class>` prints a gun or a unit with its parents and their values. The build writes new ones with them |
| `assets.py`, `gen_names.py`, `check_names.py` | Copying and trimming files, the typed names (`bf2_haxe/README.md`) |
| `installer/` | `Install.bat` and `install.sh` for the zip of a `ScriptMod` (`build.py --dist`) |
| `modl.py`, `anims.py`, `combos.py`, `textures.py` | Compiled models, animation banks, melee combos and textures back to the `.msh`, `.combo` and `.png` files they are made from |

## Reading a script

The game's scripts are compiled. First get them out of the `.lvl`, then read them with one of the other two:

```
python3 bf2_tools/lvlscan.py some.lvl                        # what is in it?
python3 bf2_tools/lvlscan.py -x /tmp/scripts some.lvl        # extract everything
python3 bf2_tools/luaread.py /tmp/scripts/some_script.luac
```

## lvlscan.py

```
python3 bf2_tools/lvlscan.py <file.lvl> [more files]
python3 bf2_tools/lvlscan.py -x <folder> <file.lvl> [more files]
```

Lists each script's name and size in bytes:

```
== vanilla_plus_menus/build/out/slots/custom_gc_12.lvl 632
  custom_gc_12                     572  info=01
```

With `-x` it also writes each one to `<folder>/<name>.luac`.

- `-x` has to come first. The folder is made if it isn't there.
- Scripts with the same name overwrite each other, so use a new folder for each `.lvl`.
- It also reads an addon's `addme.script`, which is the same kind of file.
- It shows scripts only, not textures, models or text.

## luaread.py

```
python3 bf2_tools/luaread.py <script.luac> [more files]
```

The one to start with. It puts whole expressions back together:

```
 16:
r0 = ScriptCB_IsFileExist("vanilla_plus_menus.lvl")
if (r0 == 0) skip
goto 25
```

- `if ... skip` means: if this is true, the next line is skipped. Here: if `r0` is 0, don't go to 25.
- `goto 25` goes to the line marked ` 25:`.
- `r0`, `r1` are values without a name, `p0`, `p1` a function's parameters, and `up_x` is a variable from the function
  around it.
- The output is for reading. It is not Lua that you can run, and it can be wrong in complicated places. Check those
  with `dis50.py`.

## dis50.py

```
python3 bf2_tools/dis50.py <script.luac>
```

Longer and harder to read, but it shows exactly what the game runs. It takes one file at a time.

```
    16 [   0] GETGLOBAL r0 = ScriptCB_IsFileExist
    17 [   0] LOADK     r1 = "vanilla_plus_menus.lvl"
    18 [   0] CALL      r0(args r1..+1) -> 1
```

Each line has the instruction's number, the line in the original script (0 if that was left out), the instruction, and
what it does. `args r1..+1` means one argument, starting at `r1`; `-> 1` means it gives back one value. Functions inside
the script come after it, as `main/0`, `main/1` and so on.

## lvltext.py

While an addon's map runs, the game uses the addon's `core.lvl` in place of its own, so that file needs all of the game's
text too. This makes one. `bf2_haxe/build.py` does it for you when it builds an addon. From your own script:

```python
import sys
sys.path.insert(0, "bf2_tools")
from lvltext import core_lvl, fnv, read_texts

game = "<game folder>/GameData"
data = core_lvl({"mapname.name.ABC": "My Map"}, game)
open("core.lvl", "wb").write(data)   # a new file, never the game's own

print(fnv("mapname.name.ABC") in read_texts("core.lvl")["english"])   # True
```

- `core_lvl(texts, gamedata, borrowed)` gives back the file's contents: the game's text with yours added, or in its place,
  in every language. Optional: `borrowed`, a list of `(another addon's core.lvl, map id)` whose map names to take over;
  `extra`, entries by language and key number for what the game has no text for; `without`, keys to leave out.
- `names_lvl(keys, gamedata)` gives back a small file with only the game's text for these keys, for a mission to read.
- `read_texts(file)` gives the text of a `core.lvl` by language. Keys are stored as numbers; `fnv(key)` turns a key into
  its number. It stops with an error if it finds too little English text, so it only reads complete `core.lvl` files.

## Good to know

- `IndexError: list index out of range` from `lvlscan.py` or `dis50.py` means that you gave it no file. `luaread.py`
  prints nothing then.
- An `AssertionError` from `luaread.py` or `dis50.py` means that the file is not a compiled script. Use `lvlscan.py -x`
  on a `.lvl` first.
- Other people's scripts are theirs: read them to make mods work together, but don't ship them.
