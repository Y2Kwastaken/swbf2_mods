# SWBF2 mods

My Star Wars Battlefront II (2005) mods. Each folder builds on its own.

| Folder                 | What it is                                                                                     |
| ---------------------- | ---------------------------------------------------------------------------------------------- |
| `vanilla_plus_menus/`  | The stock main menus, made to fit a wide screen, with settings to hide eras and space maps     |
| `netfix/`              | `dsound.dll` that works around online drops and the victory-screen hang                        |
| `dt_bfx_addon/`        | Battlefront Extreme eras on the Dark Times II maps, in Haxe (`bf2_haxe/build.py dt_bfx_addon`) |
| `bfx_recolored_addon/` | Gives the 13 converted maps with BFX eras their own color in the map list, in Haxe             |
| `bf2_haxe/`            | Write missions in Haxe instead of Lua, with types                                              |

`tools/` has scripts that read other mods' files and one that writes the text file (names of
units and maps) that the two mission mods ship. `tools/README.md` explains each.

Releases are built into each folder's `dist/`, which git ignores, along with
game files, other people's mod files and network logs.
