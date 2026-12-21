# Battlefront Plus Pack

One installer for eight parts: Battlefront Extreme 2.2, Dark Times II: Rising Son, Vanilla Plus Menus, net fix, BFX CIS Plus, Last Stand,
Conversion Lite and BFX for Dark Times. It is for people who are not technical: a window finds the game, asks what to do
(install, start clean, repair, uninstall), which parts, shows what it will change, and does it.

- BFX and Dark Times II **ship in the pack** (the owner's decision, 2026-12-20). They are installed, replaced and removed like the rest,
  and what stands on them goes with them: taking BFX out takes BFX CIS Plus and BFX for Dark Times out, taking Dark Times II out takes
  BFX for Dark Times out, and putting BFX in again puts BFX CIS Plus's patch back on it.
- The 1.3 patch is a **need that the pack does not bring** (it replaces core game files).
- It never touches `BattlefrontII.exe`, the 1.3 patch or other people's mods.

Status: the engine, the window and the command line work and are tested (the window in headless Chromium and Firefox, the Windows program under
Wine: scan, install into a throwaway game folder, Browse, close). **Not yet tried on a real Windows PC.** The pack version (`VERSION`) is not shown in the game's menus yet.

## Build

```
./build_modpack.py              builds each mod from its project (CVL takes a while, a few minutes in all), then the pack
./build_modpack.py --no-build   uses what is in each project's build folder (for trying things; not for a release)
./build_modpack.py --dist       also dist/Battlefront_Plus_Pack_v<version>.zip (about 1 GB)
```

`build/` is emptied on every run. Outputs: `build/modpack_files/` (`payload.json` and the files it names; hard links, no extra disk)
and `build/program/`:

| File | What |
| --- | --- |
| `Battlefront Plus Pack.exe` | Windows, built with `-H=windowsgui` (no black console box): the window |
| `Battlefront Plus Pack (command line).exe` | Windows, same program with a console (a windowsgui exe loses stdout, so tests and scripts use this one) |
| `battlefront_plus_pack` | Linux and Steam Deck, does both |

Needs `go` (no cgo, it cross-compiles; no Windows toolchain needed) and `innoextract`. Inputs that are not in git (`mods/` is ignored):

- `mods/bfx_2.2_setup.exe`: BFX's installer, opened with `innoextract` into `mods/BFX_2.2_unpacked` (once; `.done` marks it). **Never run it.**
  The builder stops when the `mission.lvl` in it is not the one BFX CIS Plus patches (`originalSha`).
- `mods/Dark_Times_II_-_Rising_Son/app`: Dark Times II's files, already unpacked (`addon/BDT` and `custom_gc_11.lvl`; the 1.3 patch in
  that folder is left out).
- Each mod's own build output (`vanilla_plus_menus/haxe/build/out`, `netfix/build/dsound.dll`, `bfx_cis_plus/build/out`, `last_stand/build/out`,
  `conversion_lite/build/addon/CVL`, `dt_bfx_addon/build/addon/BDX`). The VPM release zip can be older than its source, so the pack builds
  VPM itself with `vanilla_plus_menus/build.sh`.
- Go leaves its output dated 1970 and Python's zip defaults to 1980: the builder stamps both with the build time.

Tests: `cd installer && gofmt -l . && go vet ./... && go test -count=1 ./...`.

## Use

Double-click the program: a window opens (a small web page served on this PC only, `127.0.0.1` on a random port with a secret in the
address and every request checked for it and for the host name; shown in Edge or Chrome's app mode, or the default browser). It ends
when the window closes (the page pings; 20 s without a ping). Pages: the game's folder (found in Steam libraries and GOG paths, or
Browse), what to do, which parts (**everything is ticked by default**; a part that needs another one from the pack ticks it, one that
nothing can supply is grayed out), what will change (plain sentences, every step on request), progress, done. The last page shows the
Steam launch options when the menus or the net fix went in: `WINEDLLOVERRIDES="dsound=n,b" %command% /resolution 1920 1080` on Linux
and Steam Deck, only `/resolution 1920 1080` on Windows (the game takes the two numbers separated by a space).

If the window does not open by itself, a box shows the address to paste into a browser (after 12 seconds), and what the program tried is in
`Battlefront Plus Pack - start log.txt` beside it. **Under Wine** the program is a Windows one: Browse opens Wine's own folder dialog, and a
Linux path pasted into the box (`/home/me/.../GameData`, quotes or `file://` are fine) is read as the same place on the `Z:` drive. A browser
never tells a page where a dropped folder is, so dropping one only shows a hint (it used to end in Firefox's "may not load or link to file:///").
The program ends when the window closes, when Close is pressed on the last page, or 90 seconds after an install has finished (a tab left
open on "All done" would otherwise keep it, and under Wine the whole Wine server, running).

Code: `installer/main.go` (modes, flags), `installer/gui/server.go` (API: `init`, `scan`, `plan`, `apply`, `progress`, `browse`, `ping`,
`quit`) and `installer/gui/web/index.html` (one page, embedded with `go:embed`, no libraries; wording is plain English on purpose),
`installer/engine/*` (everything that touches the game folder).

## Command line (for testing and scripts)

```
battlefront_plus_pack scan --game "<GameData>"                        what is there, what is ours
battlefront_plus_pack plan reset --only vpm,cisplus --game "<GameData>"   the steps, nothing changed
battlefront_plus_pack install --only bfx,dt2,vpm,netfix,cisplus,laststand,cvl,bdx --game "<GameData>"
battlefront_plus_pack reset|install|repair|uninstall [--only a,b] [--delete-settings]
battlefront_plus_pack --no-window --payload <folder>                  the window's server alone (prints the address)
```

The pack's files are read from `modpack_files` beside the program (`--payload` to say another). Components, in install order:
`bfx`, `dt2`, `vpm`, `netfix`, `cisplus`, `laststand`, `cvl`, `bdx`. A run writes `modpack_manifest.json` (what it installed, with hashes) and appends
to `modpack_install.log` in GameData. The game must be closed (`BFPLUS_IGNORE_RUNNING=1` skips that check, for tests only).

## payload.json

Per component: `id`, `title`, `version`, `about` (shown in the window), `size` (bytes), `needs` (`patch13`, `bfx`, `dt2`), `wants` (works
without, with less), `provides` (the need it satisfies: `bfx`, `dt2`), and `items` of kind `file`, `tree`, `loader` (the first free
`custom_gc_N` or `user_script_N` from 11 up, or the number that is ours already) and `patch` (the `mission.lvl` of an addon, replaced when
it is the original or ours; the original is kept in `mod_backups`). The need rules are in `engine/scan.go` (`Missing`) and
`engine/run.go` (`addDependents`, `closeOver`, `slotConflict`).

## How it finds what is ours

`installer/engine/known.go`: the strings our loaders and DLLs carry (`vpm_LoaderSlot`, `swbf2_netfix`, ...), the names our files have
always had, our addons' folders, BFX's and Dark Times II's folders and files, and Dark Times II's loader (found by the text inside it).
That is how it finds installs with no manifest. Rules worth knowing:

- Loaders are taken out from the top: the 1.3 patch stops at the first missing number, so a loader with another mod's after it stays.
- Dark Times II's `custom_gc_11.lvl` must stay in slot 11. A clean start installs it first so the other loaders take 12 and up;
  an install over another mod's loader in 11 is refused with "Start clean".
- BFX's `mission.lvl` is replaced only when its hash is BFX 2.2's original (or already ours); a patched one with no copy of the original
  stays, with a warning. Uninstall puts the original back; taking BFX itself out drops the spare copy.
- A DLL that is not ours (no marker inside) is left alone, with a warning.
- Settings (`Vanilla_Plus_Menus.cfg`) stay unless `--delete-settings`; setups of the old Modern Shell UI are carried over once.
- Programs the player installed with BFX's or Dark Times II's own installers leave entries in Windows' app list; removing the files leaves them. Harmless.

## Testing notes for the next agent

- Engine tests (`installer/engine/engine_test.go`) run on made-up game folders: install and uninstall leave a bare game as it was, an
  uninstall takes BFX and Dark Times II out (and what stands on them), a messy reset, loader numbering, BFX that is not 2.2, a patched BFX
  with no copy of the original, repair, dry run, needs met by the same run, the Dark Times II slot. Break a rule on purpose to check that a
  test fails when it should.
- Try changes on a copy of a real game folder with `cp -al` (hard links, no disk), but **break the link of `modpack_install.log` first**
  (`cp --remove-destination`): it is appended to in place, and a test run once wrote into the player's real log through the shared inode.
  Deleting and `copyFile` (temporary name, then rename) are safe on hard links; `os.WriteFile` and appends are not.
- The window: start `--no-window --payload build/modpack_files`, then drive the page with headless Chromium over the DevTools protocol
  (`chromium-browser --headless=new --remote-debugging-port=...`, `Runtime.evaluate`, `Page.captureScreenshot`) at 920x760. The page's
  state is the global `S`; the buttons are `#next` and `#back`, modes `[data-m=...]`, parts `[data-c=...]`.
- The Windows program runs under Wine (scan, plan, install, the window's server, Browse, Close, auto-close). Start it with `wine ./prog.exe --window --payload <folder>`
  (`--payload` only counts after `--window` or `--no-window`; first it is a command). It is a window program, so its address is in
  `Battlefront Plus Pack - start log.txt` beside it, not on a console. `wineserver -k` between runs; `WINEDEBUG=-all`.
- An install can be tried in a throwaway game folder: `data/_lvl_pc/`, `addon/AAA-v1.3patch/` and an empty `BattlefrontII.exe`. The whole pack installs in seconds (hard links).
  Under Wine a Linux path is `Z:\...`; the box takes a Linux path too (`engine.NormalizePath`).
- To see what the real Firefox does, drive it over WebDriver BiDi: `firefox --headless --no-remote --profile <dir> --remote-debugging-port=9333`, then a websocket to
  `/session` (`session.new`, `browsingContext.navigate`, `script.evaluate`, `log.entryAdded`); Node 22 has `WebSocket`. Firefox's `--screenshot` is taken at load, before the page's
  first request ends, so it shows "Starting..." for a page that works.
- Things that went wrong and are tested for: the list of games was `null` when none was found (JSON), and the page read its length and never left "Starting..." (a Windows PC
  with the game in an unusual place would do the same; `TestFindGamesNoneIsEmptyList`); a dropped folder made Firefox say "may not load or link to file:///" (a page is never
  told where a dropped folder is: the drop is stopped and a hint shows); Browse needed PowerShell, which Wine has no copy of (now shell32's folder dialog).
- Install into the player's real game only while it is closed (`pgrep -f '[G]ameData.BattlefrontII'`), and only when the owner has said to.
