swbf2_netfix 1.4
For Star Wars Battlefront II (2005) Classic, Steam version. Separate from any
other mod; works with or without the Unofficial 1.3 patch.

WHAT IT DOES
  Fix:
  - Each frame the game reads at most 79 network packets and throws the rest
    of the queue away unread. After any stutter, that turns a short delay into
    lost game data. This lifts the limit, so everything that arrived is read.
  - (1.1) The game only sends online while it's in a GOG lobby (the match
    listing). If GOG says the lobby was left or changed owner, even for a
    moment, the game leaves it and quietly stops sending to everyone while
    still receiving, so everyone else drops 15 s later. It now keeps sending.
    (The match may still vanish from the server list until the next one.)
  - (1.2) The game's network code runs on its own clock. If that clock is
    knocked back or broken, the host stops sending, never times anyone out,
    and the match can't end. It's now put right at once, and logged as
    "CLOCK".
  - (1.3) The game's built-in HUD editor (a green list on the left) pauses the
    match when it opens, even online. If it opened on the host, everyone else
    dropped. It can't pause an online match anymore; logged as "PAUSE".
  Logs (GameData/swbf2_netfix.log; the previous run is kept as .log.old):
  - every script (Lua) error, e.g. a mod's end-of-match script failing
  - every time the host drops a player, and why (timeout, boot, map load...)
  - once a second while online: packets in/out per player, and how long since
    anything arrived from each. "SILENT" marks the moment one side goes quiet.
  - (1.1) when the game stops sending to someone it still hears ("STOPPED"),
    when nothing arrives from anyone for 1.5 s ("QUIET"), when a connection
    closes, and when a player is dropped: the last 160 packets before it
    (size, which game code sent it, first bytes). Also the host's player list
    flags whenever they change. Expect "QUIET" at every map load; that's normal.
  - (1.2) once a second in an online match ("net:"): the network clock and the
    other values that decide whether the host sends and times players out.

  - (1.4) when an online match freezes for 8 s ("FREEZE") or the game does
    something that can crash it ("CRASH?"): where in the game's code it was.
    After a freeze, wait 15 s before closing the game, so this gets written.

  It checks the game's code before changing anything; if the exe isn't the
  expected one it changes nothing and says so in the log.

INSTALL (everyone who plays together; the host matters most)
  Copy dsound.dll into the game's GameData folder, next to BattlefrontII.exe.
  Updating from an older version: just replace dsound.dll.
  Linux / Steam Deck: the game won't load it unless you add this to the
  game's Steam launch options:  WINEDLLOVERRIDES="dsound=n,b" %command%
  (with gamescope, put it before gamescope, not after the --).
  The log's first line should read "swbf2_netfix 1.4 loaded".

WHEN SOMETHING BREAKS
  Note the time, finish playing, then send GameData/swbf2_netfix.log (and the
  .old one if you've restarted the game since).

UNINSTALL
  Delete dsound.dll (and swbf2_netfix.log*) from GameData.

It passes every sound call straight to Windows' own dsound.dll.
Source: src/netfix.c. Notes on the game's netcode: NOTES.md.
