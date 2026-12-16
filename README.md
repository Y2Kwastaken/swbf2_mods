# SWBF2 mods

My Star Wars Battlefront II (2005) mods. Each folder builds on its own.

| Folder                 | What it is                                                                                     |
| ---------------------- | ---------------------------------------------------------------------------------------------- |
| `modern_shell_ui/`     | New main menus, in-game menus and HUD options                                                  |
| `netfix/`              | `dsound.dll` that works around online drops and the victory-screen hang                        |
| `dt_bfx_addon/`        | Battlefront Extreme eras on the Dark Times II maps, in Haxe (`bf2_haxe/build.py dt_bfx_addon`) |
| `bfx_recolored_addon/` | Gives the 13 converted maps with BFX eras their own color in the map list, in Haxe             |
| `bf2_haxe/`            | Write missions in Haxe instead of Lua, with types                                              |

`tools/` has two readers for other mods' files: `lvlscan.py` (lists or extracts the
scripts in a .lvl) and `luaread.py` (prints a compiled script readably). `lvltext.py`
writes the text file (names of units and maps) that the two mission mods ship.

Releases are built into each folder's `dist/`, which git ignores, along with
game files, other people's mod files and network logs.
