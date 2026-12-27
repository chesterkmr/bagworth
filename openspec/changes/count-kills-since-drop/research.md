# Research: bodies since the last drop

Findings of 2026-12-27, not decisions. **Seen:** read in the source. **Recorded:** somebody's log from this client. **Reported:** others say so. **Concluded:** our own. Nothing was run in the game. W is `github.com/DomenikIrrgang/wowlua`, `crates/wowlua-engine/tests/client/scenarios/`, all recorded outside dungeons.

## Who asks for it, and who has it

- Seen, all on Forever: "Hundreds of kills daily, no loot" ([2453880](https://us.forums.blizzard.com/en/wow/t/2453880)), "Drop rates are ridiculous now" ([2443317](https://us.forums.blizzard.com/en/wow/t/2443317)), "Felcloth and essence of water drop rates" ([2434793](https://us.forums.blizzard.com/en/wow/t/2434793)), "Zero Mob drops" ([2450569](https://us.forums.blizzard.com/en/wow/t/2450569)). In the first a player names "over 230 kills" from a tracker, in the third one goes by three sessions of an hour.
- Reported by Kezan ([#72, #74, #48](https://github.com/ogchicken/kezan/issues), MIT, new): it found no large tracker on Forever with this, and at least 22 posters who count by hand. It is the only one we found. GoldDigger of [OmnyForever](https://github.com/Omnyseus/OmnyForever) keeps drop rates for each creature.

## The loot window

- Recorded (W `combat.lua`, `quest.lua`, `profession.lua`), with auto loot: `LOOT_READY`, 0.25 seconds later `LOOT_OPENED` with a second `LOOT_READY` in the same frame, `LOOT_SLOT_CLEARED` for each slot, often twice, then `LOOT_CLOSED`, at times twice. The line in the chat for the last item comes after that.
- **Contradiction:** forever-run-tracker saw no `LOOT_OPENED` with auto loot. So listen to both and read once until `LOOT_CLOSED`.
- The number of a body stays the same. One copper vein gave four windows with one number.
- Several bodies: looting an area is on by default (`CVars.lua:622` of the client dump). Then `GetLootSourceInfo(slot)` returns pairs of body and amount (seen in GoldDigger). No recording has more than one pair.
- A body without loot has no slot and so no source (concluded). Skinning opens the same body again.

## Kills

- The combat log is closed to addons on this client. Outside `PARTY_KILL` comes with a plain number of the creature (W `combat.lua:678`). Kills by a pet are not recorded.
- `UNIT_LOOT(body, hasLoot)` came with each of nine own kills, before the body was opened, and once more with false when it was empty (W). In the docs with this payload (`UnitDocumentation.lua:4362`). It could count bodies with loot that were left lying.

## In dungeons

- **Our two reports differ.** The one about farming calls the source of loot open there. The one about the client says that two teams, GoldDigger and ryna_agent, read it plainly, and that only the name of the creature is hidden. That is newer and more exact, but nobody here has tried it. So ask `issecretvalue` for every source.
- Kill messages with XP can be read there, but they carry no number of the creature.

## To settle in the game, in one dungeon run with a group

1. `/run local f=CreateFrame("Frame") for _,e in ipairs({"PARTY_KILL","UNIT_LOOT"}) do f:RegisterEvent(e) end f:SetScript("OnEvent",function(_,e,a,b) print(e,issecretvalue(a),issecretvalue(b)) end)`
2. Does `UNIT_LOOT` come for a body that only somebody else may loot?
3. With auto loot off, several bodies in one window: `/run for i=1,GetNumLootItems() do local a,n,b=GetLootSourceInfo(i) print(i,GetLootSlotLink(i),issecretvalue(a),n,b~=nil) end`
4. Skin a body that was counted: is the source the same number?
