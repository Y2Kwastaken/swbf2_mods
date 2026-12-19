# SWBF2 mods

My Star Wars Battlefront II (2005) mods. Each folder has a README.

| Folder                | What it is                                                                                           |
| --------------------- | ---------------------------------------------------------------------------------------------------- |
| `bf2_haxe/`           | Write missions and menus in Haxe instead of Lua, with types. Builds the addons below                 |
| `bf2_tools/`          | Scripts that read and write the game's files                                                         |
| `vanilla_plus_menus/` | The stock main menus, made to fit a wide screen, with settings to hide eras and space maps           |
| `netfix/`             | `dsound.dll` that works around online drops and the victory-screen hang                              |
| `dt_bfx_addon/`       | Battlefront Extreme eras on the Dark Times II maps, in Haxe (`bf2_haxe/build.py dt_bfx_addon`)       |
| `conversion_lite/`    | The Conversion Pack's land maps alone, with stock and BFX eras (`bf2_haxe/build.py conversion_lite`) |

Releases are built into each folder's `dist/`, which git ignores along with other mods' files.

What was learned about the game is in `.claude/skills/swbf2-modding/SKILL.md`.
