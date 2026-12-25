# QA audit 9 (from 2026-12-25, 04:10 UTC): the owner's own build, `claude/pc-country-on` 0e1889845, as he meets it

Ninth session. Tree `claude/cloud-qa-own1` = 0e1889845 + QA's drivers (`game/tests/qa/pt10/`, new). Linux, no GPU, three games at once, so every load time here is this machine's. Seed 1 unless said. 0 script errors in every run so far.

**In one line: the country is worth going to, and nobody tells him that it is there.**

## 1. The worst first
| | What he meets | How to see it again | Whose |
| --- | --- | --- | --- |
| **1** | **Nothing sends him out.** The guided road ends at the barrow on the second day at 12:18 with "The valley is yours now, with all its roads and all its troubles". From then to the fourth morning, among 645 sentences read and heard, **two** name one of the three hamlets, both the price of a caravan's load. The goal line says "Find work in town: the notice board by the market cross, or ask at the Flagon", **and says it still when he stands in Evebrook, 600 m from home.** The board's notices are about Fenothas, Kelunbrook, Selomar, Belildor, Ashilwyn, Draidor: none of them a place he can walk to; Belabrook, Beloias and Evebrook have none | `pu_newcomer.gd -- seed=1 days=3` | MQ, Y, PC interface |
| **2** | **The missing woman stands outside the Flagon.** The first notice on the first board: "The Empty Chair ... missing: Bertha of Evimar. Last seen on the Selomar road." At the same hour the screen says "Bertha of Evimar is asking for you: outside the Flagon", and he talks to her there. Taken on, the goal line says "Find Bertha of Evimar, or learn the truth and bring it home". It is seed 1, the seed New Journey offers | same run, board at 07:15 on day 2 | U, MQ |
| **3** | **The town's talk is five sentences long, and the children say them too.** In Evebrook he spoke with some 20 people: nearly every greeting ends in one of "The old ones say Evebrook was settled for fish...", "Smoke over the south-west hills is Beloias...", "Folk here keep their doors shut...", "Carts from Belabrook...". A child of the village greets him with the price of luxury goods. Cause: `data/world/settlement_talk.json`, `count` [4, 8]: that is all a town gets, for everybody, without age or trade | `pu_hour.gd -- mins=25` | X, CT |
| **4** | **A goal line that stops in the middle of a sentence.** "What You Left Behind: Sallow Jack, the green. Sallow Jack wants sixty in coin, or a name, for a…"; six of six steps of the first story he is given after the guided road. Cause: `first_hour.json` `max_chars` 96, cut in `ValleyFirstHour.goal()`. The first sentence alone would fit | same as 1, from 13:14 | MQ, PC interface |
| **5** | **After every load a man on foot is told "She labours in it and will not give you her best."** On foot, and once while swimming. Cause: `valley_we_roads.gd` line 199 takes any `carrier` for a horse, and the hold of an arrival is a carrier too (a rowing boat as well). `ValleyMounts.is_mounted` is the question to ask | F5, F9 on a country road in the mud | WE |

## 2. The first hour out there
On foot from the square at nine in the morning, 25 minutes of real play, everything within 45 m of the road looked at and everybody spoken to.
- **Good, and I would go again for it:** the road west has a pedlar, a pilgrim, a carter, a patrol, each with a name, a goal and a word on the rain; the claimant's men by the river ("They want to take the seat of the Empire"); the school of stumps; the axe in the oak. From home to Evebrook (1.7 km) something new came every minute.
- **Bored: from Evebrook to Belabrook, after six in the evening.** 1.4 km of road in seven and a half minutes: one rabbit, then a crypt. Nobody on the road, nothing in the dark, no light to walk to.
- **He never had to draw his sword** in 25 minutes and 3.3 km.
- "From up here you can see far across the valley." four times in 40 minutes of the clock (AUDIT_8 section 4, no. 8: still there).

## 3. The hamlets (being played)
| | Belabrook | Beloias | Evebrook |
| --- | --- | --- | --- |
| Houses with a trade | 25 | 4 | being played |
| Sleep, eat, mend, sell, work | all, at 25 doors; the inn is open at all hours | tavern (from noon) and shop (07:00 to noon and after) | |
| Trouble | | "The cart that never came": a good one, and it leads to Evebrook | |

- **They are fuller than the home town, and they are doors.** Each trade is a card at a shut door; the cards' words are among the best in the game.
- **Beloias has nobody in its lanes at eight in the morning** (one scholar), nine people at one, two at seven.
- **Names and shares of one mould:** both Belabrook and Beloias drink at The Bent Nail. "Evebrook has more coin than sense, and they let you know it. Belabrook has more coin than sense..." stands on one card. Belabrook, a hamlet, has a court, a barracks, an arena, two temples and two bakeries. (W, CT)
- **He can lease The Bent Nail for 76 coppers at eight in the morning, before a barred door,** its keeper not there. (W)

## 4. Save, quit, Continue in the worst places
| Place | F5 and F9 | Title and Continue |
| --- | --- | --- |
| At a full gallop, W and Shift held | holds; the horse stands 8 m on, under him | holds |
| Swimming | holds | holds, he swims on |
| In a house of a hamlet (two houses) | holds | holds, same spot, on the floor |
| On a bridge, in the saddle | holds | holds |
| At a place half emptied (farmstead, crypt, woodcutters, charcoal burners) | holds: nothing given twice, the card as it was | running |
| In a fight out there | running | running |

Hands, purse, health, quest and every single thing by its id were compared each time: nothing doubled, nothing lost.
