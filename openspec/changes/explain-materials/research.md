# Research: what a material is for

Findings of 2026-12-27, not decisions. **Seen:** read in the source. **Recorded:** somebody's log from this client. **Reported:** others say so. **Concluded:** our own. Nothing was run in the game.

## Who asks, and who answers

- Seen: "How to know what to keep" ([170921](https://eu.forums.blizzard.com/en/wow/t/170921), Classic, 1,778 views). The answer there is a link to a website.
- Keep or Toss names whole recipes and has 957,000 downloads, but it leans on data that we do not ship. TooltipExtraData shows icons (2,000).
- Seen: the client has only the words "Crafting Reagent" for it (`PROFESSIONS_USED_IN_COOKING`, `GlobalStrings/enUS.lua:17331`).

## The kinds, and who uses them

Seen in the tables `ItemSubClass`, `Item`, `SkillLineAbility` and `SpellReagents` of build 1.60.1.71619 on [wago.tools](https://wago.tools/db2/ItemSubClass?build=1.60.1.71619). Counted are materials of class 7 that a recipe of the profession takes. Some recipes may not be in the game.

| Kind | Materials | Professions, by how many of these materials they take |
|---|---|---|
| 1 Parts | 46 | Engineering 45 |
| 5 Cloth | 25 | Tailoring 25, Leatherworking 17, Engineering 14, First Aid 8 |
| 6 Leather | 64 | Leatherworking 63, Tailoring 14, Blacksmithing 13, Engineering 12 |
| 7 Metal & Stone | 50 | Blacksmithing 34, Engineering 26, Mining 26, Enchanting 10 |
| 8 Cooking | 73 | Cooking 72 |
| 9 Herb | 38 | Alchemy 37, Enchanting 14, Cooking 8, First Aid 6 |
| 10 Elemental | 16 | Six professions, 11 to 15 each |
| 11 Other | 94 | All |
| 12 Enchanting | 31 | Enchanting 31, Tailoring 10, Engineering 6 |

- **Why the proposal names First Aid for cloth and not Leatherworking:** thread and silk count as cloth too, and these are what Leatherworking mostly takes. Of the five plain cloths, from Linen to Runecloth, it takes only the last two. First Aid and Engineering take all five (counted anew in the same tables).
- **Seen: "Other" is a mixed bag.** Empty Vial, Tigerseye, Arcane Crystal, Small Lustrous Pearl, Simple Wood and clams all are 11.
- Our sign "Reagents" also covers class 5 and Miscellaneous 1, such as poisons and what spells use up (`ItemTypes.lua:18, 40`). They get no line.

## The professions of the character

- Recorded: `GetProfessions()` returns five places, two main ones, First Aid, Fishing, Cooking, and nil for none. `GetProfessionInfo(place)` gives the name first, the skill third, the maximum fourth and the number of the profession seventh, there Blacksmithing, 87, 150, 164.
- So the names of the professions that the character has are certain. The others need `C_TradeSkillUI.GetTradeSkillDisplayName(skillLineID)` (`TradeSkillUIDocumentation.lua:882`).
- Numbers: Alchemy 171, Blacksmithing 164, Enchanting 333, Engineering 202, Leatherworking 165, Mining 186, Tailoring 197, Cooking 185, First Aid 129. No profession is new against the old game.
- `SKILL_LINES_CHANGED` comes with every point of any skill, weapons too. So it is a bad reason to do work.
- **A trap,** reported: Keep or Toss stuttered while the mouse went over gear. The game builds a tooltip several times a second, so the line has to be cheap: look at the kind first and leave early, as our line about finished quests does.

## To settle in the game

- Right after a login, before any profession window was open: `/dump C_TradeSkillUI.GetTradeSkillDisplayName(165), C_Item.GetItemSubClassInfo(7,6)`. Expected: "Leatherworking" and "Leather".
- `/run for n=1,5 do local i=select(n,GetProfessions()) if i then print(GetProfessionInfo(i)) end end`
