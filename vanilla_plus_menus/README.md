# Vanilla Plus Menus

The stock menus of **Star Wars Battlefront II (2005) Classic**, made to fit a wide screen. Same metal
buttons, blueprints and fonts, but nothing overlaps, and there are settings for what the map lists show.

You need the PC version with the **Unofficial v1.3 patch r129 or newer**. No game or patch files are replaced.

> **Status.** Every page was seen in the game at 1920x1080 except Profile. Other screen sizes were only drawn in a simulated game.

## What it does

- **Wide screens.** With `/resolution 1920 1080` (your screen size) in the Steam launch options, the menus
  fill the screen at a readable size. At 4:3 the stock layout stays.
- **Instant Action and Create.** Maps in three columns, room for many modes and eras, the playlist next to
  them, and a big Launch button. The map preview movie is left out on wide screens,
  and the plain blue plans replace the picture of space behind the lists.
- **Join, Galaxy, Profile, Campaign, Galactic Conquest.** Rearranged so that everything is readable.
- **No Buddies and Leaderboard tabs.** Buddies turns the screen black, and Leaderboard probably does too.
- **Save Setup / Load Setup.** Three named setups of modes, eras and playlist.
- **The version of the Battlefront Plus Pack**, if you have it, at the bottom right. (At 4:3 not on Instant Action and Create, where
  the map's description is there.)

## Settings

Options > Vanilla Plus:

| Setting         | Choices                                       | Default        |
| --------------- | --------------------------------------------- | -------------- |
| Eras to Show    | each era your maps have                       | all            |
| Space Maps      | Show, Hide                                    | Show           |
| Hide In         | Instant Action Only, Instant Action + Create  | Instant Action |
| Remember Picks  | Off, On: modes, eras and playlist             | Off            |
| First Page      | Campaign, Instant Action, Join, Last Used     | Campaign       |
| Skip Logos      | Off, On                                       | Off            |
| HUD Size        | 100%, 85%, 70%, from the next map             | 100%           |
| Blue HUD Panels | Show, Hide                                    | Show           |

Hide In is for eras and space maps. A map with no era left is hidden too. Playlists and saved setups
keep hidden maps.

## Install

- **Windows:** run `Install.exe`. It finds the game or asks for it. Uninstall it like any other program.
- **Linux / Steam Deck:** run `./install-linux.sh` (or `./install-linux.sh "<game folder>/GameData"`, if it does not find the game).
  Uninstall with `./install-linux.sh --uninstall`.

It adds `vanilla_plus_menus*.lvl` and a small loader, `custom_gc_<N>.lvl`, to `data/_lvl_pc`, and
`dinput8.dll` to `GameData`. The DLL saves the settings in `Vanilla_Plus_Menus.cfg` and swaps the HUD.
The 1.3 patch loads the numbers in order and stops at the first one missing, so run the installer again
after uninstalling a mod with a lower number.

## Build

From the root of the repo, which has a README of its own about what you need:

```
go-task vpm            # into haxe/build/out
go-task vpm:install    # and into the game
go-task vpm:zip        # the release, into dist/
go-task vpm:source     # and its source (as it is now, committed or not)
```

The scripts are Haxe, in `haxe/src/vpm`. `VanillaPlus.hx` starts everything; `Places.hx` turns pixels of a
1920x1080 design into menu units. The shared parts are in `../bf2_haxe`.

For a log, make an empty `GameData/Vanilla_Plus_Menus_lua.log`: the game writes there what the scripts print.
