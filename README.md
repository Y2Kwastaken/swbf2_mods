# SWBF2 mods

My Star Wars Battlefront II (2005) mods. Each folder has a README.

| Folder                | What it is                                                                                           | Task |
| --------------------- | ---------------------------------------------------------------------------------------------------- | --- |
| `vanilla_plus_menus/` | The stock main menus, made to fit a wide screen, with settings to hide eras and space maps           | `vpm` |
| `netfix/`             | `dsound.dll` that works around online drops and the victory-screen hang                              | `netfix` |
| `bfx_cis_plus/`       | BFX's CIS on a level with the Republic, and two new BX droids                                        | `cisplus` |
| `last_stand/`         | A team is not beaten while a human on it is alive                                                    | `laststand` |
| `conversion_lite/`    | The Conversion Pack's land maps alone, with stock and BFX eras                                       | `cvl` |
| `dt_bfx_addon/`       | Battlefront Extreme eras on the Dark Times II maps                                                   | `bdx` |
| `death_watch/`        | Death Watch against the Republic on eight maps, with Pre Vizsla. Not in the pack                     | `deathwatch` |
| `modpack/`            | Battlefront Plus Pack: one installer for all of the above plus BFX and Dark Times II                 | |
| `bf2_haxe/`           | Write missions, match scripts and menus in Haxe instead of Lua, with types. Examples in `examples/` | `taris`, `weapon`, `unit` |
| `bf2/`                | The program that builds all of this, reads the game's files, and holds the install rules             | `bf2` |
| `lab/`                | The real game off screen, to try builds out: every unit and gun checked, photographed, and matches of bots. A program of its own | `lab -- <command>` |
| `research/`           | What was read from the game and from BFX: units and guns, keys and memory pools, the numbers behind `bfx_cis_plus` and `death_watch` | |

What was learned about the game is in `.claude/skills/swbf2-modding/SKILL.md`.

## Building

Everything goes through [Task](https://taskfile.dev) (Fedora: `sudo dnf install go-task`; the command there is `go-task`, elsewhere `task`).
What has not changed is skipped.

```
go-task                      what there is
go-task cisplus              build one mod
go-task cisplus:check        only compile it and try it out in the simulated game
go-task cisplus:install      build it and put it into the game (:uninstall takes it out)
go-task cisplus:zip          the mod by itself, to hand out: bfx_cis_plus/dist/
go-task install              every mod, with BFX and Dark Times II, into the game
go-task zips                 the zip of every mod
go-task release              a new version of everything that is handed out: tested, built, versions raised, tried, in modpack/dist
go-task release:patch        the same without the big Setup, for a small update: under a minute instead of minutes
go-task test                 the tests of the install rules and the tools
go-task lab -- setup         a throwaway copy of the real game, then: go-task lab -- drill MNPm_con (lab/README.md)
```

Needs Go, Haxe 4.3, luajit, Wine, `mingw32-gcc`, `innoextract` and the BF2 Mod Tools. Two paths go in `build.local` here at the root (not in git):

```
BF2_MODTOOLS="$HOME/BF2_ModTools"
SWBF2_GAMEDATA="/path/to/GameData"
```

Each mod has a `mod.json` with its name, version, files and needs: a new version is changed there and nowhere else. How releases work is
in `modpack/README.md`.
