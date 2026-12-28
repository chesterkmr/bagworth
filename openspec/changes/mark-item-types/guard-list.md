# The guard list

Item numbers that never count as left over, whatever rule A, B or C says (decision 14 in [design.md](design.md)). `GuardList.lua` holds exactly these 864 numbers, in two groups: 640 that several quests name, and 224 that start a daily quest.

## Several quests name them

**Counting rule.** An item is in this group if two or more quests name it. A quest names an item if it asks for it (`objectives` of the type `item`), if the item drops for it (`itemDrops`), or if it hands it out (`startItemId`). Nothing else is asked: not which of the two quests the character has done, not the race, not what kind of item it is.

**Source.** `quests.enUS.json` of every client build that has one, 15 files from 1.60.1.70532 to 1.60.1.71619, in `data/wowf/` of `github.com/JIVESCORP/eg-link-output-wowf`, read on 2026-12-26. Each file holds only the quests that players' games asked for in that build, so all of them together know more: 5,811 quests that name 3,760 items, 635 of them by two or more. The file of 1.60.1.71542 alone has 5,454 quests and gives 593, that of 1.60.1.71619 has 4,974 and gives 532.

**Credit,** also in the file and in README.md: "Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0. Reduced to the numbers of items that several quests name, or that start a daily or weekly quest."

**License,** read on 2026-12-28 in `README.md`, section "License", and in `LICENSE` of that repository: CC BY 4.0. The data may be used for anything, also commercially and in closed source, with the credit "Data from Efficient Games, licensed under CC BY 4.0". Whoever changed the data has to say so.

**Added by hand, 5 numbers** that the count does not find and that are needed all the same: 6766 Flayed Demon Skin (drops for one quest and starts another, which only the client's item table tells), 9240 Mallet of Zul'Farrak, 11000 Shadowforge Key, 16309 Drakefire Amulet and 21100 Coin of Ancestry (needed without a quest that names them twice).

| Rule | Items it could mark, by the client's item tables | Of these in this group |
|---|---|---|
| A, surplus | 2,037: class 12, bind type 4, no use, asked for by a quest | 266 |
| B, starts a finished quest | 560: has a quest that it starts | 11 |
| C, handed out or used | 921: class 12, starts no quest, handed out by a quest or with a use | 192 |
| Any of the three | | 336 |

The other 304 of this group are ordinary goods, armor and the like, which no rule can mark today. They stay on the list: leaving them out needs a second source, and the item table does not tell the bind type of some of these items.

Of the 619 items of rule A of which a quest asks for more than one, the likely ones to be left over, 46 are on the list.

**The 22 numbers of the first research** are all on the list. What was different there:
- 20606, 20607 and 20608, the voodoo feathers, are class 15. Rule A asks for class 12, so it could not mark them anyway.
- Rule B had 8 numbers. 11463 Undelivered Parcel (starts 4281, handed out by 4135 too), 18706 Arena Master (7810 and 7908) and 6766 were missing.
- Rule C had "43 of 244", without the numbers. Handed out, class 12, starts no quest and not asked for by the quest itself gives 41 of 231 in the same file.

## They start a daily or weekly quest

Found by `reviewer` on 2026-12-26: whoever has done such a quest today needs its item again tomorrow. For an item that starts a quest, the addon only has the game's own word on "repeatable", and whether that covers daily quests is not known (check 8.1).

**Counting rule.** An item is in this group if it starts a quest that any of the 15 files calls daily or weekly. Which quest an item starts says the client's own table, [ItemSparse](https://wago.tools/db2/ItemSparse?build=1.60.1.71619), column `StartQuestID`: 560 items. Daily is 0x1000 in `flags`, weekly 0x8000, as in `QuestDef.h` of TrinityCore (lines 226 and 229). **Checked** against quests that are known: 0x1000 is on 225, which are the 72 missions of the Nightmare Incursions, "Fight the Nightmare Incursions", "Clear the Forest!" and "Repelling Invaders" of Ashenvale, and 150 Craftsman's Writs. 0x8000 is on one, "Master Angler", for the winner of the weekly fishing contest in Stranglethorn.

| Items | How many | Bound, so that rule B could mark them |
|---|---|---|
| Nightmare Incursions, Duskwood to Feralas, 219962 to 220052 | 72 | yes |
| 211813 Silverwing Sentinel Charm, 211814 Warsong Outrider Mark | 2 | yes |
| Craftsman's Writs, 264011 to 264160 | 150 | no. Daily up to build 71139, no longer from 71309 on. Listed all the same, like everything that any file knows |

Together 224, all daily: no item starts the weekly one. None of them is in the first group.

**What this cannot find:** 85 of the 560 items start a quest that none of the files has, for example the Task Briefings of Ahn'Qiraj. If one of them comes back every day and the game does not call it repeatable, its item can have a wrong check.

## The copy

**To check the copy in `GuardList.lua`:** 864 numbers, the sum 89315789. In each group every number is larger than the one before.

| Group | Numbers | First | Last | Sum |
|---|---|---|---|---|
| Several quests | 640 | 159 | 286104 | 33438440 |
| Daily or weekly quest | 224 | 211813 | 264160 | 55877349 |

**To count anew** for a later build: fetch the files and the table, apply both rules, add the five by hand to the first group. Never take a number off by hand.

Several quests name them:

```
159, 730, 737, 750, 769, 921, 1083, 1179, 1206, 1327, 1637, 2007, 2161, 2309, 2318, 2320, 2447, 2449, 2560,
2563, 2589, 2592, 2619, 2637, 2702, 2713, 2840, 2842, 2868, 2885, 2944, 3234, 3353, 3371, 3388, 3521, 3554,
3575, 3577, 3616, 3626, 3706, 3712, 3713, 3821, 3823, 3827, 3829, 3835, 3853, 3855, 3857, 3860, 3898, 3901,
3912, 3932, 3935, 3985, 4016, 4027, 4234, 4304, 4306, 4338, 4363, 4371, 4384, 4392, 4407, 4615, 4635, 4640,
4641, 4644, 4645, 4646, 4648, 4654, 4843, 4844, 4845, 4883, 5026, 5072, 5075, 5080, 5168, 5251, 5338, 5387,
5388, 5462, 5463, 5469, 5481, 5490, 5646, 5717, 5738, 5739, 5806, 5852, 5862, 5868, 5881, 5917, 5918, 5919,
5942, 5947, 5950, 6037, 6040, 6064, 6067, 6245, 6441, 6624, 6635, 6652, 6653, 6654, 6655, 6656, 6766, 6840,
6841, 6866, 6887, 6926, 6930, 6931, 6994, 6995, 6997, 7006, 7067, 7068, 7069, 7070, 7075, 7077, 7078, 7079,
7081, 7209, 7231, 7247, 7291, 7292, 7294, 7297, 7308, 7666, 7668, 7669, 7670, 7671, 7672, 7810, 7811, 7812,
7813, 7846, 7847, 7848, 7867, 7870, 7886, 7910, 7922, 7928, 7935, 7936, 7937, 7941, 7945, 7964, 8047, 8070,
8150, 8153, 8165, 8170, 8173, 8175, 8176, 8187, 8189, 8191, 8193, 8197, 8198, 8203, 8204, 8211, 8214, 8244,
8391, 8392, 8393, 8394, 8396, 8483, 8523, 8564, 8594, 8663, 8687, 8831, 8836, 8973, 9240, 9248, 9259, 9306,
9308, 9362, 9371, 10005, 10008, 10441, 10445, 10538, 10539, 10540, 10541, 10559, 10560, 10561, 10575, 10593,
10597, 10649, 10789, 11000, 11018, 11020, 11040, 11103, 11128, 11129, 11136, 11172, 11173, 11174, 11184, 11185,
11186, 11188, 11242, 11286, 11312, 11315, 11316, 11318, 11325, 11404, 11462, 11463, 11503, 11512, 11513, 11514,
11515, 11516, 11522, 11590, 11754, 11843, 11844, 12230, 12235, 12242, 12289, 12292, 12345, 12359, 12360, 12363,
12417, 12422, 12558, 12607, 12638, 12644, 12655, 12663, 12721, 12724, 12731, 12735, 12753, 12775, 12800, 12812,
12815, 12840, 12841, 12842, 12843, 12844, 12871, 12906, 12907, 12938, 13180, 13186, 13187, 13188, 13189, 13190,
13191, 13192, 13193, 13194, 13195, 13196, 13197, 13320, 13347, 13351, 13356, 13448, 13450, 13451, 13471, 13585,
13624, 13724, 13755, 13761, 13864, 14046, 14047, 14048, 14256, 14341, 14342, 14344, 14529, 14544, 14610, 14619,
14628, 14644, 14645, 14872, 15042, 15043, 15044, 15407, 15416, 15564, 15788, 15826, 15877, 15882, 15883, 15885,
15994, 15997, 15998, 16115, 16203, 16209, 16210, 16262, 16282, 16283, 16306, 16307, 16309, 16310, 16311, 16408,
16663, 16666, 16667, 16668, 16669, 16670, 16671, 16672, 16673, 16674, 16675, 16676, 16677, 16678, 16679, 16680,
16681, 16682, 16683, 16684, 16685, 16686, 16687, 16688, 16689, 16690, 16691, 16692, 16693, 16694, 16695, 16696,
16697, 16698, 16699, 16700, 16701, 16702, 16703, 16704, 16705, 16706, 16707, 16708, 16709, 16710, 16711, 16712,
16713, 16714, 16715, 16716, 16717, 16718, 16719, 16720, 16721, 16722, 16723, 16724, 16725, 16726, 16727, 16728,
16729, 16730, 16731, 16732, 16733, 16734, 16735, 16736, 16737, 16746, 16762, 16782, 16885, 16991, 17114, 17197,
17306, 17346, 17422, 17423, 17522, 17542, 17662, 17693, 17696, 17735, 17756, 18240, 18250, 18335, 18336, 18426,
18706, 18746, 18752, 18753, 18775, 18792, 18880, 18904, 18947, 18956, 18958, 19016, 19338, 19716, 19717, 19718,
19719, 19720, 19721, 19722, 19723, 19724, 19803, 19805, 19806, 19933, 20256, 20404, 20452, 20558, 20559, 20560,
20606, 20607, 20608, 20725, 20737, 21100, 21155, 21211, 21315, 21377, 21436, 21438, 21545, 21928, 21984, 21986,
22046, 22047, 22048, 22049, 22050, 22051, 22052, 22056, 22115, 22226, 22227, 22228, 22229, 22381, 22892, 23250,
23567, 209748, 212792, 217268, 217270, 217281, 217609, 227687, 238463, 238501, 238503, 238507, 246770, 247884,
250065, 250773, 251522, 251961, 253152, 253341, 254432, 254553, 255007, 255658, 257685, 258735, 258771, 260237,
265357, 265750, 265751, 265821, 265837, 266428, 266888, 267079, 267086, 267104, 268518, 268573, 268582, 268810,
268811, 270308, 270309, 270310, 270311, 270896, 270897, 271777, 271778, 271779, 271828, 271892, 272925, 272977,
273050, 273845, 273883, 274041, 274044, 274045, 274046, 274047, 274162, 274411, 274463, 274483, 274795, 274895,
274964, 275019, 275022, 275706, 276064, 276066, 276067, 276070, 276099, 276893, 276894, 276916, 277112, 277507,
277973, 279469, 280502, 280679, 280680, 281052, 281241, 281242, 285808, 285868, 285872, 285873, 285949, 285951,
285952, 285953, 285960, 285962, 286104
```

They start a daily or weekly quest:

```
211813, 211814, 219962, 219966, 219967, 219968, 219969, 219970, 219971, 219972, 219973, 219974, 219975, 219976,
219977, 219978, 219979, 219980, 219981, 219982, 219999, 220000, 220001, 220002, 220003, 220004, 220005, 220006,
220007, 220008, 220009, 220010, 220011, 220012, 220013, 220014, 220015, 220016, 220017, 220018, 220019, 220020,
220021, 220022, 220023, 220024, 220025, 220026, 220027, 220028, 220029, 220030, 220031, 220032, 220033, 220034,
220035, 220036, 220037, 220038, 220039, 220040, 220041, 220042, 220043, 220044, 220045, 220046, 220047, 220048,
220049, 220050, 220051, 220052, 264011, 264012, 264013, 264014, 264015, 264016, 264017, 264018, 264019, 264020,
264021, 264022, 264023, 264024, 264025, 264026, 264027, 264028, 264029, 264030, 264031, 264032, 264033, 264034,
264035, 264036, 264037, 264038, 264039, 264040, 264041, 264042, 264043, 264044, 264045, 264046, 264047, 264048,
264049, 264050, 264051, 264052, 264053, 264054, 264055, 264056, 264057, 264058, 264059, 264060, 264061, 264062,
264063, 264064, 264065, 264066, 264067, 264068, 264069, 264070, 264071, 264072, 264073, 264074, 264075, 264076,
264077, 264078, 264079, 264080, 264081, 264082, 264083, 264084, 264085, 264086, 264087, 264088, 264089, 264090,
264091, 264092, 264093, 264094, 264095, 264096, 264097, 264098, 264099, 264100, 264101, 264102, 264103, 264104,
264105, 264106, 264107, 264108, 264109, 264110, 264111, 264112, 264113, 264114, 264115, 264116, 264117, 264118,
264119, 264120, 264121, 264122, 264123, 264124, 264125, 264126, 264127, 264128, 264129, 264130, 264131, 264132,
264133, 264134, 264135, 264136, 264137, 264138, 264139, 264140, 264141, 264142, 264143, 264144, 264145, 264146,
264147, 264148, 264149, 264150, 264151, 264152, 264153, 264154, 264155, 264156, 264157, 264158, 264159, 264160
```
