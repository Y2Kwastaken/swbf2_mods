package lab

const Usage = `
  lab setup                   a throwaway copy of the installed game, in build/lab (its files are hard links: hardly any space)
  lab play <mission>...       play these there one after another, off screen, as every class of both teams, with a picture of each:
                              lab play pol1a_con CRAXa_con
                              (to try a build: pack install --game build/lab/GameData. Never copy a file over one there: it is the same file
                              as the installed game's. cp --remove-destination is safe)
  lab sim [options] <mission> matches of bots alone, many times faster than real time (no picture, no sound), in copies of their own: who wins,
                              how good each class is, and how much it does with each weapon. lab sim -h lists the options:
                              lab sim -addon death_watch/build/addon/DWM -minutes 10 -out before.json MNPm_con
`
