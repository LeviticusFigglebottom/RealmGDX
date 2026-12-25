# QA audit 9 (from 2026-12-25, 04:10 UTC): the owner's own build, `claude/pc-country-on` 0e1889845, as he meets it

Ninth session. Tree `claude/cloud-qa-own1` = 0e1889845 + QA's drivers (`game/tests/qa/pt10/`, new). Linux, no GPU, three games at once, so every load time here is this machine's. Seed 1 unless said. 0 script errors in every run so far.

**In one line: the country is worth going to, and nobody tells him that it is there.**

## 1. The worst first
| | What he meets | How to see it again | Whose |
| --- | --- | --- | --- |
| **1** | **Nothing sends him out.** The guided road ends at the barrow on the second day at 12:18 with "The valley is yours now, with all its roads and all its troubles". From then to the fourth morning, among 645 sentences read and heard, **two** name one of the three hamlets, both the price of a caravan's load. The goal line says "Find work in town: the notice board by the market cross, or ask at the Flagon", **and says it still when he stands in Evebrook, 600 m from home.** The board's notices are about Fenothas, Kelunbrook, Selomar, Belildor, Ashilwyn, Draidor: none of them a place he can walk to; Belabrook, Beloias and Evebrook have none | `pu_newcomer.gd -- seed=1 days=3` | MQ, Y, PC interface |
| | **The people do not send him either, in three worlds of three.** Each newcomer asked everybody for rumours for three days; each rumour puts a mark on his map. Dark Age, 9 marks: the farthest **219 m** from the market cross. Free Cities, 8 marks: the farthest **305 m**. Windmill, plague pit, wolf den, toll bridge: all the old valley. One notice in the three worlds is about the country ("Voices at the Standing Stones", Free Cities, 670 m off), and others had settled it by the third morning. **In the hamlets themselves it works:** "old things lie in the ruined tower for the taking. A short walk south-east", with its mark. The home town only has to know the same places | `[pin]` lines of the same driver, seeds 2 and 3 | Y, X |
| **2** | **The missing woman stands outside the Flagon.** The first notice on the first board: "The Empty Chair ... missing: Bertha of Evimar. Last seen on the Selomar road." At the same hour the screen says "Bertha of Evimar is asking for you: outside the Flagon", and he talks to her there. Taken on, the goal line says "Find Bertha of Evimar, or learn the truth and bring it home". It is seed 1, the seed New Journey offers | same run, board at 07:15 on day 2 | U, MQ |
| **2b** | **In Dark Age the guided road makes him a criminal.** Ser Aldric's last lesson: "Take up a staff (Q) and cast at a straw man (G)". He does; Aldric himself cries "Keep off! That's forbidden work! Watch, here!", and in the same breath "Useful. Terrifying, but useful." Sergeant Pike follows him to the crag, shouts "MURDER!" as he fells the three outlaws the road sent him for, and arrests him there. **Every seed of Dark Age;** no other world. Cause: the preset sets `magic.legality` to feared, and `MagicLaw.on_cast` lets the yard excuse a missing licence only. **Red test, two seconds:** `pt10/test_q10_yard_spell.gd` YS1 (YS2, YS3 controls green); red on batch 8 as well. Either the lesson is another one there, or the yard excuses what Aldric orders | seed 2, `preset=dark_age` | SK, MQ, PR |
| **3** | **The town's talk is five sentences long, and the children say them too.** In Evebrook he spoke with some 20 people: nearly every greeting ends in one of "The old ones say Evebrook was settled for fish...", "Smoke over the south-west hills is Beloias...", "Folk here keep their doors shut...", "Carts from Belabrook...". A child of the village greets him with the price of luxury goods. Cause: `data/world/settlement_talk.json`, `count` [4, 8]: that is all a town gets, for everybody, without age or trade | `pu_hour.gd -- mins=25` | X, CT |
| **4** | **A goal line that stops in the middle of a sentence.** "What You Left Behind: Sallow Jack, the green. Sallow Jack wants sixty in coin, or a name, for a…"; six of six steps of the first story he is given after the guided road. Cause: `first_hour.json` `max_chars` 96, cut in `ValleyFirstHour.goal()`. The first sentence alone would fit | same as 1, from 13:14 | MQ, PC interface |
| **5** | **After every load a man on foot is told "She labours in it and will not give you her best."** On foot, and once while swimming. Cause: `valley_we_roads.gd` line 199 takes any `carrier` for a horse, and the hold of an arrival is a carrier too (a rowing boat as well). `ValleyMounts.is_mounted` is the question to ask | F5, F9 on a country road in the mud | WE |

## 2. The first hour out there
On foot from the square at nine in the morning, 25 minutes of real play, everything within 45 m of the road looked at and everybody spoken to.
- **Good, and I would go again for it:** the road west has a pedlar, a pilgrim, a carter, a patrol, each with a name, a goal and a word on the rain; the claimant's men by the river ("They want to take the seat of the Empire"); the school of stumps; the axe in the oak. From home to Evebrook (1.7 km) something new came every minute.
- **Bored: from Evebrook to Belabrook, after six in the evening.** 1.4 km of road in seven and a half minutes: one rabbit, then a crypt. Nobody on the road, nothing in the dark, no light to walk to.
- **He never had to draw his sword,** neither in this hour (3.8 km, into the night) nor in the second world (seed 2, 4.0 km, 20 minutes, three towns, into the night). Nothing hostile came within 18 m of him. The highwaymen are written and good (section 4 has them); on 7.8 km of road none stood there.
- **The first 300 m are the same in both worlds:** a pedlar at (-141, 37), then the claimant's party at (-150, 39) with the same sentence ("... sits among the claimant's party. They want to take the seat of ..."), a second pedlar at (-167, 43), then a hut at (-202, 59), a witch in one and a hermit in the other. Whoever begins a second journey walks out into the first.
- One name for two people a minute apart: the pedlar Dunna Yarrow, and then the carter Dunna Yarrow (seed 2). "They have **0% of what they need** to rise", says the quiet man by the well. (U)
- "From up here you can see far across the valley." four times in 40 minutes of the clock (AUDIT_8 section 4, no. 8: still there).

**Small, seen on the way:**
- After a road fight he is told **"Not one of the crag bandits."**: an inner error of `ValleyDeeds.bandit_slain`, which `ValleyDeedsPresenter._done` prints as a notice for every man who is none of the three on the crag. (U, X)
- Tidings: "The tools & weapons caravan from Ashothas reached Ashothas, on time" (Dark Age, seed 2). (W)
- "They come to Elorthas, **730 m away**, with what they could carry." A traveller counts in hours, not in metres. (U)

## 3. The hamlets, by the hour
Every door tried at 8, 13, 19 and 23, and every word the ground gives.
| | Belabrook | Evebrook | Beloias |
| --- | --- | --- | --- |
| Buildings, houses with a trade | 71, 25 | 121, 35 | 13, 4 |
| People out at 8, 13, 19, 23 | 21, 28, 29, 0 | 28, 29, 28, 17 | 1, 7, 2, 0 |
| **Sleep** | The Crossed Keys, any hour; a room, or the haunted one for 5 | The Drover's Bed | no inn, and it is told so; a bench at the tavern |
| **Eat** | bakeries, tavern from noon, inn | alehouse, inn | shop, tavern |
| **Sell and mend** | market hall, smith, bowyer, pawnbroker | smith, tailor, market hall | the shop; loom, still, wheel and forge in one house |
| **Work** | 4 to 10 coppers an hour at a dozen doors; a guild commission for 35 | the same | 6 for an hour's sacks; the harvest |
| **Ask** | "About Belabrook": what it is known for, what it lacks, where to go for it | the same | the same |
| **Trouble** | something at Thora's Sundries, from noon; not read | "The bitter water": a well gone bad and an old woman to be blamed for it | "The cart that never came", which leads to Evebrook |

**Grade: B+ for what one can do there, C for what one sees of it.** They have more to do than the home town, and the words on the cards are among the best in the game. What is only a view: the doing. Each trade is a card at a door.
The worst first:
1. **They trade at midnight with nobody there.** At 23:04 and 23:58 every stall of Belabrook he tried (six) answers "Trade with Humard Goodenough", buys and sells, and not one soul stands in the square. Cause: `SettlementServices.open_stall_card` asks neither the hour nor whether the keeper is there; the houses with doors do. (worldgen, W)
2. **"The door is barred", and yet:** he leases The Bent Nail for 76 coppers at eight in the morning, drinks at a wake in Aud's Alehouse four hours before it opens, and stamps himself a licence in the shut council chamber "while the clerk's at lunch". (W)
3. **Hamlet is the wrong word.** Belabrook has a court, a barracks, an arena, two temples, two bakeries, a pawnbroker and a council chamber; Evebrook a gaol, an academy, a library and a hospital. Belorgard, the capital of his life, has fewer. Either the board and the people speak of them as the towns they are, or they lose half. (W, worldgen, CT)
4. **Of one mould:** both Belabrook and Beloias drink at The Bent Nail. On one card of Beloias: "Evebrook has more coin than sense, and they let you know it. Belabrook has more coin than sense..." (W, CT)
5. **The key takes the trade before the man.** Two of the first four he walked up to in Belabrook opened a shop's card instead of a talk, for they stood at their door. (X)
6. **Evebrook does not go to bed:** 17 people in the lanes at eleven, elders and a farmer among them, where Belabrook has none. (worldgen)

## 4. Save, quit, Continue in the worst places
| Place | F5 and F9 | Title and Continue |
| --- | --- | --- |
| At a full gallop, W and Shift held | holds; the horse stands 8 m on, under him | holds |
| Swimming | holds | holds, he swims on |
| In a house of a hamlet (two houses) | holds | holds, same spot, on the floor |
| On a bridge, in the saddle | holds | holds |
| At a place half emptied (farmstead, crypt, woodcutters, charcoal burners, tower, hanging tree) | holds: nothing given twice, the card as it was | holds |
| In the middle of a fight with two highwaymen | holds: both stand again with the wounds they had | holds, and it can be fought to its end |

**All seven hold.** The only fault is a word (section 1, no. 5).

Hands, purse, health, quest and every single thing by its id were compared each time: nothing doubled, nothing lost.

## 5. His journey in batch 8 (`claude/cloud-z-batch8` 1c814e3ba)
A journey made on 0e1889845 for this: a notice taken, three places used, a tavern leased, Bramble under him on the road by Beloias; then the folder opened in batch 8. **It opens whole:** place, hour, purse, health, quest, horse, lease and every thing by its id; it saves there and opens again. (The control, opened again in his own build: nothing changed.)
- **The places move under it**, as Z has measured: of the four within 260 m the hanging tree and the axe in the oak are gone, the school of stumps stands 13 m off. **His map keeps the old marks:** "The hanging tree" and "The axe in the oak" now lead to empty grass. So worldgen's cure must hold the places or move the marks with them.
- The missing Bertha is still there, twice: "Wynn of Evenwick, outside the Flagon. Bertha has not come home." and "Bertha of Evimar is asking for you: outside the Flagon." stand on the screen together. Both wait at one door.

## 6. Batch 8 by day: a new journey in it, seed 1, `claude/cloud-z-batch8` 1c814e3ba
Row 2 stays **B-**, row 3's bodies **B+ to A-**. Pictures `look9/b8_places.jpg` (software renderer, NOT GPU-verified: the glaring grass is the renderer's).

**The ride, alone on the machine:** 4.8 km to three hamlets and home, 15:12 to 03:24. 0 script errors, never held, no unseen wall, health 100, 22 parties met.
| | ec5216f17 | **batch 8** |
| --- | --- | --- |
| frames over 100 ms | 18, the worst 0.6 s | **76, the worst 2.3 s** at (140, -10), coming home at three in the night; then 1.4 s at (-300, 59) |
| stops with nothing before him | 2 | 3: by the stable (7, 20) again, in Fenothas (-531, 233), at the junction (-383, 61) again |
| the horse over the round | 5.3 m/s | 5.2 m/s; a running man makes 5.0 |

**The long frames are places, not chance.** The night ride met them at the same metres: (134, -10) 2.3 s, (-300, 59) 2.0 s, (-380, 386) 0.8 s, by day 2.3, 1.4 and 0.6. All three lie on the way in or out of a settlement's or Belorgard's ground. (perf) The stops too: (8, 20), (-531, 233) and (-383, 61), by day and by night. (motion, worldgen)

**By night,** 21:00 to the morning, one ride: health 100, five wolves and never a bite, but the night speaks now: "Between the trunks, eyes. They go when you go and stand when you stand." "The wolves stop short of the lamps." That is a great step from AUDIT_8's silent night. "From up here you can see far across the valley", nine times in one night, spoils it, in the dark and the fog. (U)

**The places, all 32 kinds of this country walked up to and used:** 0 errors.
- **Cured since AUDIT_8:** a rider is told what he passes ("Rein in at the hanging tree"); the bell field, the needle bridge and the basket shop have their words; **the blessings differ:** ten effects where there was one ("rest out here mends you half as much again", "keepers ask you a little less today", "your breath comes back faster, and your horse's"); the giant's grave, the body in the bog and the oracle's cave have bodies of their own, and good ones.
- **The farmstead: I was wrong, three audits long.** It has its house and byre, timber-framed, with smoke and a fence. They stand some 30 m from the spot where its words come (its gateway on the lane), and my pictures looked from that spot the other way. Withdrawn, here and in AUDIT_8, sections 4, 11 and 12. What may be left: whoever reads "Call at the farmstead" does so 30 m from its door.
- **Doubts looked into and withdrawn:** from four sides the forty boots stand in the mud with their marigolds, the axe is in its oak, the hanging tree has its words and can be walked up to. Who comes to the axe from the wrong side sees an oak: the words could wait for the right one.
- **Not seen:** the bridge of roots between the two stone needles. It hangs above my pictures' upper edge; I say nothing of it.

## 7. Not proved
A real card and Windows: every frame time and load time here is a machine without a GPU, and 0e1889845's own evenings had two or three games beside them. Load times on the owner's PC. Three of the six worlds (Shattered Provinces, Frontier Colonies, The Wide Country) on this build. Belabrook's trouble at Thora's Sundries. The dungeons' mouths. PR's cure of the yard (326a45fde) waits for batch 9.
