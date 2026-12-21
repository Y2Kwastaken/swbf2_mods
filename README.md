# SWBF2 mods

My Star Wars Battlefront II (2005) mods. Each folder has a README.

| Folder                | What it is                                                                                           |
| --------------------- | ---------------------------------------------------------------------------------------------------- |
| `bf2_haxe/`           | Write missions and menus in Haxe instead of Lua, with types. Builds the addons below                 |
| `bf2_tools/`          | Scripts that read and write the game's files, and run the Mod Tools                                  |
| `vanilla_plus_menus/` | The stock main menus, made to fit a wide screen, with settings to hide eras and space maps           |
| `netfix/`             | `dsound.dll` that works around online drops and the victory-screen hang                              |
| `dt_bfx_addon/`       | Battlefront Extreme eras on the Dark Times II maps, in Haxe (`bf2_haxe/build.py dt_bfx_addon`)       |
| `conversion_lite/`    | The Conversion Pack's land maps alone, with stock and BFX eras (`bf2_haxe/build.py conversion_lite`) |
| `bfx_cis_plus/`       | BFX's CIS on a level with the Republic, and two new BX droids (`bf2_haxe/build.py ../bfx_cis_plus`)  |
| `last_stand/`         | A team is not beaten while a human on it is alive (`bf2_haxe/build.py ../last_stand`)                 |
| `modpack/`            | Battlefront Plus Pack: one installer (a window, for non-technical players) for all of the above plus BFX and Dark Times II |
| `research/`           | What was read from BFX and the game: numbers behind `bfx_cis_plus`, how a match is lost (`last-stand.md`) |

The test mod `bf2_haxe/examples/weapon` gives the clone rifleman a one-hit gun, stock and BFX.
Settings (paths to the Mod Tools and the game) go in `build.local` here, at the root.

Releases are built into each folder's `dist/`, which git ignores along with other mods' files. `modpack/build_modpack.py` gathers every mod's
build into the pack and reads BFX 2.2's installer and Dark Times II from `mods/` (not in git); see `modpack/README.md`.

What was learned about the game is in `.claude/skills/swbf2-modding/SKILL.md`.
