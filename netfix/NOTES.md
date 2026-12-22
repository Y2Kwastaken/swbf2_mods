# SWBF2 Classic (Steam) netcode notes

Separate from Modern Shell UI. Exe: GameData/BattlefrontII.exe (PE32, base 0x400000),
copy in re/BattlefrontII.exe.orig. Disassembly: `i686-w64-mingw32-objdump -d -M intel`.

## Symptoms (user + friend, both Linux/Proton)
- Joiner drops mid-match with a connection error, whoever joins. Can't rejoin that session
  (join tries ~40-50 s, then times out). Dropped name stays in the host's player list;
  booting it does nothing.
- After ~2 matches the host doesn't leave the victory screen (host can still walk around).

## Transport
- Two paths in the send wrapper 0x617e50:
  - LAN/direct: sendto on UDP socket 0x1fa9258 (bound at 0x617d40: base port 0x7e8ef4,
    +1 on bind failure; SO_RCVBUF 32 KB, SO_SNDBUF 64 KB, non-blocking).
  - Online: GOG Galaxy P2P. 0x617bb0 = GalaxyFactory::GetInstance()->vtbl[0x24]
    (INetworking). Send = vtbl+0x04 SendP2PPacket(galaxyID, data, len, 2, 0)
    (send type 2 = unreliable immediate, channel 0).
- Galaxy is the only online path (lobbies, friends, invites, packets). Steam is only the store.

## Receive loops (packets thrown away)
- Galaxy, 0x618250: IsP2PPacketAvailable (vtbl+0x0c), ReadP2PPacket (+0x10) into a
  2 KB buffer. Counter at 0x6182a1 `cmp edi,0x50`: after 79 packets in one call, every
  further queued packet is PopP2PPacket'ed (+0x14) = discarded unread. Packets > 0x800
  also discarded. Second loop at 0x618430 (via 0x617bd0 = vtbl[0x28]) caps at 0x40.
- UDP, 0x617f50: same idea, 79 per call (counter 0x50 at 0x617f7c), then 0x6180c0
  drains the rest unread. Packets > 0x3f4 bytes (minus header) skipped.
- Effect: any frame hitch on either side turns a backlog into loss instead of delay.

## Timeouts
- Host, 0x5b9520..0x5b9589: per player, elapsed since last packet (0x5b2bd0) > limit ->
  drop (0x5b8490). Limit 15 s (0x7b22b0); 5 s if player flag +0x1ecdbed; 1e6 s if global
  0x7e8e79 == 0 (it is 1).
- Joiner, 0x5b916d..0x5b91c5: no packet from the host for 15 s -> lost-connection message,
  connection closed (0x5b2af0).
- So the user's case is one-way: the host keeps hearing the joiner (no 15 s host timeout,
  name stays) while the joiner stops hearing the host.

## Boot / ghost
- Admin /boot -> 0x5d0df0: sets pending boot 0x1fa3d84 only if 0x429280() (host check).
  0x5d0e10 runs it: needs 0x5c35a0(idx,0) (player active) or does nothing; sends msg 0xa,
  waits 2.0 s (0x7b21d8), then 0x5b8490 (clears bit in active mask 0x1fa88a8/ac, closes
  connection 0x5b2af0).
- Join message 0x1e from a sender that maps (0x5aecb0) to an active player: host drops
  that player and ignores the packet (0x5e26cf..0x5e26f9).

## Patch candidates (not applied)
1. Don't discard the backlog: 0x6182a4 `7C 13` (jl) -> `EB 13` (jmp); same for the
   0x618431 loop and the UDP drain. Reads everything queued instead of throwing it away.

## Map-change sync (0x5e1d50, host)
- Waits for msg 0x12 ("ready") from every active player (mask at obj+0x10). All ready ->
  obj+0x18 set, go 0.3 s later (0x7b1fb4).
- Fallback: if clock > 60.0 (0x7b2308), drop every active player not ready (0x5b8490 +
  0x5b2af0) and go on.
- Clock 0x1fa3d60 (0x5b28a0) is float seconds, reset by 0x5b2430 <- 0x5b5890 <- 0x53af10
  (level setup, "HintOnScreen" strings), so it restarts each map: the 60 s is "60 s after
  the load starts". Not a bug.
- So the stuck victory screen happens before this (the host never starts the change),
  likely in the end-of-match logic or mission scripts, not in the load sync.

## Player masks (host)
- 0x1fa88a8 "pending" players: drop (0x5b8490) clears the bit; 0x5b8450(mask, 1) sets it
  from messages.
- 0x1fa6598 "current" players: set := pending at a sim-frame boundary, in the frame
  step 0x5b99d0.
- 0x1fa87a8: set by 0x5b8450(mask, 0); used by the active check 0x5c35a0 when hosting.
- Frame step 0x5b99d0: frame N goes ahead once every pending player's input for N arrived
  (bits in 0x1e64de8[N&31]). Players up to 3 frames late are filled in from their
  previous input (counted in player +0x1ecdbd8). It doesn't stall on one missing player.
- Looks designed, not an obvious bug. Ghost (name stays, boot does nothing) = 0x1fa87a8
  still has the bit while pending/current don't, or the reverse? Unconfirmed: the drop
  log will show whether the host ever drops the player.

## Clock
- 0x5b2750 advances the net clock; deltas under 0.01 s are saved up, and a jump over
  1.0 s counts as 0.05 s (a long stutter can't fake a timeout). Fine.
- Last-heard times (conn +0x1ecc0fc) are refreshed by every packet; all reset only in
  ScriptCB_OpenNetShell(1) (0x5b2620). The clock resets each map. Stale only for someone
  silent across a map change: elapsed goes negative, so no timeout until the new clock
  passes the old value + 15 s, i.e. a ghost that lasts about as long as the last map ran.

## Tools
re/ holds xref.py etc. and BattlefrontII.exe.orig (the exe these notes are from). Full
disassembly (not kept, about 60 MB):
  i686-w64-mingw32-objdump -d -M intel --no-show-raw-insn re/BattlefrontII.exe.orig | sed 's/^ *//' > re/f2.s

## First logged drop (2026-12-14, logs/2026-12-14_drop/)
- Both ran 1.0. Host clock = joiner clock - ~19.0 s. Joiner sends to the lobby id
  (01..., never replies) and hears the host's user id (02...): the per-peer SILENT on the
  joiner is a false alarm (1.1 adds a global QUIET instead).
- 40 min, 7 map changes fine, 0 packets thrown away, no send failures anywhere.
- Drop: host's game stopped calling SendP2PPacket to the joiner entirely (out 0, no
  keepalives either) while still reading the joiner's packets; no host drop (0x5b8490)
  logged. Within 1 s the joiner switched from 20 pk/s game traffic to ~5 pk/s 9-byte
  packets (same size as the first packets of a join), then gave up after 15 s.
  Normal map change looks different: host keeps sending 17 B keepalives 2-3/s.
- So it's the host's game logic, not the network. 1.1 logs the packet history (with the
  game code that sent each packet), connection closes (0x5b2af0) and player masks.

## Lobby loss stops all sends (found 2026-12-14, fixed in 1.1)
- Send wrapper 0x617e50 (online path): target id = conn table 0x1ecc0e0 + idx*0x60
  (0x5b2d50). Before sending it checks the current lobby id 0x1ee7d40 (via 0x5d5de0);
  if 0 it returns -1 without calling SendP2PPacket (0x617e8c je).
- GalaxyLobbyLeftListener::OnLobbyLeft 0x5d4d10 (vtable slot 0x7ab920): our lobby left
  -> lobby id := 0 (+ connectlost message unless we left on purpose, 0x1e65032).
- GalaxyLobbyOwnerChangeListener::OnLobbyOwnerChanged 0x5d5a00 (slot 0x7ab9bc): our
  lobby's owner changed -> LeaveLobby (matchmaking vtbl+0x20) -> lobby id := 0.
- So any lobby blip on the host (GOG backend hiccup, ownership moved) silently ends
  every send while receives continue: exactly the 2026-12-14 log. Also fits "can't
  rejoin" (lobby gone from the list). Unconfirmed until a 1.1 log shows the event.
- 1.1: nops the je (2 bytes at 0x617e8c), logs both events and lobby id changes.

## Second logged drop (2026-12-17, logs/2026-12-17_drop/, both on 1.1)
- Same pattern as the first: the host stops all sends at once (00:10:00, 2 min 47 s into the
  map), still reads the joiner's packets, and the joiner gives up 15 s later. 0 packets thrown away.
- Not the lobby: the host's lobby id never changed and GOG reported nothing. So the lobby
  loss above is a real weak spot, but not the cause of this drop.
- Not a dropped player: masks stayed pending 3 / current 3, no drop, no close, no Lua error.
- In neither drop did the host log its own 15 s timeout (0x5b9589) for the joiner.
- What the host saw (told by the user, 2026-12-17): play goes on normally after the joiner is
  gone, but the match never ends; it stays on the victory/defeat screen. So the match loop
  (0x5323e0) is NOT stopped, and a stuck in-game movie (0x1e5616c) is ruled out.
- So only the network part of the host's match stops: sends, the 15 s timeout, and the match
  end, which waits for every connected player (0x5b50c0). Reads go on in any case, from the
  main loop (0x53ae90 -> 0x52d510 -> 0x5cfa10 -> 0x5b2740).
- Candidates, neither confirmed:
  1. The network clock 0x1fa3d60 (float seconds, stepped in 0x5b2750 from
     QueryPerformanceCounter) stops. 0x4199e0 returns 0 while the counter is behind its last
     value. Timeouts then never fire, and the send budget 0x1e62e90 only drains with the clock:
     at the logged ~9.3 KB/s it passes its limit (518144 bits, if the default rate 0x7e8024
     is in use) after ~7 s, and all state sends stop at once. Why the clock would stop is unknown.
  2. The local host index 0x1e62f0c goes to -1 while 0x1e57a0d is 0: 0x5323e0 (at 0x5328fc)
     then skips 0x5b9340, so no clock, sends or timeouts. The only writers found (0x5b86c0
     callers) look like session setup/join code; not traced fully.
- To log next: 0x1fa3d60, 0x1e62e90, 0x1e62f0c, 0x1e57a0d, 0x1eaed34, the sim frame
  0x1fa8798, 0x1e5600a (match over) and QueryPerformanceCounter.
- 1.2 (built 2026-12-17, not yet run in a game): hook at the start of 0x5b2750 rebases the
  clock's last step (0x7ec248) when the running total (0x1ecd9e0) is behind it, puts back the
  last good value if the clock isn't a number, logs "CLOCK: STUCK" for any other standstill,
  and logs the values above once a second as "net:". Candidate 2 is only logged, not fixed.

## 1.2 in a real match (2026-12-17, logs/2026-12-17_hud_editor/)
- Candidate 1 (clock) is it: at 14:01:37 the host's QueryPerformanceCounter gave one bad reading
  about 23.9 h (~200 * 2^32 ticks) too high, then went back to normal. Without 1.2 the clock would have
  stood still for that long. 1.2 restarted it; the match played on ~2 min to its normal map change.
- Later freeze (14:06:20) is not a network fault: the host's sim tick stops at 3262 while the clock runs
  on. Screenshot shows the game's built-in HUD editor ("Transforms" list, HUDEditHeap 0x565190)
  open on the host. Joiner timed out on the host at 14:06:50. The editor (0x546d30) calls the
  pause function 0x5334d0 (sets 0x1e5605e), which stops the match online too.
- 1.3 (built 2026-12-17, not yet run in a game): 0x5334d0 ignores the HUD editor in network games, logs
  every other pause there, and "net:" shows the pause flag.
- HUD editor opening: mode at 0x7e6900 (1 = off, 2-4 = open). 0x545020 applies it when it differs from the
  editor's own mode (+0x2c). While off, the editor reads no keys, and the only code found writing 0x7e6900 is the
  editor's own mode switch (0x546e80). So nothing found in the stock exe opens it; 1 -> 3 is a single changed bit.
  Suspects: stray memory write, faulty RAM/CPU on the host PC, or other software. Unproven.
- Correction: a bad QueryPerformanceCounter reading at 14:01:37 was an inference. The raw counter logged 0.6 s
  before and 0.4 s after was normal. 1.2 only saw total (0x1ecd9e0) < step (0x7ec248), by ~200 * 2^32, i.e. ~200 in a
  high dword: a stray write to 0x7ec24c or 0x1ecd9e4 fits as well. 0x7ec24c and the editor mode 0x7e6900 are both in the
  game's static data, ~23 KB apart. Drops also happen with random hosts (user), so a game bug corrupting memory on the
  host fits better than one faulty PC. Unproven; next: catch the writer with hardware breakpoints on both addresses.

## Crash on Mustafar (2026-12-19, logs/2026-12-19_mustafar_crash/, host on 1.2)
- Not a drop. Host with one other player, BFX Clone Wars with `bfx_cis_plus` 1.0, sixth match of the session. The program closed
  at 20:12:23, about 108 s after the match started. "net:" was normal until the last line 0.5 s before: the tick ran, the other player was heard.
- The log has "game closed", so Windows told the DLL that the program ended. No script error near it (the four `CursorIdx` ones are the menus', 50 minutes earlier).
- **Found 2026-12-22: BFX CIS Plus.** Its droids filled the game's room for sword moves on this map, and the game crashed whenever Darth Maul, the hero of the
  CIS, spawned (`research/battlefront-exe-soldiers.md`). It crashes each time in the lab, and not with 1.2.2. What follows is what was thought then.
- Cause not found, seen once. The map was the first of the session with the Neimoidian Sniper (`cis_inf_nem_sniper`) and his new gun; the other
  suspects are the BX Commando's new knife animation, and the stray memory writes suspected above. Not the combo pools: pools grow (wrong: these do not)
  (`research/battlefront-exe-soldiers.md`), and Kamino has none set either.
- For the next one: `PROTON_LOG=1` in the launch options writes `~/steam-6060.log` with the address. Read it before the game starts again.
- 1.3 was installed on the host at 22:13 the same day.

## Freeze on Bespin: Platforms (2026-12-21, host and joiner on 1.3)
- Not a network fault: the host's whole program hung. Conversion Lite's `bs1`, BFX Clone Wars, sixth match of the session. The host's log ends at 17:09:05.040,
  clock 60.32 s, tick 1054, all values normal, with no "game closed". The joiner's packets from the host end in the same second (its clock is ~18 s ahead), and it timed out 15 s later.
- No script error, pause, drop or clock fix before it. Cause unknown: the log was written by the thread that hung.
- Leads, neither shown: the map's ships first appear at 45 s (BFX eras use the game's own `_sc` fighters and the stock `rep_fly_gunship` there), and the
  pack's own mission sets the pool `CommandFlyer` to 4, ours does not (pools grow, so unlikely). BX Commando was also there, but had been in earlier matches that day.
- Not the cause: the read loop. With the packet limits lifted, a packet that `ReadP2PPacket` cannot read stays queued and the game would ask for it forever
  (the limit used to throw it away). The log would have gone on once a second from inside that loop, and it stopped. 1.4.1 throws such a packet away and says so.
- 1.4 (built 2026-12-21, not yet run in a game): a thread of its own logs where the game's thread is when an online match stands still for 8 s ("FREEZE", five
  samples: the same address each time is a wait, moving ones a loop) and access violations ("CRASH?"). Plain numbers are addresses in BattlefrontII.exe. `tests/freeze.sh` checks it under Wine, and `tests/read.sh` the read loop.
