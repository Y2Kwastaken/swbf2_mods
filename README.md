# SWBF2 mods

My Star Wars Battlefront II (2005) mods. Each folder builds on its own.

| Folder                 | What it is                                                                                     |
| ---------------------- | ---------------------------------------------------------------------------------------------- |
| `vanilla_plus_menus/`  | The stock main menus, made to fit a wide screen, with settings to hide eras and space maps     |
| `netfix/`              | `dsound.dll` that works around online drops and the victory-screen hang                        |
| `dt_bfx_addon/`        | Battlefront Extreme eras on the Dark Times II maps, in Haxe (`bf2_haxe/build.py dt_bfx_addon`) |
| `conversion_lite/`     | The Conversion Pack's land maps alone, with stock and BFX eras, in Haxe                        |
| `bf2_haxe/`            | Write missions in Haxe instead of Lua, with types                                              |

`tools/` has scripts for reading and writing game files, see its README.

Releases are built into each folder's `dist/`, which git ignores along with other mods' files.
