# Battlefront Plus Pack

One installer for eight parts: Battlefront Extreme 2.2, Dark Times II: Rising Son, Vanilla Plus Menus, net fix, BFX CIS Plus, Last Stand,
Conversion Lite and BFX for Dark Times. It is for people who are not technical.

| File | For | Made by |
| --- | --- | --- |
| `Battlefront_Plus_Pack_<version>_Setup.exe` (about 700 MB) | people who do not have the pack, or want to start clean | `go-task release` |
| `Battlefront_Plus_Pack_<version>_Patch.exe` (about 50 MB) | people who have it, any version since 0.1 | `go-task release:patch`, `go-task release` |
| `<Mod>_v<version>.zip` | people who want one mod | `go-task release`, or `go-task <mod>:zip` for one |

All of them are [Inno Setup](https://jrsoftware.org/isinfo.php) installers for Windows; on Linux they run under Wine. The zips also have
`install-linux.sh`, which needs no Wine. They are not signed: Windows shows "Windows protected your PC" (More info > Run anyway).

- BFX and Dark Times II **ship in the pack** (the owner's decision, 2026-12-20). They are installed, replaced and removed like the rest,
  and what stands on them goes with them: taking BFX out takes BFX CIS Plus and BFX for Dark Times out, taking Dark Times II out takes
  BFX for Dark Times out, and putting BFX in again puts BFX CIS Plus's patch back on it.
- The 1.3 patch is a **need that the pack does not bring** (it replaces core game files).
- It never touches `BattlefrontII.exe`, the 1.3 patch or other people's mods.

## Making a release

1. `go-task release:patch` for a small update, `go-task release` for one with a new Setup; `-- 0.3` after either picks the number.
   The Setup is most of the time (700 MB to compress, then to unpack again as a test). Without a new one, people who do not have the pack
   install the last Setup and then the patch.
2. Commit what it changed: the raised versions and `releases/<version>.json`.
3. Hand the files out. **Nothing is uploaded by the build.**

In order, it stops at the first thing that is wrong:

- runs `go-task test` and builds every mod;
- raises the pack's version (the last number, unless `pack.json` has a new one already) and that of each mod whose files are not those of the last
  release. A number that you raised yourself stays: do that when a mod got more than small changes;
- makes the Setup, the Patch (for every version since the first), a zip of each mod and the source of Vanilla Plus Menus, and writes
  `releases/<version>.json`: the hash of every file in the pack;
- runs the Setup on a made-up game folder, and the Patch on one with the last main release (if its Setup is still in `dist/`), and compares every file.

It all goes to `modpack/dist/` of the repository itself, also from a git worktree: the installers, and `Single_mods_<version>/`.
A version that was made before with other files is refused. `bf2 release main` and `bf2 release patch` make one installer and nothing else.
The game with the last main release in it is kept in `modpack/build/game_with_<version>`, so that trying a patch takes seconds.

A **patch** has the whole files that differ from an older main release (`releases/`), not pieces of files. By default that is the first one there
was, so one patch is for everybody; `bf2 release patch --from 0.2.3` makes a smaller one, for people who have that version or a later one. It is cumulative: it brings that version *and every later one* to the new
version, so nobody has to install two patches in a row. It only updates what a player has installed.

A file that the patch has goes in whatever is in the game now: changed, copied there by hand, deleted, or BFX installed again. Our files outside
our own folders (DLLs, loaders, menus, BFX's patched `mission.lvl`) and the `addme.script` of our addons are in every patch for that reason.
Another mod's DLL in the place of ours stays, with a warning. A patch changes nothing and asks for the main release only when the pack is not
installed, when a file that it does *not* have is missing or has another size, when another mod changed BFX's `mission.lvl`, or when the installed
version is older than the patch goes back.

With Conversion Lite in the game, both kinds of release also switch the 1.3 patch's map colors on: `noColors.txt` goes to `mod_backups`, and comes
back with an uninstall. A player who switches the colors off again after that keeps them off.

The same sources give the same files on any computer and in any folder, so a mod that did not change adds nothing to a patch.

## What an install does

Inno Setup (`installer.iss`) is the window, the compression and the entry in the list of installed programs. Everything that touches the game is
done by `helper.exe` inside it (`../bf2/cmd/helper`, rules in `../bf2/internal/install`):

- It finds the game (Steam libraries, GOG), and refuses to run while the game is open.
- Before a file is replaced or removed, the old one is moved to `GameData/modpack_undo` and written down there. If anything fails, or the PC
  goes off, everything goes back to how it was: at once, or at the start of the next run.
- `GameData/modpack_manifest.json` says what is installed, with hashes; `modpack_install.log` what every run did.
- `GameData/modpack` has the uninstaller.

`../bf2/bin/bf2 pack` runs the same rules from a terminal: `scan`, `plan`, `install`, `reset`, `repair`, `patch`, `uninstall`, with
`--game "<GameData>"`, `--payload <folder>` and `--only vpm,cisplus`. `go-task install` is that with the pack that was just built.

## What goes in

`pack.json` lists the parts in install order. Each is a folder with a `mod.json`:

| In `mod.json` | |
| --- | --- |
| `id`, `title`, `version`, `about` | `about` is shown in the installer |
| `needs`, `wants`, `provides` | what it cannot do without (`patch13`, `bfx`, `dt2`), what it is better with, which need it satisfies |
| `kind`, `output` | what the build makes: `addon` (a folder in `GameData/addon`), `match` (a script run in every match), `menus`, `dll` or `files`, and where |
| `dllMarker`, `loaderMarker` | text inside a DLL or loader that says it is ours |
| `compile` | the C sources of a DLL, and options for the compiler |
| `items` | files that are not from a build: `file`, `tree`, `loader` (the first free `custom_gc_N` or `user_script_N` from 11 up) or `patch` (the `mission.lvl` of an addon) |

Not in git (`mods/` is ignored):

- `mods/bfx_2.2_setup.exe`: BFX's installer, opened with `innoextract` into `mods/BFX_2.2_unpacked`. **Never run it.** The build stops when
  the `mission.lvl` in it is not the one that BFX CIS Plus patches.
- `mods/Dark_Times_II_-_Rising_Son/app`: Dark Times II's files, already unpacked (the 1.3 patch in that folder is left out).

Inno Setup itself is downloaded once (its hash is checked) and lives in a Wine folder of its own, `~/.wine-bf2inno`.

## How it finds what is ours

`../bf2/internal/install/known.go`: the strings our loaders and DLLs carry (`vpm_LoaderSlot`, `swbf2_netfix`, ...), the names our files have
always had, our addons' folders, BFX's and Dark Times II's folders and files, and Dark Times II's loader (found by the text inside it).
A mod outside of the pack (Death Watch) is not in that list: its own installer knows the addon that it brings.
That is how it finds installs with no manifest, also those of the old installer. Rules worth knowing:

- Loaders are taken out from the top: the 1.3 patch stops at the first missing number, so a loader with another mod's after it stays.
- Dark Times II's `custom_gc_11.lvl` must stay in slot 11. A clean start installs it first so the other loaders take 12 and up;
  an install over another mod's loader in 11 is refused with "Start clean".
- BFX's `mission.lvl` is replaced only when its hash is BFX 2.2's original (or already ours); a patched one with no copy of the original
  stays, with a warning. The original is kept in `mod_backups`. Uninstall puts it back; taking BFX itself out drops the spare copy.
- A DLL that is not ours (no marker inside) is left alone, with a warning.
- Settings (`Vanilla_Plus_Menus.cfg`) stay unless the player says otherwise; setups of the old Modern Shell UI are carried over once.
- Programs the player installed with BFX's or Dark Times II's own installers leave entries in Windows' app list; removing the files leaves them. Harmless.

## Testing notes for the next agent

- `go-task test`: the install rules run on made-up game folders, including a stop after every single change, damaged and missing files, and
  patches from several versions. Break a rule on purpose to check that a test fails when it should.
- A throwaway game folder: `data/_lvl_pc/`, `addon/AAA-v1.3patch/addme.script` and an empty `BattlefrontII.exe`. Run an installer without its window:
  `wine Setup.exe /VERYSILENT /SUPPRESSMSGBOXES /DIR='Z:\...\GameData'`, with `/COMPONENTS="vpm,netfix"` for some of the mods and
  `/LOG='Z:\...\log.txt'`. Give each test a Wine folder of its own (`WINEPREFIX`): a copy
  of `~/.wine-bf2inno`, as `bf2 release try` does. Do not let Wine make a new one: 11.23 looped for half an hour on that, at 100% CPU, copying `winmetadata`. `BFPLUS_IGNORE_RUNNING=1` skips the check for an open game.
- `SWBF2_GAMEDATA=<folder> go-task netfix:install` tries a mod on another folder than the real game.
- On a copy of a real game folder made with `cp -al` (hard links, no disk) **break the link of `modpack_install.log` first**
  (`cp --remove-destination`): it is appended to in place, and a test run once wrote into the player's real log through the shared inode.
- Install into the player's real game only while it is closed (`pgrep -f '[G]ameData.BattlefrontII'`), and only when the owner has said to.
- Here installers can only be tried under Wine. What they do on a real Windows PC is not checked.
