# ROWS 3: SP's rows by keys, and what the repairs changed

QA, the fourth session, from 2026-12-23 10:05 UTC. **Trees:** `cloud-z-next3` ae3aa30aa, and `cloud-z-next4` 69fef55be (the drawn-in plays: b6b63abb0) where it says **next4** (X's life and MQ's "drawn in" inside). Country off, seed 11 unless said. Drivers: `claude/cloud-qa-rows`, `claude/cloud-qa-next4`. Headless Linux: nothing here is about looks, sound or frame rate. HARNESS marks what was put in the player's hands.
Dungeons and bosses: `ROWS_4.md`. The second setting, a mod, The Crown, a league and a plot: `ROWS_5.md`.

## The worst things met so far
| # | What a player meets | Evidence | Lane |
| --- | --- | --- | --- |
| 1 | **In the saddle wolves cannot hurt him.** On foot, the same spot and the same three wolves: dead in 27 s, 11 blows. In the saddle, 30 s standing and 30 s at a walk: they go for him all the time (wind-ups and blows counted), as near as 0.9 m, and **not one lands**. In a fight of two minutes: 100 health from beginning to end. Outlaws do reach him (7 blows in 30 s, 2 health left) | `pt_saddlehurt.gd`, `pt_saddle2.gd`, 1 run each | weapons, creatures |
| 2 | **A burnt granary stays burnt for the prices.** Grain 3 coppers before, 48 after (the ceiling), and still 48 on the eighth morning, though he had paid for it in the lock-up | `qa_play_fence.gd`, `qa_play_jail.gd` | N, W |
| 3 | **People do not know their own trade.** Mastersmith Orin Hartley: "Tanner. It's honest work" on day one, "I'm the best joiner in Belorgard" on day two. Marta of the Flagon: a merchant, then "the best chandler in Brackenford", then a trader (next4) | `qa_play_drawnin.gd`, seed 1 | X, CT |

## SP's rows
| Row | Answer | Tree | |
| --- | --- | --- | --- |
| **V72** a fight each by Flame, Tide, Storm | **yes** | next4 | A wolf each, from 12 m, two or three bolts, his staff lent by HARNESS; by G and by the left button. **But a newcomer cannot get at Tide and Storm by the keys he is told of:** 6 says "Nothing on 6. Put something there from your pack"; Tab opens the photo mode; the pack has the spells as pictures without a word ("press its number while you look at it" stands only in the hint). Done so, they lie on 6 and 7 and work (T, SK) |
| **V71** three outlaws with the bow alone | **no** | next4 | 2 runs. Five arrows in the first man (24 each, he has 130 health) and he still stands; he is on the archer after three. Mine is no master, but he hit 10 of 15 (weapons: weigh it) |
| **V84** Bramble through the river | **half** | next4 | In by keys, and out of the water after 9 s in one place and 83 s and fourteen headings in the other, each time on the side he came from. The other bank was not reached. The third try did not get in |
| **A16** river, jump, wolf, a night in the stable | **three of four** | next3, next4 | Jump: yes. Stable: "I'll rub her down and see she's fed"; at night from the loft, "We're shut, whoever you are. Bramble's asleep, and so was I." River: as above. Wolf: no danger to a rider, 1 in the table above |
| **V69** the war saddle and one mounted fight won | **no** | next3 | Bought, mounted, struck: 7 hits of 79 blows with the sword, 6 of 102 with the spear, from a standing or walking horse at arm's length; one and two wolves down in two minutes. Nobody can lose it either (1 above) |
| **P23** his own name on a forged blade | **yes, with a wrong year** | next4 | Iron Arming Sword, two hours, "fine work": "Made by Hilda Redbrook, **year 100**". The world is in year 5, the bought ones say "year 2" (`item_ledger.gd` 55: `current_year` starts at 100, and the forge's card does not set it as other paths do) (W) |
| **V130** a bed asked for in the morning | **yes** | next4 | "By daylight? I let my rooms from dusk, love." Asked five times; no day lost |
| **G056** three people on why bread is dear | **yes, two of two asked** | next4 | "Since you put the torch to the granary, a measure of grain is 48 coppers. It was 3 coppers before. There's grain for 2.0 days in the whole town." And: "You burned us out. Why?" The best answer of the day. (In a town where nobody burnt anything nobody speaks of bread) |
| **V198** his own walk, a quick load in the middle | **yes** | next4 | Three new systems in 65 minutes between the market and the Flagon (a companion, a great line, the barrel), never two within ten minutes; the load does not bring them back |
| **A95, V46, P75** the clock moves by the hours named | **yes** | next4 | Odd job, pots, striking for the smith, hearth tales, prayer: 60 minutes each and said so; none can be done twice. The bell-tower's night watch and the vigil are not offered by day |
| **V123** a sentence in the cells, a stolen thing to the fence | **yes** | next3 | Theft 22, Arson 300. He sits two days, or an hour at a time by the guard's card; F5 and F9 inside hold; he is let out clean. By night the hooded man pays 20. 2 runs |
| **A35** the watch within the hour | **yes** | next3 | Theft at 15:04, seen; the sergeant before him at 15:12 and at 15:16. 2 runs |
| **V109** a business for seven days | **yes** | next3 | The Belorgard House, 1300 (HARNESS: 3000 in his purse), a second hand hired, prices high: "Week 1: took 119, wages 40, levy 11. Left in the till 68." **But the book says the same sentence for six days**, and it is paid for after nineteen weeks |
| **V119** courts, weds, a child, plays on as the heir | **yes** | next4 | Six days of walks and wreaths, "Yes. Yes! Tomorrow, on the green", a wedding with half the town; then "I still raise a cup to Hilda. Welcome, Piers." **But:** below, "The heir" |
| **V111** a burnt house, seven days later | **no** | next3 | A house cannot be lit: Flame at three, near and far, 12 casts. The granary burns, and grain is still at 48 on the eighth morning |
| **V25** one valley road from end to end | **half** | next3 | 510 m in the saddle, 1h08 on his clock: a pedlar, a monk, a caravan of four, a pedlar. No long empty stretch, but nobody had a word for him. 2 runs, the same four |
| **V189** first person kept over quit and Continue | **no** | next4 | V, F5, quit, Continue: he looks over his own shoulder again. All else the same (place, purse, pack, quest, health, minute) (Z) |
| **V110, G068** the granary burnt: below honest work? | **yes, for a man of small means** | next4 | He hoarded 35 measures in three mornings (20 a day at most, sometimes none), lit it, could not pay 300, and the cells took **all his grain**: 225 coppers became 58. Not played: a rich man who pays the fine, and an arsonist nobody sees. 1 run |
| **V12, A73** in at the archway | **yes** | next4 | In by E; in the last room the stone: "ORRIN HELD THE FORD. Below, smaller: Nine came over the water and none went home. The sword in his hands was the last of theirs. His own we laid at his feet, so that he must rise for it." He was set at the mouth's side of the valley by his own walk, not led there by the guided road |
| **V50, V58** the Barrow to the grave and out | **yes, B-** | next4 | 2 runs. Once with guard: five of seven slain, no fall, 33 health left, the grave reached, out. Once with parry: down in the second fight. From the grave Fordkeeper, two draughts and 90 coppers, more than three shifts at the forge (26 each); what the sword fetches was not asked. The grave is the best written thing in the valley. The leader still has no name or blow of his own |
| **V10** "A Land at War": one deed within three days | **yes for the deed, half for how he learns of it** | next4 | Signed with the serjeant 45 minutes after arrival, in a siege line by evening, one man struck down, file-leader, regard 0 to 81; F5 and F9 hold. **But the goal line sends him to the board and the Flagon, and neither knows of a war;** the map table, where nothing sends him, says "The Empire is at peace" and names the serjeant. Seed 1, 2 runs; U's own player for the battle |
| **S09** a fight won inside a great line by blows | **yes** | next4 | Knuckles Darrow on the bridge, three hits of the mouse, 3.6 s, and the line goes on to "named". Lost on purpose: held for a ransom, 147 to 111 coppers, 03:00 at night, and the story goes on with it. Seed 11 |
| **A42** a loyal companion lost, his house left to you | **half** | next4 | Told: "Ser Alden of Oakhaven left you a house ... The will is on its door." 26 coppers, and he sleeps there. But the death was HARNESS: in four fights 44 blows felled Alden five times and never killed him. And "The door is locked" locks nothing: anybody walks in while Alden lives |
| **V95** rule past one succession | **half** | next4 | Treasury, seat, decrees, war table and F5/F9 hold. The realm does not notice: the decree is still cried for Yvain, the page still says "Yvain, aged 37", the council still awaits another heir. And the new emperor was **born that morning**. A ruler's own death was not played |
| **V102** a league called as ruler | **yes** | next3 | `ROWS_5.md` |

**The heir (N, X).** The child was there on the second morning after the wedding, and the same morning "Hand the family's road to Piers: Then it's time. Piers is ready." From wedding to a grown heir in two days. And the first thing the talk offers Piers with his own parent Orin is **"Court Orin"**. That line must go before anybody sees it.

## Row 12, "Drawn in", on next4: from D to **B**
Played blind (nothing read), seeds 1 and 11, then ten days with the quarrel followed.
- **Day 2:** four people name it by themselves: "Mind Torwald and Maelis, they're not speaking. The watch's pay."
- **Asked,** anybody says what it is about, what each of them wants, whom he himself holds with, who decides and when.
- **Day 6:** a runner finds him: "The council sits tonight, about the watch's pay. Torwald says to come to the hall this evening if you want to be heard."
- **Day 7:** the crier: "the council of the Empire of Caeliabrook has passed 'Fund Town Watch' (4-1)", and in the square "The council voted the watch more pay. A shift on the road pays better while it lasts."
- **What he can do is still half hidden.** "They do listen to names on a paper", but in ten days nobody told him where the paper is, not even Torwald asked in person; Maelis stands at her stall and E there only trades. His player did not go to the hall; that evening is not judged here.
- The two seeds gave the same quarrel, the same sides and, of about 150 sentences, 127 the same (PR: row 1).
- "The barns are full and the ale is flowing", next to "Bread for Zanaven, at crisis" and "A Hungry Season".
- "Back to the day they stole **my the** money" (`rumour.json`, "my {subject.grievance}").
