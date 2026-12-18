<h1 align="center">Modern Shell UI</h1>

<p align="center">A cleaner, flatter look for the <b>Star Wars Battlefront II (2005) Classic</b> PC menus.<br>
Runs on top of the <b>Unofficial v1.3 patch</b>. No game or patch files are replaced.</p>

![Singleplayer mode cards](docs/screenshots/singleplayer.jpg)

> **Status: v1.4.** Every part listed below was checked in game, except that the new Instant Action
> settings (space maps and eras) were only partly checked. Multiplayer Create and
> Leaderboard have not yet been checked in widescreen.
> It's built and tested on Linux (Proton). It's plain game data, so it should behave the same on Windows.

## Features

- **Flat dark-and-amber style.** Buttons, tabs, frames, lists, dropdowns, checkboxes, radio buttons,
  sliders and scrollbars all swap their bevelled metal textures for flat ones. Selected text is amber;
  everything else is soft white.
- **One top bar.** Singleplayer / Multiplayer / Options / Profile and the minimize and quit buttons
  share one compact row.
- **Mode cards.** Singleplayer opens on cards for Instant Action, Galactic Conquest and Campaign,
  with Career underneath. Multiplayer opens on cards for Join, Create and Leaderboard, with the
  online login underneath.
- **Keyboard-friendly.**
  - **1 / 2 / 3** pick a card.
  - **Tab** switches between Singleplayer and Multiplayer.
  - **Esc** on any Singleplayer or Multiplayer page goes back to its cards. It saves your profile
    first if it changed, the same as the game does.
  - **Space**, **Enter** or **Esc** skips the logos when the game starts, like a click does.
  - **Enter** on the GameSpy login page logs in, the same as its Login button.
- **"Last played" tag.** The card for the mode you played last is marked, even after a match.
- **Tidier pages.**
  - Campaign and Galactic Conquest lists get titles, left-aligned text and grouped buttons.
  - Options open on Video and are ordered Video, Controls, Game, Audio, Online. The Game and
    Online pages are moved up under the top bar.
  - The Profile screen is more compact, with its buttons in one row.
- **Full-screen menus (optional).** Add `/resolution 1920 1080` to the game's launch options and
  the main menus fill a 16:9 screen at full size instead of a 4:3 box. See [Widescreen](#widescreen).
- **New background.** Warm charcoal with a soft amber glow replaces the blueprint and starfield art.
- **Settings page.** Options > Modern UI has:
  - Accent colour: amber, blue, green or red.
  - Start screen: the mode cards, or straight into Instant Action.
  - Background: the modern one, or the game's own art.
  - Remember map picks: Instant Action and Create Game keep your ticked modes, eras and playlist.
  - Instant Action space maps: Hide leaves them out of the map list there. Create Game keeps them,
    and so do playlists and saved setups that have them.
  - Instant Action eras: opens a list of the eras your maps have, to hide the ones you don't play.
    Maps that only have hidden eras go too. Create Game, playlists and setups keep them.
  - HUD size (in game): 70% (the default), 85% or 100%. The corner panels (weapons and health,
    minimap and objectives, team scores) shrink toward their corners; text keeps its full size and
    the crosshair stays as it is. Applies from the next map. Needs `dinput8.dll`, which also makes
    the kill feed 30% larger and the team scores lighter blue and red, at every size.
  - HUD blue panels (in game): off by default, which takes out the blue panels behind the weapons
    and the score banner at the top. Needs `dinput8.dll`.

  Settings are saved by the optional `dinput8.dll` (see [Install](#install)).
- **Saved setups.** Three named slots on Instant Action and Create Game. Save setup and Load setup
  each open a list of the slots; saving asks for a name, loading fills in the modes, eras and playlist. Both screens share the slots,
  so a playlist built offline can be loaded to host online. Maps that aren't installed any more are
  skipped.
- **Cleaner era list.** With several maps picked, eras none of them has (such as KotOR) are hidden,
  and each era shows its mod's own name (Dark Times instead of "123 Clone Wars").
- **In-game menus too.**
  - The pause menu, in-game options, class select and end-of-match stats share the same style.
  - Class select gets solid panels, larger weapon text, and no stray empty slot.

| | |
| --- | --- |
| ![Multiplayer mode cards](docs/screenshots/multiplayer.jpg) | ![Instant Action](docs/screenshots/instant_action.jpg) |
| ![Profile](docs/screenshots/profile.jpg) | ![Pause menu](docs/screenshots/pause_menu.jpg) |
| ![Class select](docs/screenshots/class_select.jpg) | ![End of match](docs/screenshots/end_of_match.jpg) |

## Install

You need Star Wars Battlefront II (2005) **Classic** for PC, and the
**Unofficial v1.3 patch r129 or newer**.

Unzip the release, then run its installer on the game's `GameData` folder (the one with
`BattlefrontII.exe`):

- **Windows:** drag `GameData` onto `Install.bat`, or double-click `Install.bat`. It finds the
  default Steam folder, or asks for the path.
- **Linux / Steam Deck:** `bash install.sh "<game folder>/GameData"`

The installer picks free slot numbers by itself (see [Slots](#slots)) and copies:

| File | What it does |
| --- | --- |
| `data/_lvl_pc/modern_shell_ui.lvl` | Main menus. |
| `data/_lvl_pc/modern_shell_ui_ingame.lvl` | In-game menus. |
| `data/_lvl_pc/custom_gc_<N>.lvl`, `user_script_<N>.lvl` | Small loaders the 1.3 patch finds by number; they load the two files above. |
| `dinput8.dll` | Lets the settings page save. Skipped if another mod's `dinput8.dll` is there: then settings and saved setups reset when the game closes. |
| `Modern_Shell_UI.slots` | Which slots the installer used, so a reinstall or uninstall finds them. |

Updating from an older version: run the installer. It turns the old `custom_gc` / `user_script`
file into a loader.

To install by hand: copy `files/modern_shell_ui*.lvl` to `GameData/data/_lvl_pc/`, then from
`files/slots/` the `custom_gc_<N>.lvl` and `user_script_<N>.lvl` whose N is the first number from
11 up that the folder doesn't have yet, and `files/dinput8.dll` to `GameData/`.

On Linux / Steam Deck (Proton), `dinput8.dll` normally loads by itself. If Options > Modern UI says
settings can't be saved, add `WINEDLLOVERRIDES="dinput8=n,b" %command%` to the game's launch options.

**Uninstall:** `Install.bat /uninstall "<game folder>\GameData"` or
`bash install.sh --uninstall "<game folder>/GameData"`. A loader that another mod's file comes
after is kept (it then does nothing), so that mod still loads. Your settings stay in
`GameData/Modern_Shell_UI.cfg`.

### Slots

The 1.3 patch loads `custom_gc_11.lvl`, `custom_gc_12.lvl`, … while it builds the main menus, and
`user_script_11.lvl`, `user_script_12.lvl`, … at the start of every map. It goes in order and stops
at the first missing number, so mods that each take a number must fill 11, 12, 13, … with no gaps.
(10 is the patch itself.)

So the mod itself has fixed file names, and the slot files are only loaders (one for each number
from 11 to 20). The installer uses the first number that is free or already holds the mod. If two
loaders end up installed, only the first one loads the mod. If you later remove a mod below this
one, the numbers above the gap stop loading: run the installer again.

### About dinput8.dll

The game's menu scripts can't open files. The DLL adds two script functions:

- `bfm_LoadSettings()` reads one file, `GameData/Modern_Shell_UI.cfg`.
- `bfm_SaveSettings(text)` writes that same file.

The game loads the DLL because it uses DirectInput. The DLL passes every DirectInput call
straight to Windows' own `dinput8.dll`. It adds the two functions by redirecting one jump in the
game's script setup. It finds that jump by byte pattern and checks it first; if anything doesn't
match, it changes nothing and says why in `Modern_Shell_UI_dll.log`.

It also does the in-game HUD options. When a map loads the game's one-player HUD, the DLL gives
the game its own copy instead, made by `tools/make_hud.py` from the 1.3 patch's HUD: resized,
with or without the blue panels, a larger kill feed and lighter team scores. The game files are
not changed. Source: `src/dll/bfm_dinput8.c`.

## Compatibility

Mod-by-mod notes (v1.3 patch, BFX, Marvel4, BFX_BF1, Dark Times II) are in
[docs/COMPATIBILITY.md](docs/COMPATIBILITY.md).

- Works next to mods that take other `custom_gc` / `user_script` numbers (Dark Times II takes
  `custom_gc_11`): the installer picks the next free one. See [Slots](#slots).
- Other mods that restyle the menus may look mixed with this one.
- Without the `/resolution` launch option the game draws its main menus in a 4:3 box. See
  [Widescreen](#widescreen).
- The in-game scoreboard is drawn by the engine, so it keeps its stock look.

## Widescreen

By default the game draws its main menus in a 4:3 box. Started with a resolution on the command line,
it fills the screen instead, but then draws every menu at a fraction of its size. With this mod
installed, the menus are scaled back up to full size.

In Steam: right-click the game, **Properties**, **Launch Options**, and enter (use your own screen size):

```
%command% /resolution 1920 1080
```

With gamescope, put it after `%command%`:

```
gamescope -W 1920 -H 1080 -f -- %command% /resolution 1920 1080
```

- The background, top bar and mode cards use the full width.
- Pages built for 4:3 keep their own layout, centred at full size. That covers most of the game's and
  the v1.3 patch's pages, such as Options.
- Instant Action and Create Game get a layout of their own. Mode and era checkboxes and the settings
  tabs run in rows across the top (a row wraps to a second line when many maps are picked). The map
  list is a grid over most of the width (four columns of 26 at 16:9), so most map collections fit
  on one page; with more maps, the scrollbar scrolls it by rows. Down the right are the playlist,
  the map description and a large Launch button. On Create Game, the session name, password and
  Internet / LAN choice sit at the top of that column.
- The in-game menus already fill the screen and are unchanged.
- Without the launch option the mod behaves exactly as before.

## How it works

The v1.3 patch loads a `custom_gc_<N>.lvl` loader while it builds the main menus, and a
`user_script_<N>.lvl` loader at the start of every map (see [Slots](#slots)). They load
`modern_shell_ui.lvl` and `modern_shell_ui_ingame.lvl`, each one Lua script plus its textures.

The scripts never edit game files. Instead they wrap a few shared engine and interface functions:

- **Textures:** every button background, frame and small image is swapped for a `bfm_*` texture
  as it's set.
- **Layout:** tab and button-list creation, and screen registration, for layout changes and the
  card screens.
- **Widescreen:** when the screen is taller than 600 units, the engine calls that place, size and
  measure menu parts are scaled, so scripts keep working in 600-tall units. Screens not listed in
  `fullWidthScripts` (`Widescreen.hx`) are built as if the screen were 800 wide, and their anchors are
  pulled into the centered 4:3 area.

A wrapper is put back whenever the game restores its own function.

| Path | Contents |
| --- | --- |
| `haxe/src/` | Both scripts, written in [Haxe](../bf2_haxe/README.md). `ModernShell.hx` is the main menus (built as `modern_shell_ui`) and starts everything there: `Widescreen`, `Textures`, `TopBar`, `MapSelect`, `SettingsPage`, the cards and so on. `InGame.hx` is the menus in a match (built as `modern_shell_ui_ingame`). |
| `haxe/build.hxml`, `haxe/ingame/build.hxml` | What the Haxe compiler is told for each of the two. |
| `src/*.req` | What goes into each `.lvl` (`build.sh` adds the accent-colour textures). |
| `src/dll/bfm_dinput8.c` | The settings DLL (`dinput8.dll`). |
| `tools/make_textures.py` | Draws every texture into `src/textures/` (Python 3 + Pillow). |
| `tools/make_stubs.py` | Writes the slot loaders' scripts. |
| `tools/install.sh`, `tools/Install.bat` | The installers (Linux, Windows): pick the slots, install, uninstall. |
| `tools/make_dist.py` | Makes the release zips. |
| `build.sh` | Runs the Mod Tools munge steps under Wine. |

The game runs **Lua 5.0**. `bf2_haxe/tools/haxelua.py` turns what Haxe writes into that.

## Building

1. Install the SWBF2 Mod Tools, Wine, Haxe 4.3, and Python 3 with Pillow. The `bf2_haxe` folder
   has to sit next to this one. For `dinput8.dll`, also a 32-bit
   Windows C compiler: `mingw32-gcc` on Fedora, `gcc-mingw-w64-i686` on Debian/Ubuntu. Without
   one, the build skips the DLL.
2. Tell `build.sh` where things are, either as environment variables or in a `build.local` file next
   to it. That file is git-ignored.

   ```sh
   BF2_MODTOOLS="$HOME/BF2_ModTools"           # Mod Tools folder (default ~/BF2_ModTools)
   SWBF2_GAMEDATA="/path/to/Star Wars Battlefront II Classic/GameData"   # for --install
   ```

3. Build:

   ```sh
   ./build.sh            # -> build/out/: modern_shell_ui*.lvl, slots/, dinput8.dll, installers
   ./build.sh --install  # build, then run install.sh on SWBF2_GAMEDATA
   ./build.sh --dist     # build, then make dist/Modern_Shell_UI_v1.4.zip (+ _source.zip)
   ```

   The first run creates a separate Wine prefix (`~/.wine-bf2modtools`). That can take a few
   minutes.

The list-cursor texture is a recoloured copy of the game's own `listbox_cursor.tga`, read from the
Mod Tools at build time. Every other texture is drawn by `make_textures.py`. It draws the
textures that carry the accent once per colour (`bfm_`, `bfmb_`, `bfmg_`, `bfmr_`), and keeps
only the ones that come out different from amber.

## License

[MIT](LICENSE). Star Wars Battlefront II and its assets are not covered by this license.

## Credits

- Built on the **Unofficial v1.3 patch** for SWBF2, which provides the `custom_gc` and `user_script`
  slots this mod relies on.
- Star Wars Battlefront II belongs to its owners. This is an unofficial fan mod.
- The multiplayer screens show the **GOG Galaxy** logo where the GameSpy one was, because online
  play now runs on GOG Galaxy. The logo is GOG's trademark (source: Wikimedia Commons,
  `GOG_Galaxy_logo.svg`); this mod isn't made or endorsed by GOG.
