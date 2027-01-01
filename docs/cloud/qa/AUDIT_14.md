# QA audit 14 (31 December 2026): the one next build, BEFORE its repairs

Tree: Z's `claude/cloud-z-p4` 9581ef603f, all drivers on `claude/cloud-qa-p4`; the save test also on c6df9057ba (`claude/cloud-qa-p4b`). Linux, no window, seed 1 unless said; pictures from a software renderer (**llvmpipe, NOT GPU-verified**: words and places only, never colour or speed). HARNESS marks what my driver did and a player cannot.

## 1. What he has learnt, owns and owes, over the program's end
`pt15/qa_keep.gd`, three programs one after the other: seed 1, own horse, a notice taken, 11 loads of timber, the licence to cast bought at the board, two schools and two shapes (HARNESS: given), three spells written; saved in the saddle by Fenothas; the program ends; Continue; saved; title; Continue.
| Sha | Answer |
| --- | --- |
| 9581ef603f (before SK's cure) | **the magic is gone** after the first Continue: schools, shapes, licence. All else is there. The control for the next row |
| c6df9057ba (with SK's cure) | **nothing is lost:** schools, shapes, licence, spells, goods, quests, map, purse, place, horse; the same after the second Continue. Only the clock and one passer-by differ |
**The save that 9581ef603f had emptied, opened with the cure:** schools and shapes are back, the licence is not, and nothing told him so. Written to SK 22:05, cured 22:20 (45ad2aef66), **played on fec2cf88d0: right.** 14 s after Continue, in the saddle by Fenothas, one card says what he knows again, what is gone if he had it, and that an older save is read whole.
**Not shown there:** a cast after it (my hero had no staff; SK's own test casts), a debt or a bounty (I made none). The game's errors: none.

**A journey of the owner's build** (e7710a3ffb, `claude/cloud-qa-r29b`; seed 1, his horse, places used, a notice taken) opened on fec2cf88d0, played ten minutes with nine F5 and F9, up and down the horse, all pages, saved, title, Continue: only the clock and how many people stand about differ. No error.

## 2. The Lamplit Howe by a mortal player
DB's play tool on 9581ef603f, `--place=bearers_fire --tier=1`, no health given back.
- **World 1: whole, in a fair fight, no fall.** 1560 m by the road from Marta's rumour, three riddles of three, the king beaten, 51 of 100 health left after it, one bandage, out by the bearers' ropes, up at the mouth. 4.7 minutes below. He guards and strikes in the openings.
- **World 2: the king is not met** ("28 m off"); DB's own find, cured in dff64b97ca, which is not in this sha. To be played again when it is.
- Not judged: the waking after a fall there (nobody fell); how it looks.

## 3. The newcomer: every place where he had to know something nobody had told him
`pt15/qa_first2h.gd`, guided, he does what the goal line says and goes where the compass points; seed 1 (20 minutes of play, 2 days) and seed 2 (63 minutes, 5 days, 1055 different sentences, no error of the game). Minutes are of walking and doing. **The lanes' repairs of this round are not in it: this is the BEFORE.**

| | What he meets | Where | Whose |
| --- | --- | --- | --- |
| **1** | **Nobody tells him how to get well.** He comes off the crag with 17 of 100 health. The goal line sends him to the barrow, then to three villages; from 10:51 to 23:20 nothing my driver wrote down of goal line, notices, cards and talks names health, a bandage, food or a bed as the cure (the character page does say "badly hurt" to who opens it). He came home with 7. The bed made him whole: he learnt it by chance. In seed 2, where he was hardly hurt, not one of the 1055 sentences says it either | seed 1, day 2 | QUESTS (one line of Maud's or Torwald's after the crag), INTERFACE (a hint the first time he is badly hurt) |
| **2** | **He burns the poisoned grain and then sells it, in one talk.** Plotia tells the whole street aloud what it is, there is shouting, she asks "Would you take the other end?", and the first row below is "Sell the rest, a long way from here. I never saw it. (30 coppers)". He is paid, and the matter is closed as sold. By reading, `HamletBook.ways` leaves out only the way whose work is in hand; so wherever a way has work (seven times in that file) | seed 2, Draarwyn, day 2, 16:52 | MQ: while his work waits, the other ways are shut, or there is one row that takes his word back |
| **3** | **"Draarwyn has work for willing hands: ask at The Three Barrels."** He asks: the house has dice, arm-wrestling, a song, the till; the keeper talks of the weather and the dead. No row is about work, and the goal line stays | seed 2, day 2, 17:00 | MQ, N (`free_goal.gd` `_ask` picks a tavern by its kind and does not look whether it has any work) |
| **4** | **The guided road's steps do not cause one another.** Marta wants "a measure of grain for my ovens"; he buys it and the task is done at the stall: "Marta waves the change away", though she is not there and never gets it (it is still in his pack two days later). In the same breath, and above it, "Ser Aldric lends you what you lack for the lesson": nobody has spoken of a lesson | both seeds, day 2, 08:25 | QUESTS (in work) |
| **5** | **The horse is given for asking.** "Buy Bramble, 150 coppers" is shut (he has 135). "Ask Maud how a stranger might earn her: Maud may have work that would pay for her": he presses it, and the mare is his, no word why. The reason is written and is not shown ("The crag-rats had two of my colts... You put them in the dirt.") | both seeds | QUESTS |
| **6** | **The barrow is taken from him on its first step.** Eight steps lead to Hollowbone. The moment he is in, he reads "The Road In is behind you ... Ask about Ithenholt, south of here", a village a mile off, while he stands on the stair. Only on coming out does he read that Orrin lies at the end of it, "if you dare" | both seeds | QUESTS |
| **7** | **The row he came for is not the first.** His goal sends him to Morag with word of the dead carter. Row 1 is "Ask about the saw that hangs still", another matter; "He won't come. I found him." is row 2 | seed 1, Fenothas, day 3 | MQ |
| **8** | **A notice comes back a quarter of an hour of the clock later:** "You go down into Hollowbone Barrow", while he stands outside on the hill (seed 1: 11:43 and 12:00; seed 2 the same). And in Belorgard "You take a room for the night and sleep" again at 07:10, in the street | both seeds, after the journal and the map were open | INTERFACE (what a page pushed aside should not come back when it is no longer true) |
| **9** | **Marta's first talk: 22 rows.** First "What do they say of Godric of Halormar?", a man he has never heard of; second "What is it?"; (Charm), (Bribe), (Threaten) bare; a book of 14 coppers. In the villages 10 to 12 rows | both seeds | PEOPLE (`prod-people-p4-menu`, in work: to be counted again) |

| **10** | **In the Flagon the compass points him out again.** The card says "Speak with Marta at the bar"; the flag stands on the door he has just come in by, and so it stays for the bed at night (`hall_evening.jpg`, second picture; the bar is behind him) | both seeds, 1st evening | INTERFACE, QUESTS |
| **11** | **Half of what the road tells him is the weather:** of 86 notices after the first five minutes 41 are rain, fog, mud and wind; "Swallows hunt low over the grass. Rain soon." four times | seed 2, minutes 5 to 28 | N, X: say it once a day, or when it changes what he does |

**Right as it is:** the arrival's card names its keys and reads well. The villages' matters lead by cause from one person to the next: the cart, the mule wet to the belly, the man by the way, the bill, Rhona; the letter answered with forty loads of stone. He was never lost there. The yard teaches one thing at a time.
**Quiet:** 133 s (seed 1); 280, 136, 190, 258, 96 and 125 s (seed 2) without a new word, all on the way between a village and home, on foot though he has a horse.
**After 45 minutes he owns what he began with** (seed 2): the same sword, shield and mail, 191 coppers of 150. AUDIT_11 said the same.
**Not known:** in Yrorwick, seed 2, day 4, he stood by Tucilia's flag twice at noon and no word came up for her, and the goal stayed on her till he left at eight. Perhaps my driver, perhaps she walks and cannot be spoken to; not looked into.
**Withdrawn before it was written:** "practising with Ser Aldric ends in an arrest". It does, but only without a window: `set_duelist_present` gives `want and visuals_built`, so a headless game shows the Aldric of the day beside the Aldric of the bout, and the blows meet him. No player meets it. **For T and the runners:** any headless suite that fights in the yard can earn a false "Assault"; `return want` would end it (PEOPLE or WEAPONS to judge).

## 4. The same with a mouse, in a window (`pt15/qa_mouse.gd`; every press a real mouse event at the place where the thing is drawn)
Pictures in `qa/look14/`.
- **Title, New Journey, Begin; journal, map, character and their "Close": whole by the mouse.** The pointer is free on them.
- **Both stalls tried (Vela's, Dain's): the pointer is caught, 9 of 9 presses impossible,** "Leave" too. Only a key gets him out. T and INTERFACE have found and cured the cause; to be tried again on their join.
- **The trade page as he sees it** (`10_talk.jpg`, `21_trade.jpg`): a column of buttons with prices, no ware is pictured; the first three are raw goods by the measure, and the knife, bread and bow he could use are behind the sixth, "Look over the wares", which is half below the edge. The table above is cut through the middle of its third line ("The Guild..."). "Vela is busy with another customer" stands there while she looks at him.
- **The journal** (`06_journal.jpg`): its last button, "Set the guided road aside", stands on five lines and is cut off by the page's edge, and so are the two beside it (1600x900).
- **The map** (`07_map.jpg`): the name "The Sunken Flagon" lies on another house, south of the road, with a thin line to the true one beside the quest's flag. Who reads the name goes to the wrong house.
- **The shield on his back** (`27_stands_side.jpg`): its upper edge lies on, its point stands off by about a hand and a half.
- **The arrival's question and a talk: whole by the mouse** (c6df9057ba); "Farewell" is the last of 16 rows, so he has to scroll to it before he can leave without a key.
- **The bed's page at the bar: the pointer is caught,** as at the stalls.
- **The lens indoors, six ways round in the full hall** (`hall_evening.jpg`): the hero whole each time, never half a body; who stands before the lens is thinned out. The hall itself is the best picture of this round.

## 5. A lord's hall
The Black Physician (world 1, set down in his hall, no health given): 34 s, two phases read well, he lost 12 health. Loot, save and F9 in the hall right. **Easy for a new hero.** On fec2cf88d0 the Grey Lady falls in 13 s, the Forge-Thrall in 16, the Coiled Voice in 27, each telling five things in that time (the table is in INBOX_DB). Words of the workshop: "Steel Arming Sword (Slew Physician Ibb Tansley the Black Physician at the Unhallowed Gall of Ithenholt, yr 100) is spoken of as a masterpiece"; and in the middle of the fight "Delia of Osiagard is asking for you: outside the Flagon." (DB, INTERFACE)

## 6. The villages again, with MQ's cures (bba91febd6; worlds 2 and 3, 37 minutes each, no error)
| Point of section 3 | Now |
| --- | --- |
| 2, burnt and sold | **cured:** after "Would you take the other end?" only "Ask about something else" and "Farewell"; he carries the four sacks, and each has its sentence |
| goal lines | **better:** who, where and by what hour stand in them: "Draarwyn: ask Plotia what lies under the turf, before six in the evening." One stumbles: "see where the handcart went **by night, day or night**" |
| 3, work for willing hands | **better:** the line now reads "Cedric of Wilengard is looking for help: at Cedric's Alehouse, here in Keluthas", and the house's card has a row for it (my driver did not press it) |
| 7, the row he came for | not met again |

**The lead's five questions, at 13 goals of the villages, as the screen gives it:**
| What | For whom | Why | How big | By when |
| --- | --- | --- | --- | --- |
| **yes,** in the goal line | **no:** the journal says "Local Word" | **no:** the journal's page says "Something is wrong in Draarwyn." at the first step and still at the last, when he knows of the black rye, the cart and the forty sacks | **no** | **half:** the hour stands in the line; the journal has "16d (CALM)" and "calm, 16 days left", and nothing says what happens then |

Before he has gone there the goal line ("Keluthas: there's iron in the trees there, and it didn't grow") has no page in the journal at all: "Things Owed, 0 open".

**A builder's mark on the screen:** in the journal, at Ser Aldric's yard: "Spar with him ({interact}) and the straw men will wait their turn." The card beside it fills the key in, the journal does not (`orientation.json`, the "blade", "bow" and "staff" lines). QUESTS, INTERFACE.

**Two worlds, one story.** The first two days of worlds 2 and 3 are the same: the barred granary, then the saw that hangs, sentence for sentence with other names. It is no chance: `matter_of_trade` has one matter for each of seven trades, so every grain village of every world has the black rye. Within one journey nobody notices; whoever begins a second one, or tells a friend, does at once. A second matter for the commonest trades (grain, timber) would be worth more than an eighth trade. MQ.

## 7. The mouse at a stall, after INTERFACE's and T's work (fc170bc268, in a window)
**Cured.** At Vela's and Dain's: the pointer is free, grain bought for 8 and sold for 6, haggled, "Leave" pressed, the pointer caught again and he walks; no key after the one that opened the stall. The arrival's question by a click: right.
**Unchanged** (`stall_after.jpg`): the table cut through its third line, no ware pictured, "Look over the wares" below the edge, "is busy with another customer" while she waves at him. And in the haggling "One more word is all you will get" stands there again after that one word.
