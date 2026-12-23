# ROWS 3: SP's rows by keys, and what the repairs changed

QA, the fourth session, from 2026-12-23 10:05 UTC. **Trees:** `cloud-z-next3` ae3aa30aa, and `cloud-z-next4` b6b63abb0 where it says **next4** (X's life and MQ's "drawn in" inside). Country off, seed 11 unless said. Drivers: `claude/cloud-qa-rows`, `claude/cloud-qa-next4`. Headless Linux: nothing here is about looks, sound or frame rate. HARNESS marks what was put in the player's hands.
It goes on; what is not answered yet stands at the end.

## The worst things met so far
| # | What a player meets | Evidence | Lane |
| --- | --- | --- | --- |
| 1 | **In the saddle wolves cannot hurt him.** On foot, the same spot and the same three wolves: dead in 27 s, 11 blows. In the saddle, 30 s standing and 30 s at a walk: they go for him all the time (wind-ups and blows counted), as near as 0.9 m, and **not one lands**. In a fight of two minutes: 100 health from beginning to end. Outlaws do reach him (7 blows in 30 s, 2 health left) | `pt_saddlehurt.gd`, `pt_saddle2.gd`, 1 run each | weapons, creatures |
| 2 | **A burnt granary stays burnt for the prices.** Grain 3 coppers before, 48 after (the ceiling), and still 48 on the eighth morning, though he had paid for it in the lock-up | `qa_play_fence.gd`, `qa_play_jail.gd` | N, W |
| 3 | **People do not know their own trade.** Mastersmith Orin Hartley: "Tanner. It's honest work" on day one, "I'm the best joiner in Belorgard" on day two. Marta of the Flagon: a merchant, then "the best chandler in Brackenford", then a trader (next4) | `qa_play_drawnin.gd`, seed 1 | X, CT |

## SP's rows
| Row | Answer | |
| --- | --- | --- |
| **V123** a sentence in the cells, a stolen thing to the fence | **yes** | Seen stealing and burning: Theft 22, Arson 300. He chooses the cell, sits there two days (or an hour at a time, by the guard's card), F5 and F9 inside hold, he is let out with a clean record. By night the hooded man pays 20 for what he stole. 2 runs |
| **V109** a business for seven days | **yes** | The Belorgard House, 1300 coppers (HARNESS: 3000 in his purse): a second hand hired, prices set high, wages and levy paid by the book: "Week 1: took 119, wages 40, levy 11. Left in the till 68." **But the week itself is empty:** the book says the same sentence for six days, and at 68 a week the house is paid for after nineteen weeks |
| **V111** a burnt house, seven days later | **no** | The house cannot be lit at all: Flame at three houses, near and far, 12 casts, nothing burns (1 run). The granary burns, and its prices do not come back: above, 2 |
| **V25** one valley road from end to end | **half** | 510 m in the saddle, 1h08 on his clock, about two minutes at the keys: a pedlar, a monk, a caravan of four, a pedlar. No long empty stretch. But nobody on the way had a word for him, and he for nobody, while he rode. 2 runs, the same four |
