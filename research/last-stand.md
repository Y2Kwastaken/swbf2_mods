# Last Stand: how the game ends a match on tickets

December 20 to 21, 2026. From the Mod Tools' `Objective.lua` and the log of real matches (Conquest, Instant Action, one human). The mod is `last_stand/`.

## What the game does

- Each death on a team, a human's too, takes one ticket (`OnCharacterDeath` in `Objective.lua`, while the count is above 0).
- When the count is 0 the same file calls `MissionDefeat(team)` at once. Log of a match that was lost this way:
  `tickets of team 1 are 0: [tickets 0, alive 2, humans alive 1]`, then `MATCH ENDS (defeat for team 1)` with the human and a bot standing.
- The ticket event comes after the death event. `GetNumTeamMembersAlive` includes humans.
- Alive never went above tickets in 102 readings of one match (half had them equal): bots are not spawned past the ticket count. A human can spawn above it (seen:
  `tickets 1, alive 3`) while the count is above 0.
- Capturing all command posts is a second way to lose (`Objective:Complete` and `MissionVictory`), and is not touched.

## What the mod does

Hooks `MissionDefeat`. If the team has a human in the world (scanned, not counted from events: the events lost a human's death once) it skips the call and sets the count to the
units alive, so the human is in the count and every death takes one. When no human is alive at 0 the call goes through. Each time, not once per team: with a once-only rule a human who
died and respawned could be left standing when the bots ran out the count.

## Seen in matches

- The hold fired with one human (`LAST STAND ... count set to 1`) and the match went on until all command posts were lost.
- A normal loss with the human dead went through untouched, and a win was not affected.
- The end of a last stand, seen 2026-12-22 with a scripted player in the lab (Polis Massa): count 1, a bot dies, held and set to 11; the other bots die, count 1;
  the player dies, count 0, "is beaten", match over. At that moment the scan gives no human (`GetCharacterUnit` is nil already) and `GetNumTeamMembersAlive` is 0.
- Not yet seen: two humans on one team, online with the host running it.
