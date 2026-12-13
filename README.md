<h1 align="center">Modern Shell UI</h1>

<p align="center">A cleaner, flatter look for the <b>Star Wars Battlefront II (2005) Classic</b> PC menus.<br>
Runs on top of the <b>Unofficial v1.3 patch</b>. No game or patch files are replaced.</p>

![Singleplayer mode cards](docs/screenshots/singleplayer.jpg)

> **Status: v1.1.** Every part listed below works and was checked in game. Multiplayer Create and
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
- **"Last played" tag.** The card for the mode you played last is marked, even after a match.
- **Tidier pages.**
  - Campaign and Galactic Conquest lists get titles, left-aligned text and grouped buttons.
  - Options open on Video and are ordered Video, Controls, Game, Audio, Online. The Game and
    Online pages are moved up under the top bar.
  - The Profile screen is more compact, with its buttons in one row.
- **Full-screen menus (optional).** Add `/resolution 1920 1080` to the game's launch options and
  the main menus fill a 16:9 screen at full size instead of a 4:3 box. See [Widescreen](#widescreen).
- **New background.** Warm charcoal with a soft amber glow replaces the blueprint and starfield art.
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

Copy these files into the game's `GameData/data/_lvl_pc/` folder:

| File | What it does |
| --- | --- |
| `custom_gc_11.lvl` | Main menus. |
| `user_script_11.lvl` | In-game menus. Optional: leave it out to keep the in-game menus stock. |

The release zip from `./build.sh --dist` already has them under `GameData/data/_lvl_pc/`.

**Uninstall:** delete those two files.

## Compatibility

- The mod uses the v1.3 patch's **custom_gc_11** and **user_script_11** slots. If another mod already
  ships a file with one of those names, only one of the two can be installed.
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
  the v1.3 patch's pages, such as Instant Action and Options.
- The in-game menus already fill the screen and are unchanged.
- Without the launch option the mod behaves exactly as before.

## How it works

The v1.3 patch loads `custom_gc_11.lvl` while it builds the main menus, and `user_script_11.lvl` at
the start of every map. Each contains one Lua script plus its textures.

The scripts never edit game files. Instead they wrap a few shared engine and interface functions:

- **Textures:** every button background, frame and small image is swapped for a `bfm_*` texture
  as it's set.
- **Layout:** tab and button-list creation, and screen registration, for layout changes and the
  card screens.
- **Widescreen:** when the screen is taller than 600 units, the engine calls that place, size and
  measure menu parts are scaled, so scripts keep working in 600-tall units. Screens not listed in
  `bfmenu_WIDE_NATIVE` are built as if the screen were 800 wide, and their anchors are pulled into
  the centred 4:3 area.

A wrapper is put back whenever the game restores its own function.

| Path | Contents |
| --- | --- |
| `src/scripts/custom_gc_11.lua` | Main menu script: restyle, top bar, card screens, keyboard, list and page tweaks. |
| `src/scripts/user_script_11.lua` | In-game script: textures, colours, class select, stats background. |
| `src/*.req` | What goes into each `.lvl`. |
| `tools/make_textures.py` | Draws every texture into `src/textures/` (Python 3 + Pillow). |
| `tools/make_dist.py` | Makes the release zips. |
| `build.sh` | Runs the Mod Tools munge steps under Wine. |

The game runs **Lua 5.0**: use `table.getn(t)` and `arg` / `unpack(arg)`, not `#t` or `...` as a
value.

## Building

1. Install the SWBF2 Mod Tools, Wine, and Python 3 with Pillow.
2. Tell `build.sh` where things are, either as environment variables or in a `build.local` file next
   to it. That file is git-ignored.

   ```sh
   BF2_MODTOOLS="$HOME/BF2_ModTools"           # Mod Tools folder (default ~/BF2_ModTools)
   SWBF2_GAMEDATA="/path/to/Star Wars Battlefront II Classic/GameData"   # for --install
   ```

3. Build:

   ```sh
   ./build.sh            # -> build/out/custom_gc_11.lvl and user_script_11.lvl
   ./build.sh --install  # build, then copy both into the game
   ./build.sh --dist     # build, then make dist/Modern_Shell_UI_v1.1.zip (+ _source.zip)
   ```

   The first run creates a separate Wine prefix (`~/.wine-bf2modtools`). That can take a few
   minutes.

The list-cursor texture is a recoloured copy of the game's own `listbox_cursor.tga`, read from the
Mod Tools at build time. Every other texture is drawn by `make_textures.py`.

## License

[MIT](LICENSE). Star Wars Battlefront II and its assets are not covered by this license.

## Credits

- Built on the **Unofficial v1.3 patch** for SWBF2, which provides the `custom_gc` and `user_script`
  slots this mod relies on.
- Star Wars Battlefront II belongs to its owners. This is an unofficial fan mod.
