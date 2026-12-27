# Research: dungeon runs and the limit of five an hour

Findings of 2026-12-27, not decisions. **Seen:** read in the source. **Recorded:** somebody's log from this client. **Reported:** others say so. **Concluded:** our own. Nothing was run in the game. LO is LockedOut of [OmnyForever](https://github.com/Omnyseus/OmnyForever), FR is [forever-run-tracker](https://github.com/gordcurrie/forever-run-tracker/blob/main/DESIGN.md) (both MIT, read for facts).

## The limit

| Question | LO | FR | Blizzard |
|---|---|---|---|
| How many | 5 in an hour, measured | 5, the sixth refused, measured | "Players can now reset and enter each dungeon a maximum of 5 times per hour (was 10)" ([hotfix of 2026-11-20](https://us.forums.blizzard.com/en/wow/t/2403040/14)), seen |
| The hour begins | With leaving. One case: entered 05:18, left 05:31, still refused at 06:20 | With entering, by its design, without times | Not said |
| All dungeons together | Assumed | Assumed | The wording says each |
| Character or account | Character, assumed | Account, no test described | "Players" |

- **Both measured in one dungeon only,** Krol'dok Stronghold. So nobody has shown that two dungeons count together.
- Seen: a player was locked out after 75 minutes, and the answer was "Timer starts when you leave the instance" ([2453205](https://us.forums.blizzard.com/en/wow/t/2453205)). That speaks for LO. A limit of 30 a day is the claim of one player.
- FR says what we need too: the limit counts new copies, not entries. Coming back after a wipe does not count.
- The game has no function for the count. It only says "You have entered too many instances recently." (`TRANSFER_ABORT_TOO_MANY_INSTANCES`, `GlobalStrings/enUS.lua:23359`).

## Recognizing a run

- "%s has been reset." (`INSTANCE_RESET_SUCCESS`, `enUS.lua:12503`) comes as `CHAT_MSG_SYSTEM`, one line for each dungeon (FR, read outside).
- System messages are marked as hidden inside dungeons, so ask `issecretvalue` first. A member who is still inside cannot read the line.
- **The name in the line may differ from the name inside.** The client has two names for some dungeons, such as "Deadmines" and "The Deadmines" (`forever-api.md`, "Where the character is").
- **The copy cannot be told.** On Forever the server's part of the number of a creature is scrambled against layer hopping, and it changes within one run (LO). Counters that went by it broke.
- FR misses the same as we would: a reset by somebody else, a copy joined through a group, and a copy that the server gave up. It takes a dungeon not seen for an hour as a new run.
- Mistakes seen elsewhere: one addon made 13 runs out of one visit, another joined two into one (`design.md` of `mark-dungeons`).

## Old text of the zone

Recorded with build 70862 (`github.com/zmarotrix/ForeverAPI`, `docs/checks.md`). The text changed within three seconds after the event:

| Event | Loading screen | By a spell | On foot |
|---|---|---|---|
| `PLAYER_ENTERING_WORLD` | 11 of 19 | 16 of 20 | 3 of 18 |
| `ZONE_CHANGED_NEW_AREA` | 0 of 4 | 3 of 36 | 7 of 51 |

Its advice is to read again a moment later. The page speaks of the text of the zone, not of `GetInstanceInfo()`. In Baggregate nobody has seen it. If it holds, a few seconds of a session can stand under the wrong place today.

## To settle in the game

1. In a group, outside, somebody else resets as the leader: does the line come? And right after leaving the group?
2. At the limit: try another dungeon at once, then a second character.
3. After a refusal: note when the game lets you in again, and when you had entered and left each time.
4. Going in and out once: `/run local f=CreateFrame("Frame") for _,e in ipairs({"PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA"}) do f:RegisterEvent(e) end f:SetScript("OnEvent",function(_,e) for _,s in ipairs({0,1,3}) do C_Timer.After(s,function() print(e,s,GetRealZoneText(),(GetInstanceInfo())) end) end end)`
