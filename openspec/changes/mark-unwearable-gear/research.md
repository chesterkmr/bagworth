# Research: which gear a class can never use

Findings of 2026-12-27, not decisions. **Seen:** read in the source. **Recorded:** somebody's log from this client. **Reported:** others say so. **Concluded:** our own. Nothing was run in the game.

## Who can learn what

Seen in the client's table [SkillRaceClassInfo](https://wago.tools/db2/SkillRaceClassInfo?build=1.60.1.71619) with the names from `SkillLine`, build 1.60.1.71619. Read twice, by two agents, with the same result. The numbers are the kinds of the game, class 2 for weapons and 4 for armor.

| Weapon | Classes | Weapon or armor | Classes |
|---|---|---|---|
| Axe 0 | Warrior, Paladin, Hunter, Rogue, Shaman | Staff 10 | All but Paladin and Rogue |
| Two-hand axe 1 | Warrior, Paladin, Hunter, Shaman | Fist weapon 13 | Warrior, Hunter, Rogue, Shaman, Druid |
| Bow 2, gun 3, thrown 16, crossbow 18 | Warrior, Hunter, Rogue | Dagger 15 | All but Paladin |
| Mace 4 | Warrior, Paladin, Rogue, Priest, Shaman, Druid | Wand 19 | Priest, Mage, Warlock |
| Two-hand mace 5 | Warrior, Paladin, Shaman, Druid | Leather 2 | Warrior, Paladin, Hunter, Rogue, Shaman, Druid |
| Polearm 6 | Warrior, Paladin, Hunter, Druid, from 20 | Mail 3 | Warrior, Paladin, from 40 also Hunter and Shaman |
| Sword 7 | Warrior, Paladin, Hunter, Rogue, Mage, Warlock | Plate 4 | Warrior, Paladin, from 40 |
| Two-hand sword 8 | Warrior, Paladin, Hunter | Shield 6 | Warrior, Paladin, Shaman |

- Two weapons at once: Rogue from 10, Warrior and Hunter from 20, Shaman. 26 weapons go only into the off hand.
- Libram 7 is for paladins, idol 8 for druids, totem 9 for shamans, by the limits of these items (seen by one agent). Cloaks count as cloth, so ask for the place where a piece is worn first.
- **Different from Classic:** rogues can learn axes. Two guides say so too, and they call polearms for druids new (reported, read as summaries).
- **The mistake to avoid, seen:** the addon JunkMate has a list without axes for rogues and polearms for druids, and calls them unusable.

## Pieces that are kept for certain classes

- Seen in `ItemSparse`: 1,324 of 7,926 weapons and pieces of armor. Some of them are not in the game.
- A line of a tooltip can carry a kind of requirement: race or class 0, skill 2, level 5 (`Blizzard_APIDocumentationGenerated/TooltipInfoSharedDocumentation.lua:127-141`). Recorded for the spell of a trainer, not for an item. So 0 that is not met would mean "never", and 2 and 5 "not yet" (concluded).
- `C_PlayerInfo.CanUseItem` and `C_Item.IsUsableItem` only say yes or no, without a reason. They cannot tell "never" from "not yet".

## What others do, and what the game shows

- Forever Simple Junk and KeepOrSell use it as a rule for selling, Armor Type Warning as a line in the tooltip.
- Seen: no red tint for such pieces in the code of the bags, only for the goods of a vendor.
- **Reported by an issue of Scrap:** it sold white soulbound pieces that a quest in the Barrens needs, because the game does not call them quest items ([Scrap #326](https://github.com/Jaliborc/Scrap/issues/326)). So the mark must not read as "can go".
- Demand, seen: [254419](https://us.forums.blizzard.com/en/wow/t/254419) with 8,767 views, and [170921](https://eu.forums.blizzard.com/en/wow/t/170921). Both are from Classic.

## To settle in the game

- Only for later, with a piece in the first slot that names classes: `/run for _,l in ipairs(C_TooltipInfo.GetBagItem(0,1).lines) do if l.requirementType then print(l.leftText,l.requirementType,l.usable) end end`
- One look with two characters, for example a mage and a hunter below 40: do the marks fit what the tooltips say?
