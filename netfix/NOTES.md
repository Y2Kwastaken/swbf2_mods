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
