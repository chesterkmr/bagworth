**An idea plan of 2026-12-27. Not designed, not planned in full, not ordered to be built.** The owner picked this idea from a list of 18 and wants it worked out now, and planned and designed later. The findings are in [research.md](research.md).

## Why

A beginner loots leather, ore, herbs and dust and does not know who needs them. The tooltip of the game says "Crafting Reagent" and nothing about the profession. New players are sent to a website for exactly this question.

## What Changes

One line in the tooltip of a material in the bags: what kind it is, which profession mostly uses it, and whether the character has that profession.

**From play**

- Your warrior is a miner and blacksmith and skins nothing, but finds Medium Leather in a chest. The tooltip says "Leather: mostly for Leatherworking, which you do not have."
- The same warrior points at Copper Ore: "Metal & Stone: mostly for Blacksmithing and Engineering. You have Blacksmithing."
- A new priest points at Linen Cloth: "Cloth: mostly for Tailoring and First Aid. Everybody can learn First Aid."

**The rules**

- **The line goes by the kind of material that the game has given the item.** There is one sentence for each kind, and no list of recipes.
  Cloth: Tailoring and First Aid. Leather: Leatherworking. Metal & Stone: Blacksmithing and Engineering. Herb: Alchemy. Parts: Engineering. Cooking and Enchanting: the profession of the same name. Elemental: several professions.
- **"Mostly" is always there,** because it is true for the kind and not for every item. Metal is also smelted by miners, and herbs go into some enchantments. Where kind and profession have the same name, the line says it once.
- **No line for the kind "Other"** and for what spells use up. Gems, pearls and vials are "Other" in this client, and nothing true can be said of all of them.
- **The line never says what to do.** Not "keep", not "sell", not "useless". A quest can ask for cloth or leather too.
- The line says which of the named professions the character has, and if it has none of them, it says that too.
- First Aid and Cooking are open to everybody, and the line says so while the character has not learned them.
- The names of kinds and professions are the game's own words, in the language of the game. The sentence around them is English, as everywhere in Baggregate.

**The first version:** the table, the line in the bags, and a switch. **Later:** the line in other tooltips (question 1), and "your recipes use it", which needs a visit to the profession window first.

Not part of this change: recipes, levels of a profession, where a material is found, prices, and signs on the slots.

## What the player loses or is not told

- The line does not know recipes. For a single item it can miss the most important use.
- It does not say that a quest could want the material.
- Gems, pearls, vials, poisons and what spells use up have no line, and nothing says why.
- Who knows all this already sees one line more in many tooltips until they switch it off.

## What it needs from the game

| Need | State |
|---|---|
| Kind of material, and its name in the language of the game | The kind is there already. The name is confirmed in the docs: `C_Item.GetItemSubClassInfo` |
| Name of a profession | Confirmed in the docs: `C_TradeSkillUI.GetTradeSkillDisplayName`. Not confirmed: whether it answers before the profession window was open |
| Professions of the character | Recorded: `GetProfessions()` gives two main ones, First Aid, Fishing and Cooking |
| A new or dropped profession | Asked for at each tooltip, so no event is needed. Whether that is quick enough has to be measured, because the game builds a tooltip several times a second |
| A line in the tooltip | In use since `mark-item-types` |

## What is saved

One setting for the account, only while the line is switched off. v0.0.15-alpha leaves it alone.

## Together with other changes

- **Builds on** `mark-item-types`, whose code adds the only line of ours in tooltips. Today that line comes only with "Item signs" on. This one needs a switch of its own.
- It widens a decision of that change: only left over quest items had a line of ours in the game's tooltip.
- **The first options page has room for exactly one more row.** This switch would take it. `remind-of-sold-items` and `signal-valuable-loot` need rows too.
- `mark-unwearable-gear` adds a line in the same place. `show-cheapest-items` could use the professions to leave out what the character needs.

## Capabilities
### New Capabilities
- `material-hints`: the line about a material, what it says and when there is none
### Modified Capabilities
- `options-page`: one more switch

## Impact

One new file with the table and the question for the professions, `Signs.lua` or a file of its own for all our tooltip lines, `Options.lua`, and a test. Rough size: small.

## To decide in the proper planning

1. **Where does the line stand?** (a) Only at items in your bags, as our other line. (b) In every tooltip of the game: loot, vendor, auction house, links in the chat. **Recommended: (a).** The question comes up in the bags. (b) is hardly more work, but it puts our line into windows that have nothing to do with Baggregate.
2. **Who sees it at first?** (a) Everybody, with a switch. (b) Nobody, until they switch it on. **Recommended: (a).** Beginners are the ones who need it and the last ones to look for a switch.
3. **What does cloth say?** (a) Tailoring and First Aid. (b) Only Tailoring. **Recommended: (a).** First Aid takes every plain cloth, and everybody can learn it. Engineering takes all of them too, but for few things.
4. **What about the kinds without a line?** (a) Nothing. (b) "Used by several professions." **Recommended: (a) for "Other",** because a Hexed Pendant and an Empty Vial have nothing in common.

## Assumptions to confirm

1. The skill in numbers, such as "87 of 150", is not shown.
2. Fishing is named nowhere, because no kind of material belongs to it.

## For the designer

- The line in the tooltip of a bag item: its color, and its place below what the game says and beside our line about a finished quest.
- How "you have it" differs from "you do not have it", without color alone.
- One line or two, because the German and Russian names of professions are long.
- The row on the options page.
