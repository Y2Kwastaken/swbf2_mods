# How online play works in the game, and what the net fix changes

For the Steam program (PE32, base 0x400000). Numbers starting with 0x are addresses in `BattlefrontII.exe`, or in its data. What the mod does is in
`README.txt`, how is in `src/netfix.c`; it checks the bytes at each place first and changes nothing when they are not as expected.

## Transport

- One send function, 0x617e50, with two ways out:
  - Online: GOG Galaxy's peer-to-peer packets, the only online path (Steam is only the store, and scripts that say GameSpy mean this). 0x617bb0 gets the
    networking object; its table has SendP2PPacket +0x04 (unreliable, channel 0), IsP2PPacketAvailable +0x0c, ReadP2PPacket +0x10, PopP2PPacket +0x14.
  - LAN: a UDP socket (0x1fa9258, made in 0x617d40).
- A joiner sends to the lobby's id, which never answers, and hears the host's user id. So one peer that is silent on a joiner means nothing.
- Connections are a table at 0x1ecc0e0, 0x60 each; players 0x208 each from 0x1ecdaa0.

## What the mod fixes

**Packets thrown away.** The online read loop (0x618250; a second one at 0x618430) reads at most 79 packets a call and throws the rest of the queue away
unread; the LAN one (0x617f50, drain at 0x6180c0) does the same. Any stutter turned a delay into lost data. The limits are lifted (0x6182a4, 0x618434, 0x617f7c).
That made another bug matter: a packet that ReadP2PPacket cannot read stays in the queue and the game asks for it forever. Such a packet is thrown away and logged.

**The lobby.** Before each online send the game looks at its lobby id (0x1ee7d40) and sends nothing when it is 0 (0x617e8c), while it still receives. The id becomes 0
when GOG says that the lobby was left (0x5d4d10) or has another owner (0x5d5a00), even for a moment. Sends no longer ask. A real weak spot, but not what
caused the drops that were logged.

**The clock.** The network runs on a clock of its own (0x1fa3d60, float seconds), moved on in 0x5b2750 by the time since the last step (total 0x1ecd9e0, step
0x7ec248). When the total falls behind the step, the clock stands still until it has caught up. Then nobody times out, and the host stops all sends some
7 s later, because the send budget (0x1e62e90, limit about 518,000 bits) only empties as the clock moves. It also never ends the match, which waits for every
player. Seen in a real match on 2026-12-17, with the clock about 24 hours off; it is put right at once ("CLOCK"), and that match went on. The two
drops logged before it look the same (the host plays on, the joiner is gone after 15 s), but the clock was not in the log yet.
What moves it is not known: a bad reading of Windows' timer, or a stray write to the game's memory (see *Open*).

**Water.** Not the network, but a crash that anyone can get. `RedWater` keeps a list of the pieces of water in view (0x9cae28, 12 bytes each, how many at
0x9cae2c) with room for 1024. The far scenery and the near one each add up to 1024 to it in one frame (0x6ce410), so with much sea in view it writes past the
end and takes what lies there for a Direct3D query: a crash in 0x720b80. Measured with the pack's maps: Mon Calamari up to 1057, Tibrin 965, all others far
below. The four places with the list's size (0x71f8a8, 0x71f8b2, 0x71f2a6, 0x721f38) now say 4096.

**The HUD editor.** The game has one built in (0x546d30, mode at 0x7e6900: 1 is off). When it opens, it pauses the match (0x5334d0 sets 0x1e5605e), online too, and everyone
else drops. Online it can no longer pause. Nothing found in the program opens it.

## Rules of the game worth knowing

- **Timeouts.** Host (0x5b9520): drops a player it has not heard for 15 s, 5 s while they leave. Joiner (0x5b916d): closes the connection after 15 s without the host.
- **Dropping a player** is 0x5b8490, closing a connection 0x5b2af0. The mod logs who called them:

  | Called from | Why |
  | --- | --- |
  | 0x5b958e | timeout |
  | 0x5d0e65 | booted (/boot, 0x5d0df0: only works on an active player) |
  | 0x5e26f6 | they sent a new join while still in the game |
  | 0x5e2122 | not ready 60 s after the map started loading |
  | 0x5c4f32 | rejected while joining |

- **Changing maps** (0x5e1d50, host): waits until every player is ready, at most 60 s from the start of loading. The clock starts again with each map, so a player who was
  silent across the change could stay in the list about as long as the last map took. That would explain the "ghost" that cannot be booted; not shown.
- **Who is in the game** is three sets of bits on the host: pending 0x1fa88a8, current 0x1fa6598 (taken from pending at each frame step, 0x5b99d0), and 0x1fa87a8, which the check for an
  active player (0x5c35a0) reads.
- The frame step goes on when every player's input is there, and fills in for a player up to 3 frames late. It does not wait for a missing one.
- A normal map change shows the host sending 17 byte packets 2 to 3 times a second, and "QUIET" in the log.

## Closed unless they come back

The owner closed both on 2026-12-24: neither happened again. What is known, in case one does:

- **A freeze on Bespin: Platforms** (2026-12-21, Conversion Lite, BFX Clone Wars, sixth match of the session, online). The host's whole program hung 60 s into the match, with
  nothing odd in the log before it. Not a network fault. Neither bots alone nor the lab brought it back. Since 1.4 a thread of its own writes down where the game
  is: look for "FREEZE" and "CRASH?" in the **host's** log. The same address in all five samples is a wait, changing ones are a loop.
- **Stray writes to memory.** The clock's step and the HUD editor's mode are 23 KB apart in the game's data, and both changed without a reason that was found, on one host in one
  session. Drops happen with other hosts too, so a bug of the game fits better than a bad PC. The way to find it: a hardware breakpoint on both addresses.

## Looking closer

- The log's "net:" line has the values above once a second. For a crash, `PROTON_LOG=1` in the launch options writes `~/steam-6060.log` with the address: copy it before the
  game starts again.
- `re/xref.py <exe> <text>...` finds where the program uses a text, `re/dref.py <exe> <address>...` (run it in `re/`) where an address is stored. All of it as text, about 60 MB:
  `i686-w64-mingw32-objdump -d -M intel --no-show-raw-insn BattlefrontII.exe`.
- `tests/freeze.sh` checks the watching thread under Wine, `tests/read.sh` the read loop.
- Logs of real matches are in `logs/` on the owner's PC, not in git: they hold player ids.
