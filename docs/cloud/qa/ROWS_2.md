# The slice's rows 4, 7, 10, 11 and 12: first grades by play

QA, 2026-12-23 06:20 UTC, on `claude/cloud-z-one` ad69750d3 (drivers on `claude/cloud-qa-audit3`). Seed 11, New Journey by clicks, then keys. Headless: nothing about looks, sound or frame rate. 0 SCRIPT ERROR in 16 runs. "HARNESS" marks what was put in his hands.
What was played: every use point in Belorgard and every honest button on its card, about 100 presses (3000 coppers, HARNESS); twelve days of an ordinary life with the books kept; one town of the open country (`REALM_REGION=1`); the crag, the barrow, the river, thrown arms, the saddle.

| Row | Grade | In one line | Missing for "finished", the widest gap first |
| --- | --- | --- | --- |
| 4 Settlements and cultures | **D** as shipped, **C** with the country on | Belorgard is full: 80 to 93 things answer. The first town beyond it answers with 17 | The country is off by default. Halafell has four stalls that all sell only timber at 48, one bed, one temple, no smith, no court, no work of its own. Not reached or not tried: which houses can be walked into, a city, a castle, a harbour, nine of ten peoples |
| 7 Combat and movement | **B-** | On foot it is good: guard, parry, dodge, heavy blow, bow, spell, thrown knife, axe and javelin, all by keys | No climbing at all (only a hop up a ledge). Net and flask cannot be thrown. The saddle is half there: see below |
| 10 Economy | **C** | Prices move, a glut lowers them, a business pays | Two ways to get rich at once (below). With the country off nothing to trade |
| 11 A life | **B-** | The widest row, and in reach: house, strip of land, hens and goats, boats, an inn of his own, a bank, hired swords, service for the realm | Many stations say that something happened when nothing did (below). Family, children, growing old: not played yet |
| 12 Drawn in | **D** | As in AUDIT_4 | "Best harvest I can remember" beside a board with three starving towns. MQ's `cloud-mq-drawn-in` is not in this tree |

## Row 10: the books of twelve days
A shift at the smithy every day, the animals fed, the strip watered, a bed at the Flagon:

| | Put in | Came back in 12 days |
| --- | --- | --- |
| The Belorgard House (an inn) | 1300 | 107 in the first week |
| Smithy, 6 hours a day | - | 325, that is 26 to 28 a shift |
| A hen and a goat | 75, and 3 a day | about 19 every second day |
| **The strip, sown with Moonleaf Herb** | 20 rent, 10 seed | **240 after five days** |
| Bank | 500 | 512 |

- **Honest work is tight and right:** a day at the forge less bed and feed leaves about 13 coppers.
- **The herb is not:** 10 coppers of seed and a quarter of an hour's watering a day give one measure of **luxury goods, 240 coppers**: more than nine days at the forge. `data/ai/land.json`: `reagent -> luxury`, five bunches a measure, "at least one a harvest". For N and W. One harvest played; a second one was sown, not reaped in the time.
- Arson for profit (AUDIT_4, +1087) stands beside it.
- **Money has four names** on neighbouring lines: "Buy Cloth for 96 coin", "You buy cloth for 96 cp", "3 coppers", "200 copper". The hint under a stall's button goes on naming the purse of before the last purchase.

## Row 11: they say so, and nothing changes
Pressed once each; clock, purse, pack, skills and journal compared before and after:

| Where | It says | What changed |
| --- | --- | --- |
| The pell (parry, answer, drill) | "You worked the post with the polearm: direct hit." | nothing: no minute, no skill |
| The guild's practice lock (pin, tension, trap) | "You disarmed the guild's practice trap." | nothing |
| The stables: ride at the ring | "Full gallop. You struck it square." | nothing |
| The Belorgard House: work the kitchen | "An hour at the pots and the spit" | +4 coppers, 0 minutes: again and again? (pressed once a day) |
| The drill-master: unlearn an edge | "It costs a day of practice" | -70 coppers, 0 minutes |
| Orchard End | "Buy the house", lit | refused after the press: "it asks a standing of 10 here" |
| The muster | "Hire Selwyn Redhand, two-handed axe" | Perrin the Younger joins |
| Bridge-warden Edwin | "Edwin can tell you why" | the only answer is "Nod and go on" |

**Good, and worth keeping as the measure:** the unpaid night watch (11 hours, standing 0 to 20, and the prices of the morning), the farrier (an hour for an hour's work), the strip and the animals, Alden who hears of a good deed and changes his mind, the drill-master's "Your arms are lead."

## Row 7: the saddle, the net, the flask
- **Saddle:** the war saddle is bought at Harrow's Stable (60) and he can strike from her back. Against the wolves the sword hit 0 of 5, once from 1.1 m; the spear 2 of 5, 20 and 50, both from a standing horse. No lance charge came about (0). My rider is clumsy, so this is a "half", not a "broken".
- **Net and flask** (put in his pack and in his hand, HARNESS): the hand shows a mace, the button does nothing, both stay in the pack. The knife, axe and javelin given the same way fly and can be taken up again.
- **The river, the whistle:** she comes and does not stay in the water.
- **Aldric:** four heavy blows from half a metre to 1.4 m landed none on this tree; on the playtest's line two of four did, a third hit the dummy beside him. One run each.

## Row 4: Halafell
Ten seconds on the wall, no frozen frame, an hour on his clock for 9.2 km; it stands 636 m from Belorgard. News on arrival, a road post that leads on or home, a shepherd, field work, a cairn. The people have names of their own, and a stray sign in them: **"Klaamer ~ter Zwanmere", "Janje ~van Eenddam"** (`fenfolk.json` marks small letters with "~", and the prompt shows it). All seven people I went to speak to had walked on before my driver reached them; that is mine, not the game's.
