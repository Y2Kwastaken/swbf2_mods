# SWBF2 mods

My Star Wars Battlefront II (2005) mods. Each folder builds on its own.

| Folder | What it is |
| --- | --- |
| `modern_shell_ui/` | New main menus, in-game menus and HUD options |
| `netfix/` | `dsound.dll` that works around online drops and the victory-screen hang |
| `bfx_dark_times/` | Battlefront Extreme eras on the Dark Times II maps |

`tools/` has two readers for other mods' files: `lvlscan.py` (lists or extracts the
scripts in a .lvl) and `luaread.py` (prints a compiled script readably).

Releases are built into each folder's `dist/`, which git ignores, along with
game files, other people's mod files and network logs.
