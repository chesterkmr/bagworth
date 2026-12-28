# Research: sessions and dungeons

**Findings of `researcher` of 2026-12-28, not decisions.** What follows from them is in [design.md](design.md). **Seen:** read in the source. **Recorded:** somebody's log from this client. **Reported:** others say so. **Concluded:** our own. UI source read: 1.60.1.71619. Nothing was run in the game.

## The report

A tester ran a tracker in Stratholme, went into the next dungeon without Reset, and everything stood under Stratholme. Version, language and the second dungeon are not known. **The cause is confirmed by reading our code:** only the Reset button ends a session, `ns.enterZone` only adds a place, and `listZones` names the entry after the place with the most time.

## How others do it

All seen in their files.

| Addon | At first | What starts it | What happens |
|---|---|---|---|
| Skada, [Forever build](https://github.com/zarnivoop/skada/tree/midnight), `Skada.lua:2308`, `Settings.lua` or `Options.lua:129`. No license found | No. Also Yes and Ask | From outside to inside, without a check for ghosts | Old data is deleted |
| Recount r1127, [a fork](https://github.com/GrimfallAddonFixes/recount-grimfall) for client 3.3.5, `deletion.lua`, `Recount.lua:314-317, 2010-2011`. No license found | On, with a pop-up | Another name than the last instance, ghosts ignored | Deleted |
| [Details](https://github.com/Tercioo/Details-Damage-Meter), Retail, `core/control.lua:1966`, `functions/profiles.lua:899`, pull request 1028. License of its own, not read | Manual. Also Prompt and Auto | Another map number, or 6 hours. Acts 1 to 2 seconds later | Deleted |
| [FarmLog](https://github.com/E1ila/FarmLog), Classic, MIT, `README.md`, `FarmLog.lua:191, 2530-2543` | Off | Any instance | Switches to a farm of that name, keeps the old one, pauses on leaving |
| [Nibbelz Instance Farm](https://github.com/Nibbelz/NibbelzInstanceFarm), Forever, all rights reserved, `CHANGELOG.md`, `Farm.lua:315-343` | Off | Entering, only if no session runs | Asks "Start?". "... has been reset" saves and ends |
| GoldDigger of [OmnyForever](https://github.com/Omnyseus/OmnyForever), Forever, MIT, `OmnyForever_GoldDigger/docs/SPEC.md`, `.scratch/golddigger/issues/13-dungeon-reset.md` | Never splits | | One session is shown as "4 dungeons". Its automatic sessions end at the exit |
| LootAppraiser | No such thing | | |

## To avoid

| | |
|---|---|
| A1, seen | FarmLog 1.1 removed its question "Reset Data" at instances and after `/reload`. GoldDigger dropped "Ask" for resetting dungeons in favor of a countdown with "Keep". Recount's own code calls its pop-up "annoying" |
| A2, concluded | Skada asks or resets again after every corpse run. Comparing with the name of the last dungeon avoids it |
| A3, seen | [Nova](https://github.com/arye321/NovaInstanceTracker_xd) (a copy of Nova 2.38, `Modules/Data.lua:1066-1100`, no license found) and GoldDigger note that the ghost state can be wrong right after a loading screen |
| A4, seen | Details misses a second run of the same dungeon |
| A5, seen | Recount needed `PLAYER_ENTERING_WORLD` as well, because entering Onyxia's Lair is no new zone |
| A6, concluded | `ns.toEntry` drops a session under a minute with its loot (`Earnings.lua:439`), so no automatic end then |
| A7, concluded | Pause in A and Resume in B still mixes, also after a login |

No complaints were found in forums, only one ticket of Skada about it breaking at instances: https://www.wowace.com/projects/skada/issues/269.

## Telling dungeons apart

- **A, outside, B:** safe by name and kind, also straight from one instance into another.
- **A, outside, A:** a corpse run and a fresh copy look the same. Nibbelz says that the numbers of enemies tell the copy, OmnyForever says that the game hides it. Unresolved, so not used.
- **The open world first:** can be told, but Start at the entrance looks like an hour of questing. **The researcher recommended to let the session go on there,** because Start at the entrance is common. The plan decides otherwise, see "Assumptions to confirm", number 2, in [proposal.md](proposal.md).

## This client

- `StaticPopup_Show` has no check for a fight (seen, `StaticPopup.lua:309-440`). It shows nothing during a cinematic (`:1055`), nor to the dead without `whileDead` (`GameDialog.lua:907`), and there are four boxes. Blizzard's file guards against what boxes of addons leave behind (`:94-104`, seen). One addon page lists the call as a common cause of taint (reported).
- At a hearthstone within Kalimdor `GetInstanceInfo()` answered at `PLAYER_ENTERING_WORLD`, and `ZONE_CHANGED_NEW_AREA` came 0.15 seconds later (recorded, build 70425, https://github.com/DomenikIrrgang/wowlua, `crates/wowlua-engine/tests/client/scenarios/hearth.lua:186-490`). That does not show whether the name is new after a dungeon.
- forever-run-tracker reads it there without a delay (seen). Others wait 0.5 seconds (Nova, Nibbelz) or ask again after 5 seconds (Recount).
- **The text of the zone can be old for up to three seconds** (recorded, `research.md` of `count-dungeon-runs`, "Old text of the zone"). While a session runs, an old reading can only delay a cut and never cause a false one, because the old place is the last dungeon or outside (concluded). For a click on "Start" in a pause that does not hold, see decision 4 in `design.md`.

## Loot around the change

- The client cancels open rolls at `PLAYER_LEAVING_WORLD` (recorded, `hearth.lua`). Whether an item that was won still arrives later is not known. It would count for the new dungeon.
- Nova moved its ending to `PLAYER_ENTERING_WORLD`, because the chat connected late for some players.

## Not confirmed

- The name of the dungeon at the event, from A to outside and into B. Line 4 under "To settle in the game" in `research.md` of `count-dungeon-runs` shows it.
- What place the client tells a ghost.

## Not taken

Splitting only at the first loot or XP in B, dated back to the door (from FarmLog's list of things to do). Looking in would then cost nothing, but until then the tracker shows the sum of A.

## Not readable

mmo-champion.com (403) and Recount's tickets on WowAce (404). The comments on CurseForge were not looked at.
