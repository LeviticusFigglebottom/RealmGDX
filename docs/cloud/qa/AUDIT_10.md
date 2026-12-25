# QA audit 10 (25 December 2026, first half): batch 9 as the owner will meet it tonight

Tenth session. Walked by keys on `claude/cloud-z-batch9` 87964393d (`claude/cloud-qa-b9`) and, from 12:15 UTC, afbf83d0a (`claude/cloud-qa-b9c`); each row says on which. Seed 1, the one New Journey offers, unless said. Linux, no GPU, three or four games at once: load times and slow frames here are this machine's and I say nothing of them. **0 script errors of the game in every run.**

**In one line: yes, he should have it tonight. His old journey opens whole, somebody sends him out now, and what waits there is the best hour I have met in the country. Two faults of the compass would have spoilt it, both are cured and walked; one false tale is left that everybody will meet on his second day (row 1c).**

## 1. What he meets, the worst first
| | What he meets | Where, when, how | Whose |
| --- | --- | --- | --- |
| ~~**1**~~ | **Cured on 06bec8679c, walked on seed 2.** **On the road the goal line turned to another village, and the compass with it.** The guided road's last word: "In Wiloven, south-west of here, they've barred their granary". He sets out; at 16:20, half way, the line says "Gwynestead is the nearest place from here, west by the road". Nobody has told him anything of Gwynestead. On seed 1 the calling village happens to be the nearest all the way, but there too the reason leaves the line 170 m from home | 87964393d, seed 2, Dark Age, from the barrow at 15:26; same code on afbf83d0a. `ValleyHamlets.free_goal`: beyond `HOME_M` it takes the nearest | MQ, before tonight if it can be |
| ~~**1b**~~ | ~~The compass to a person in a village leads home to the market cross~~ **Cured** (found 11:59, cured on the head by 12:08). Fenothas, 18:15: "Morel has hung up the saw", needle to (0, 0, 0). On 87964393d 461 of 630 people out of doors were looked for in the wrong place, on afbf83d0a none at the market | `pt11/test_q11_person_compass.gd` | MQ |
| **2** | **"Take a room at The Drover's Bed", says the door, and the card has no room.** Its last row is "Sit by the fire a while: One sleep a night, from dusk. Until then there is the bench", at 20:40 and at 00:54 alike. The bed is a ware, five kinds of it, behind "Buy: See what is for sale", between the stew and the mulled ale. My player sat on the bench five times in one night, then waited for the morning in the street | 87964393d, Draunbrook, E at the inn after dusk | X, W, interface: one row "A bed for the night" on the first page, as Marta has it |
| **3** | **He wakes on the shop's page.** The night in the private room (29 coppers) is one press and a cut; at 07:00 he reads "You buy a private room with a lock and a candle for 29 coppers" and the price list again. No word of the night, of the innkeeper, of the weather; the only sentence is "The dawn bell rings over **Belorgard**", a morning's walk away. At the Flagon he wakes "warm, dry and rested" | the same, 21:09 to 07:00 | X, N; the bell: whoever rings it asks which town he is in |
| **4** | **The village forgets him until the morning, and stays a stranger to him after it.** He finds the poisoned rye, has it burnt before the whole village at four; at 18:35 Ruairidh, whose own child saw ghosts from that bread, says "They pay better for grain in Ithenholt". The next morning it is there, and good: "It's thin soup here till spring. But I know what's in it, and I know who told me." But every card says "They think of you: as a stranger", Petra's too, and "A dram for the stranger" | afbf83d0a, Draunbrook, day 2 16:03, day 3 08:20 | MQ, W: the evening of the same day, and one step of regard |
| **1c** | **Every border he walks over is told him as a conquest.** The first person he greets in Fenothas: "The Republic of Ashunbrook holds this town now, and brings its laws. From today: the Honour-Price ... From today: the Widow's Share ... The Sealed Wand is struck out. The Crown's Greenwood is struck out. The Guild Charter is struck out." Wiloven and Gwynestead the same, and home again the same; as a tiding, from people's mouths, and on a notice board. Nothing was conquered: `RealmLawBook.check` compares the realm of the town he stands in with that of an hour ago, and he has only gone elsewhere | Seed 1, Fenothas, day 2 18:08; seed 2, Wiloven 11:03, Gwynestead 15:04; `pt11/test_q11_law_on_the_road.gd` QL1, QL2 red on 06bec8679c | U (the laws), before tonight if it can be |
| **5** | **And edicts are read out.** "The Sealed Wand is struck out" he hears on one day from Ruairidh, Petra, Artal and Catriona. When a law does change, one of them a person, in their own words, and the rest on the board | 87964393d, Draunbrook, day 2 | X, U |
| **6** | **The guided road can end in the cells.** After the bout Ser Aldric stays where it ended, which may be straight before the straw man. A shot or a spell then strikes him; the third is "Watch! To the yard!", assault, 120 coppers, and a newcomer has 95. Two warnings come first, and whoever steps aside is through at the first try, so a person will mostly get by | 87964393d, the yard, day 2 at 09:55 | SK, MQ: he goes back to his post after a bout, or a stray counts for nothing while his lesson is open |
| **7** | **The key takes the trade before the woman.** The compass leads to Petra, and E opens her brewery's card, three times running, until he stands a foot to the side and gets "Speak with Petra". On her own card she says "The granary? ... Petra has the key", and Sigurd at his counter: "Sigurd of Morormund at Sigurd and Daughters could tell you" | afbf83d0a, Draunbrook 12:50 to 13:03; day 3 at 08:06 | X, interface; MQ, W for the two sentences |
| **8** | **"From up here you can see far across the valley", said below the ground,** in the Mourning Court | afbf83d0a, 15:40 of day 1. `ValleyRumours._look_out` asks the ground's height under a dungeon's hiding place, and not whether he is in one | U |
| **9** | **One dungeon is worth twelve trading days.** One hold (five minutes of my bot's fighting, perhaps half an hour of a person's): 150 coppers become 654, and two named things with it | afbf83d0a, slot 2, against `w/TRADING_DAYS.md` (+41, +21, +2 a day) | W, DB |
| **10** | **Two worlds begin with the same story.** Seed 1 and seed 2 both send him first to "They've barred their granary", and next to "There's iron in the trees" | both runs | MQ: the seed picks among the villages near enough |

**Small:** "Sigurd and Daughters, 07:00 to 18:00. Shut now", at five to one, without a why (a day of rest?). "The ghoul keep this room." The village's first speaker says his whole piece when greeted and the same piece again, word for word, when asked about it. Three "Found:" at once at the first bend.

## 2. His old journey (made on 0e1889845, in the saddle by Beloias on day 2)
Opened on 87964393d **and on afbf83d0a**: holds, and nothing has moved. The place to 0.2 m, purse, health, the horse under him, the tavern he leases, every one of his things by its id, the four places round him, all marks of his map: the same. He rides on, saves, goes out to the title, Continue: the same again.
- **New for him:** nobody missing stands about: Bertha is gone from the Flagon's door, "Wynn of Evenwick, outside the Flagon. Bertha has not come home." stands on the goal line, with a mark. After Continue the place and the hour stand on the screen ("Beloias, Crisp Morning").
- **What jars:** nothing that I met. This is one journey of two days; worldgen's six kept journeys are the wider proof.

## 3. The new journey
**What sends him out now** (AUDIT_9: nothing did). A free start reads in its first line: "In Draunbrook, north-east of here, they've barred their granary, and nobody says why. Their notice hangs on the board." The guided road ends on the same words, down in the barrow.

**The barred granary, followed blind,** by goal line, compass and buttons alone (afbf83d0a): board 08:06, village 10:39, the man who will talk 11:18, "By the axe in the oak: a handcart went out there by night, twice", the turned earth 12:02 ("Two crows lie dead on top. A third is walking in a circle, very carefully, as if the ground might leave."), Petra 13:03 and a hard choice: burn the rye, or thirty coppers and your silence. Settled at 16:03. **Grade A-.** It has a reason to go, a thing to find, a person to be sorry for and a price; it is short; it needs no sword and leaves a mark. What it lacks is row 4.

**The people of the villages: from five sentences to more than I could wear out.** By a fault of my own driver I greeted the same seven people of Draunbrook 25 times in an hour and a half, one of them nine times, and did not hear one greeting twice (87964393d). "I owe a neighbour a hen. I've been walking the long way round for a week." "Diarmric at Diarmric's Stables is honest. I'd not say that of every door here."

**Dark Age (seed 2), the whole guided road:** Ser Aldric's last lesson is a javelin now, "Spells are a crime here", done at the first throw, no crime, no arrest; crag, Bramble, barrow by 13:20 of day 2, 0 errors.

## 4. A dungeon with a new front: the Mourning Court of Draunbrook (afbf83d0a)
Its mouth lies 6 m off the road, and the words at it are what a sign should be: "a haunted manor; a hold, two levels down: under the half hour; a fair match for you". The ballroom that is lit and full of dancers for one breath, three rings of stars to be turned by hand, the ghouls who hold a room, Lady Ismay ("do not look at it! Turn your face away"), and in the end the locket with the rubbed-out face. Cleared at the first try with 54 of 100 health, 12 of 14 rooms, 0 errors. **Grade A-.** The way out by keys is being walked.

## 5. The five worst of AUDIT_9
| | Then | Now |
| --- | --- | --- |
| 1 | Nothing sends him out | **Gone,** at home and, since 06bec8679c, on the road |
| 2 | The missing woman stands outside the Flagon | **Gone.** She is asked after on the road, and waits nowhere, in old journeys and new |
| 2b | Dark Age's yard makes him a criminal | **Gone** |
| 3 | The town's talk is five sentences long | **Gone, and more than that** (section 3). In its place the edicts (rows 1c and 5) |
| 4 | A goal line that stops in the middle | **Gone:** none in all runs |
| 5 | On foot he is told that the horse labours | **Gone:** in all runs on foot, mud and rain among them, not once; "It holds your boots" now |

## 6. Not proved
A real card and Windows. The haunted room of an inn. The second village's matter to its end. The way home from the second dungeon. Seed 1's guided road on the head (running). Load times.
