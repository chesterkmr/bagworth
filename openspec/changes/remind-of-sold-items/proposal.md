**An idea plan of 2026-12-27. Not designed, not planned in full, not ordered to be built.** The owner picked this idea from a list of 18 and wants it worked out now, and planned and designed later. The findings are in [research.md](research.md).

## Why

Players sell a good piece among the trash and notice it too late. On Forever this costs more than elsewhere: in several threads players report that Blizzard's item restoration does not list items that exist only here. While the piece is still under Buyback, any mistake can be undone, but nothing tells the player to look.

## What Changes

After the sale of something good, one quiet line at the vendor says that it can still be bought back.

**From play**

- You sell trash with quick right-clicks, and your hat is among it. A line at the vendor says "Sold: Bad Hat. Still under Buyback." You click the tab Buyback and have it again.
- You sell ten green pieces on purpose. There is still only one line: "Sold: 10 good items. Still under Buyback."
- You sell a ring by mistake and then 14 gray items. The game keeps only the last 12 sales, so the ring is gone from Buyback, and the line goes with it. Nothing tells you that it is gone.

**The rules**

- **What counts:** green or better, sold to a vendor by hand or by another addon. Gray and white do not count, see question 1.
- **One line for each visit,** whatever is sold. It names a single item, and from two on it says how many.
- **The line is only there while it is true.** It follows the game's list of sales: what is bought back or has dropped out no longer counts, and without any item the line is gone.
- **Nothing is blocked, asked or bought back.** Baggregate only says it.
- Buying something causes no line.
- If the game does not tell which item was sold, there is no line.

**The first version:** the line at the vendor and its switch. **Later:** a last word when the vendor is closed, the hint "the next sale pushes it out", and a list of what was sold on this day.

Not part of this change: locking items against sale, a question before a sale, buying back by a click of ours, auctions, mail, trades, and items that were destroyed or disenchanted.

## What the player loses or is not told

- **White and gray mistakes cause no line,** such as a white tabard.
- **Who notices it after the vendor is closed gets no help from the first version** (question 3). In the threads that was the usual case.
- Who sells green pieces at every visit sees the line at every visit, until they switch it off.

## What it needs from the game

| Need | State |
|---|---|
| A sale has happened | Recorded: `MERCHANT_UPDATE`, about 0.4 seconds after the click, and the list is right by then |
| What was sold | Recorded: `GetBuybackItemInfo` gives name, picture, price, count and whether it is bound. The newest is the last. The link comes from `GetBuybackItemLink`, which the game's own window uses |
| Room for 12 only | Seen in the game's window. With 12 in the list the number stays 12, so the items have to be compared and not counted (concluded) |
| Vendor opens and closes | `MERCHANT_SHOW` and `MERCHANT_CLOSED`. The second is recorded to come twice in most cases |
| **How long the list stays:** after closing, at another vendor, after `/reload`, after a login | **Not confirmed.** It decides question 3 and the words of the line |
| Whether the button for all junk puts its items into the list | Not confirmed. The game's own question says no, another addon says yes |

## What is saved

One setting for the account, only while the line is switched off. v0.0.15-alpha leaves it alone. What was sold is not saved.

## Together with other changes

- **The game shows the last sale already:** picture and name at the lower edge of the vendor's window. So this line helps most when more was sold after the mistake.
- **One file for the vendor:** `show-repair-costs` listens at the vendor too. Both should use the same new file, the only one that asks about vendors. Whichever is built first brings it.
- It keeps the decision of `minimize-trackers` that the chat gets a line of ours only after a login, if question 2 is answered as recommended.
- It needs a row on an options page, and there is room for one row only, see `explain-materials`.

## Capabilities
### New Capabilities
- `sale-reminder`: which sales count, what the line says, and when it goes
### Modified Capabilities
- `options-page`: one more switch

## Impact

One new file for the vendor, `UI.lua` or a new file for the line, `Options.lua`, `Baggregate.toc`, and a test that plays the recorded sales in their order. Rough size: medium.

## To decide in the proper planning

1. **Which sales count?** (a) Green or better. (b) Also white pieces that are bound, such as a tabard from a quest. (c) Only what is bound, so what you have worn or got for yourself. **Recommended: (b).** The mistakes in the threads were shoulders, a tabard and a ring. (c) would be the quietest, but it misses a blue piece that you wanted to send to a friend.
2. **Where does the line stand?** (a) In the chat. (b) At the vendor's window, as a small text of ours that goes with it. **Recommended: (b).** A line in the chat cannot be taken back when it is no longer true, and chat lines at the vendor have annoyed players of another addon.
3. **What happens when the vendor closes?** (a) The line goes. (b) A last line in the chat, such as "Until you log out, every vendor sells your ring back." **Recommended: (a) at first, and (b) as soon as a look in the game has shown that this is true.** It would help in most of the reported cases.
4. **Is it on at first?** **Recommended: yes.** Nobody looks for such a switch before the first mistake.

## Assumptions to confirm

1. Items are named in the game's own words, and our sentence is English.
2. The line counts from the opening of the vendor. What is still in the list from an earlier visit causes none.
3. Two pieces with the same name count as two.

## For the designer

- A small text at the vendor's window that nobody can overlook who has just made a mistake, and that disturbs nobody else. The window has a page with goods and one with sales, and its lower edge is full.
- One name, several items, and long names.
- Whether pointing at the line lists all the items.
- The row on the options page.
