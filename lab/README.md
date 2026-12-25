# The lab

The real game in a throwaway copy, off screen, to find out what a change does before a person plays it. A program of its own, for any mod or map; it needs nothing from
the rest of this repo but the path of the game in `build.local`. `go-task lab -- <command>` builds and runs it, or `lab/bin/lab <command>`.

```
lab setup                                                     a copy of the installed game in build/lab, with no network and no Steam
lab drill -addon death_watch/build/addon/DWM MNPm_con         does everything work? every unit, every weapon: 30 seconds
lab map   -addon death_watch/build/addon/DWM MNPm_con          how does the map look, and does it flicker? 15 seconds
lab walk  -addon death_watch/build/addon/DWM MNPm_con         can one get everywhere, and out again? half a minute to two minutes
lab look  -addon death_watch/build/addon/DWM MNPm_con         how does it look? every unit from three sides, with each weapon: 15 seconds
lab try   geo1c_con "rep_inf_ep2_rifleman: roll left, fire"   one unit, move by move, with pictures and sound
lab sim   -addon death_watch/build/addon/DWM MNPm_con         who wins? 40 minutes of bots in 40 seconds
lab play  pol1a_con CRAXa_con                                 do these maps load, one after another?
lab where 0x663970 swbf2_netfix.log                           which function of the game is that? where did it freeze or crash?
```

| To find | Use |
| --- | --- |
| a cooldown or reload that is too long, a gun held up by a gadget, an endless clip | `drill` |
| damage: a hit, the time to kill, a gun that hurts nobody | `drill`, `try` with `target 6, aim` |
| textures, sounds, models and effects that are named but do not exist | `drill`, `look`, `try` (all three list them) |
| a silent jetpack or gun | `drill`, and listen to the `.wav` of `try` |
| a step or an edge that nobody gets over, a pit without a way out, a fall without an end | `walk`, then `map` with the place it names; `try -at x,y,z,x,z` walks there |
| a map that is slow to draw | `map -fps` |
| surfaces that flicker, and how a map looks | `map`: red patches, and **look at** the pictures |
| a wrong skin, a missing second gun, a wrong icon | **look at** the sheets of `look` |
| a wrong animation, a blade that stays lit | **look at** the strips of `try`, best with `-against` an older build |
| balance, bots that never use a weapon, freezes | `sim` |
| black ground, crashes while loading | `play`, alone and after other maps |

What no command finds: whether a sound or picture that exists is the *right* one, how it feels, and anything online.

## `lab drill`

Every unit of both teams (or the ones named at the end) shoots at an enemy who stands still 6 meters away, uses its gadgets three times and the gun while they cool down, switches, hits
from close up, runs, sprints, rolls, jumps and flies. `-all` prints every measurement. Then it lists what is out of line:

- reloads and cooldowns above 8 seconds, a gun held up by a gadget, shots that take no round
- main weapons that hurt nobody, or kill three times faster or slower than the others'. "Kills in s" counts from the first hit until the usual unit of the mission would be dead
- silent guns and jetpacks, units that die or fall off the map
- names that the game looked for and did not find, with the classes of the addon that name them. `known.txt` has what the game and Battlefront Extreme always miss; those are only counted

The limits are rough, so read each line before believing it: a long cooldown can be meant. What is thrown often lands behind the target, so its damage says little.

## `lab look`

One sheet for each team in `build/lab/look` (`-out`): a row for each unit, from the front, the side and the back, then through its own eyes with each of its weapons, with their icons.

## `lab map`

Pictures of the map itself, in `build/lab/map` (`-out`): from every command post in four directions and from above, or from places you name (`x,y,z,x,y,z`, where the camera is and
where it looks; the numbers of each view are printed). `-spread 20` takes 20 places all over the ground that `lab walk` found, in two directions each. Each view is taken again from
1, 2 and 3 mm further back. Where two surfaces lie in one plane, those pictures differ in patches: they are red, with their share of the picture. What also differs between
pictures from the same spot (a ship that flies by) does not count. `-plain` leaves the red out. `-fps` takes no pictures and says how many milliseconds the game needs for each view.

Walls are one-sided: a camera inside a house sees through them, and it looks as if the street outside had a hole. Take places that `lab walk` stood on.

## `lab walk`

All soldiers of the match become walkers: each is put on a known place, takes one step and says where it ends, starting from the spawn points, until nothing new is found (`-most` places). Steps are 1.2 m, and
up to 2.4 m on a large map (`-size`). Doors that are not locked are held open. It leaves a picture of the ground from above in `build/lab/walk` (`-out`), and lists the worst first:

- **falls forever**: nothing below ends it. `FallNet` in `bf2lib` is the cure, on maps without aircraft
- **no way out of a spawn point**, or of a command post
- **no way back out**: a pit that one gets into. A lake is one too; soldiers drown in deep water after about 14 seconds, which this does not wait for
- **bots cannot walk their path**: the straight line between two of their path points is blocked. Stock maps have some as well
- steps that only a jump gets over

`-again` judges the last run once more without the game. Look at a place with `lab map` before believing a line: it does not know what the map's author meant.

## `lab try`

```
lab try geo1c_con "rep_inf_ep2_rifleman: turn 180, roll left, fire empty, ready, second"
lab try geo1c_con "rep_inf_ep2_rifleman: target 6, aim, fire empty 3s"
lab try -addon new/DWM -against old/DWM -every 150ms MNPm_con "rep_inf_cw_vizsla: roll left, fire x3"
```

The player is that unit and presses those keys. It prints how far and fast it moves, each weapon's shots, reload, cooldown and damage, and how loud each step is, and leaves a strip of
pictures (a row for each step) and a `.wav` for each unit in `build/lab/try` (`-out`). `-against` puts an older build in the row above. `-h` explains the steps.
The game's own default keys apply, not the player's: "roll" is Alt with a direction. The units cannot die unless told so, and there are no bots without `-bots`.

## `lab sim`

```
lab sim -addon death_watch/build/addon/DWM -minutes 10 -out before.json MNPm_con
(change something, build)
lab sim -addon death_watch/build/addon/DWM -minutes 10 -compare before.json MNPm_con
```

Four games at once, each on one processor core, nothing drawn and no sound. It prints who wins, and for each class its kills, deaths and jumps, how far away its enemies
are, and what it does with each weapon. The result has been checked against matches in real time.

- `-swap old=new:2` another unit in the place of one, `-count unit=4` more of one, `-weapon unit:3=gun:2` another weapon, `-set unit.MaxSpeed=8` any property of a unit: all
  without a build. `-spawn hero=1` makes a bot play a hero (bots never choose one). `-speed 4` is a limit for the speed, `-draw` draws, `-h` lists the rest.
- One match says nothing (its losses run from 0.6 to 1.5 for each enemy). For a claim about balance play 32 matches of 8 minutes over several maps: that is good to about 10%.
- `-addon` wants the folder under the name it has in the game (`DWM`). Under another name the installed one would be played, so it stops with an error.
- A match that a team wins early by taking every command post is reported, and only counted until then.

## `lab where`

When a game in the lab freezes or crashes, the error says where it was, function by function. `lab where` does the same for a log of `netfix`, also one that a friend sends, and
for single addresses. The names come from the source that the community rebuilt from this very program: clone <https://github.com/Gametoast/swbf2decomp> into `mods/swbf2decomp`
(not in git). Without it there are only addresses. `research/decomp.md` says what else it is good for.

A freeze is written down four times. The same place each time is a wait, changing ones are a loop.

## How it works

- `run.sh` starts the copy with Proton's own Wine inside `gamescope --backend headless`: no window, no network, and every process ends with it. Linux only.
- `lab.go` puts two scripts into free slots of the 1.3 patch, `menu.lua` and one of `play.lua`, `try.lua`, `sim.lua`. They are plain text: the game contains the whole Lua compiler.
- `dll/` is a `dsound.dll` for these copies only (built by the program itself, with `i686-w64-mingw32-gcc`): `lab.c` gives the game a clock of its own, `player.c` presses keys, moves the camera, takes
  pictures and reads soldiers and weapons from memory (`research/battlefront-exe-soldiers.md`), `sound.c` is the sound card, `missing.c` notes names that are not found, `stopped.c` where it hangs.
  It uses the addresses of the Steam program, and does nothing with another one.
- `walk.c` in there moves the walkers, `ground.go` judges what they found (its test has small maps made up for each kind of finding).
- `drill`, `look`, `map`, `walk` and `try` play in `build/lab_try1` to `3`, `sim` in `build/lab_sim1` to `4`. They are made when missing; `-fresh` makes them again after the installed game has changed.
  `BF2_LAB=<folder>` is another set, to play in several at once.
- **Do not `cp` over a file in a copy**: most are hard links to the installed game (`cp --remove-destination` is safe). `bf2 pack install --game build/lab/GameData` puts a build there.
- To add a check: a step in `drill.go`, a line in `judge`, a case in `try_test.go`. Try it with a mod that is broken on purpose: a check that has never found anything proves nothing.
