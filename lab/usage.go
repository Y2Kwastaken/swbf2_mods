package main

const usage = `The real game in a throwaway copy, off screen. For Linux, with gamescope and Proton.

  lab setup                   a throwaway copy of the installed game, in build/lab (its files are hard links: hardly any space)
  lab play <mission>...       play these there one after another, off screen, as every class of both teams, with a picture of each:
                              lab play pol1a_con CRAXa_con
                              (to try a build: bf2 pack install --game build/lab/GameData. Never copy a file over one there: it is the same file
                              as the installed game's. cp --remove-destination is safe)
  lab try [options] <mission> "<unit>: <steps>"...
                              the player is that unit and does the steps: how it moves, what its weapons do, how loud it is, with pictures and the
                              sound. -against <older build> puts two builds side by side. lab try -h explains the steps:
                              lab try geo1c_con "rep_inf_ep2_rifleman: roll left, fire empty, ready, second"
  lab drill [options] <mission> [unit]...
                              every unit of both teams empties its guns, uses its gadgets, runs, rolls and flies: what is out of line, how much damage
                              does it do, which sounds and textures are missing? 20 units in 30 s:
                              lab drill -addon death_watch/build/addon/DWM MNPm_con
  lab look [options] <mission> [unit]...
                              a sheet of pictures for each team: every unit from three sides, and with each weapon
  lab map [options] <mission> [x,y,z,x,y,z]...
                              the map itself, without bots: from every command post, or from the first place of each view to the second, with the
                              pixels that flicker in red. Before a view that starts with a minus: --
                              lab map -addon death_watch/build/addon/DWM -- MNPm_con -168,5,-60,-120,3,-60
                              -fps instead: how long the game needs for each view. -spread 20: from places all over the ground (after lab walk)
  lab walk [options] <mission>...
                              soldiers feel out the whole map, step by step: where does nobody get over a step, fall forever, or not get out again,
                              and which paths of the bots cannot be walked?
                              lab walk -addon death_watch/build/addon/DWM MNPm_con
  lab sim [options] <mission> matches of bots alone, many times faster than real time (no picture, no sound), in copies of their own: who wins,
                              how good each class is, and how much it does with each weapon. lab sim -h lists the options:
                              lab sim -addon death_watch/build/addon/DWM -minutes 10 -out before.json MNPm_con
  lab where <address or log>...
                              which function of the game that is, and where a freeze or crash in a netfix log was

lab/README.md says which one finds what.
`
