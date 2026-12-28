# Build sheet: a new dungeon is a new session

`mockup.html` shows it. Where the two differ, the numbers here win. Sizes in UI units. **What is not named here stays as in the build sheets of `track-earnings`, `track-xp`, `minimize-trackers` and `extend-gold-tracker`.** Nothing here was run in game, and **nobody has looked at the mockup as a picture yet:** the game was running, so no browser was started. It was checked by calculation: 35 pictures, no two parts touch, nothing stands out of its window, and the windows to try were played by a script. Words used here: **to cut** is to save the session as Reset does and start a new one. **Elsewhere** is in a dungeon or raid that is not the last one of the session. "Dungeon" below means both.

## Direction
Three small signs, no new window: **one line in the chat, one line in the tracker, and one other word on the button** where a click would cut. At the door there is no motion and no sound, at the click only the sound under "The button".
| Rejected | Why |
|---|---|
| Name of the dungeon in the tracker | The window would have to be as wide as the longest name |
| A word or a flash in the small form | It has no room for one, and nothing flashes there |
| The chat line only while the windows are closed | An open small tracker would then say nothing at all |
| The button stays "Resume", only with a note | It would name what it does not do |
| The loot list stays with the old session, as after Reset | New loot would then come in nowhere in sight |

## When what is said
The line in the chat **names only sessions that were saved,** so with gold saved and an empty XP session it is the one for gold. It comes with the windows large, small or closed.
| Moment | Tracker | Chat |
|---|---|---|
| At the door, running, one minute or more, **something to save** | New session, note `last` | One line for both trackers together, 3 seconds after the loading screen (`SECONDS_BEFORE_CHAT`) |
| The same, **nothing to save** | New session. Note: the reason that Reset would show, "Not saved: nothing was counted.", in the XP tracker also "Not saved: under 1 XP per hour." | Nothing |
| At the door, running, **under one minute** | Goes on, nothing changes | Nothing |
| At the door, **paused** | Stays paused. One minute or more: word "Start", note `first` | Nothing |
| Click on that "Start" | As at the door | The same line, at once |
| Same dungeon, another copy or wing of it, outside, battleground | Nothing changes. A paused one says "Resume" | Nothing |

## Texts
Widths are those of the note font at Text Size 100% and 200%, by the letters of `tests/window_spacing_test.lua`.
| Name | Where | Text | Width |
|---|---|---|---|
| `last` | Note under the bar, tooltip of the small form, both trackers | "Your last session was saved." | 145, 289 |
| `first` | The same two places, and tooltip of the small form's button | "Start saves this session first." | 141, 282 |
| Button | Both trackers | `START` (`GlobalStrings/enUS.lua:22262` of the dump) in place of "Resume" | Fits, the button is made for all three words |
| Chat, gold | System line, `ChatFrameUtil.DisplaySystemMessageInPrimary` (`Blizzard_ChatFrameBase/Shared/ChatFrameUtil.lua:297`) | "Baggregate: Your gold session was saved to the history. A new one started in %s." | |
| Chat, XP | The same | "Baggregate: Your XP session was saved to the history. A new one started in %s." | |
| Chat, both | The same | "Baggregate: Your gold and XP sessions were saved to the history. New ones started in %s." | |

- **%s is the dungeon just entered,** as `ns.getZone` returns it. Never the name of the saved session: those of gold and XP can differ, and one can have none.
- **No window gets wider.** The longest old note of both trackers is "Not saved: nothing was counted." with 164 and 327. Put both new ones into the lists that `layOut` measures all the same. Played with the addon's own code, all six Text Sizes, English, German, Russian and made-up buttons of two letters: same sizes with and without them.

## The note line
Place, font and color as today: `window.note`, `BaggregateFontHighlightSmall`, white, centered, below the bar box, in the line that is always reserved. It touches nothing new, so no least distance changes. **The large form has room for one. The first that applies:**
1. `first`, while paused elsewhere with one minute or more **and something to save**. It takes the place of `last`, in the tooltip too
2. `last`, until **five minutes are counted** in the new session. It goes with the next drawing, at most 10 seconds later. No timer of its own. A pause keeps it, Reset takes it away, and it is in no saved table, so `/reload` does too. **If nothing was saved, the reason from the table above stands in its place,** with the same rank and just as long
3. As today: "Some loot could not be counted.", "Shown after one minute.", "Auction prices were off for some loot.", "Coins include your group share."

Hidden loot sets its note by itself today (`markIncomplete`): it has to keep to this order. The tooltip of the small form lists all that apply, in this order. The XP one too, below its amounts.

## The button
| State | Large | Small |
|---|---|---|
| Paused, elsewhere, one minute or more | "Start", at rest, pointed at and pressed as the game's button | Art of play, as today. Its tooltip is `first` as a white title in place of the word |
| The same with nothing to save | "Start", no note `first` | Tooltip "Start" |
| Any other pause | "Resume" | Tooltip "Resume" |
| XP at the highest level | As today: "Resume", disabled, no note | As today |

Word and note go by the place at each drawing. **Draw a paused tracker anew after every loading screen while it is in sight.** The click asks for the place once more and goes by that. Sound of the click: `IG_MAINMENU_OPTION_CHECKBOX_ON`, as Resume, and not that of Reset as well.

## Open windows
| Window | At the door | At the click on "Start" |
|---|---|---|
| Tracker | Drawn anew, no motion: bars and amounts jump. Light on. List button stays pressed in | The same |
| Gold history, XP history | As after Reset: `ns.showSaved`, `ns.showSavedXP`. New row on top, in sight, lit .3 s | The same |
| **Loot list with the running session** | **Not `ns.followReset`, but `ns.drawLoot(true)`:** it goes on with the new session, "Running" and "Nothing looted yet.". **Somebody reads in it** (mouse on it, or scrolled down): nothing moves. It keeps the old loot and its sum, "2 new" counts what comes, and the new session comes in when the mouse leaves at the top or at a click on "2 new" | `ns.drawLoot()`, as Resume does today: at once |
| Loot list with a saved session | Stays as it is | The same |

All of this comes last, after the old session is saved and the new one runs, as in Reset.

## Assumptions, first what the player loses or is not told
1. **Loot lists go sooner.** Only the last 20 sessions keep theirs, and now every dungeon makes one. Nothing says so when an old one goes. 2. **No common sum any more** for an evening through several dungeons, no switch, no way back. 3. A session of a minute or more with nothing counted is dropped, and with it the mark that some loot could not be counted. So is an XP session under 1 XP per hour. Only the tracker says so, for five counted minutes. 4. The way to the next dungeon and the loading screen count for the old session and lower its gold per hour. 5. Loot from the minute before the door counts for the new dungeon. 6. Two runs of one dungeon stay one session, and so do the wings of the Scarlet Monastery and of Dire Maul: the game has one name for each. 7. More short sessions make it easier for a lucky one to become the best gold per hour. 8. Whoever looks at the tracker only after five minutes finds the reason in the chat or in the history. 9. `/reload` within three seconds of the door drops the chat line, as after a login. 10. The number is "--" for the first minute, and in the large form `last` stands where the reason for that would be.

## To look at in the game
| What | How to see it | If it fails |
|---|---|---|
| The cut comes at the door, and the chat has the new name | Both trackers running for a minute with loot, Stratholme, then Scholomance | The place can still be the old one right after the loading screen: ask again at `ZONE_CHANGED_NEW_AREA` |
| The chat line is not lost above the game's own lines | The same | Two seconds later |
| Die, run back, go in | The session goes on, no line | Nobody has recorded what place the client tells a ghost. Note which one it is |
| Pause, walk into another dungeon | The button says "Start" without a click on the window | Draw once more one second later |
| Loot list and history open at the door | Whether the game closes them at a loading screen is not known. If it does, nothing here is needed | |
| Both notes at Text Size 200% | On the options page, then each state | Shorter words, never a wider window |
