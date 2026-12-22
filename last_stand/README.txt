Last Stand
==========

A team is not beaten while a human on it is alive.

In stock Battlefront II every death takes a ticket from the team, yours too, and the moment the count is 0 the match is
lost, even with you and a bot still on your feet. With this mod, when the count reaches 0 and a human on that team is
alive, the match goes on. The count is set to the units still alive (you among them), each death takes one, and the match
ends when no human is alive at 0. The game spawns no bots once the units alive equal the count, so the last stand is
what is left: the other side has to kill you.

  - Works on every map and era, stock or mod, in Instant Action and Create Game, in the modes that count tickets.
  - Each team is judged on its own, and each human on it counts (a 2v1 with two humans on one side: both have to fall).
  - A human who dies with the count above 0 can respawn, as ever.
  - It does not change the other ways to lose: the enemy holding every command post, a flag limit, the time.
  - Bot counts, bot slots and class limits are untouched.

Needs the unofficial 1.3 patch. In an online match the host has to have it: the host's game decides when a team is beaten.

Install: use its own zip or the Battlefront Plus Pack.
Uninstall: with the installer you used.

It adds last_stand.lvl and one user_script_N.lvl to GameData/data/_lvl_pc and
changes no game file.

If it does nothing, GameData/Vanilla_Plus_Menus_lua.log (the file has to exist, empty, with dinput8.dll of Vanilla Plus
Menus installed) has the lines "last_stand:": "team N is not beaten" each time it holds a defeat back.

DEVELOPMENT

How the game ends a match is in the swbf2-modding skill (How a match is lost). Seen in matches: the hold with one human, the end when that
human falls, a plain loss and a win left alone. Not yet seen: two humans on one team, online.

Build (from the root of the repo): go-task laststand, laststand:check, laststand:install, laststand:zip.
