# ROWS 4: dungeons (row 5) and bosses (row 6), played

QA, the fourth session, 2026-12-23, 12:06 UTC. **Tree:** `cloud-z-next3` ae3aa30aa; drivers on `claude/cloud-qa-dungeon` ebf1177e9 (DB's newer test player from `cloud-db-play`, none of DB's game changes). Headless: nothing about looks, sound or frame rate. 0 script errors in every finished run.
**HARNESS in every run with the country on:** `REALM_REGION=1`; he is set down 15 m from the mouth; the test player's memory picks where he goes next. "Own" = the game itself put that dungeon there; "put in" = QA put the kind behind the mouth.

| Row | Grade | Why |
| --- | --- | --- |
| 5 Dungeons | **D as shipped, C- with the country on** | The region's own can be good, the haunted manor is the best. But in 5 journeys of 12 the first dungeon cannot be finished by any key, and in third person low beasts cannot be hit |
| 6 Bosses | **D- as shipped, C+ with the country on** | As shipped no real boss was met: the Warden is a panel of buttons. In the country they tell their blows well and answer to parry and dodge; most are over in under forty seconds, and their hoard comes without a word |

## The three worst things
**1. A great puzzle on the way in cannot be solved by any key.** Lanes: a puzzle panel (PC UI) with DB; **Z: not to open the country without it.**
- The interact key looks, then strikes. The other moves "need the puzzle panel" (`valley_site_dungeons.gd`, `use_point`), and there is none, here or on `cloud-db-play`. 7 of 13 families do not give to blows (`puzzles.json` has no "force" for them): bells, braziers, mirrors, ancestor bones, seals, plates, statues.
- Played: "The House That Counts Its Dead", seed 1, the first dungeon of the seed every new player gets: 7 of 14 rooms, then no further. With the bells solved by HARNESS the rest is cleared.
- By the plans of seeds 1 to 12: 7 of 36 places are shut so, among them the first of seeds 1, 2, 5, 6 and 12; and 4 of the 6 hand-made ones.
- **Quick mend:** let these seven take blows too.

**2. In third person, the view he starts in, his blows pass over low beasts.** Lane: weapons; DB has the cure.
- The same hive, seed and style: third person 58 swings, **1 landed**, four falls; first person 23 swings, 15 landed, no fall, 98 health left. 1 run each.
- `melee_contact.gd`, `blade_gap`: the edge against the body's own height; looking down does not help. Cured by DB's 0ac3ba103 (`STOOP_M`), which is **not in next3 or next4**.

**3. The reward is not told, the healing is not to hand.** Lane: DB, both cured on `cloud-db-play` (6518cb361, 84f0514e4; read, not played).
- Reynard's fall and one chest left about 500 coins, a Barrow-Warden's Helm, a named blade and The Founder's Signet. The screen spoke of junk and 3 coppers.
- "On the landing you find 2 x Roll of bandages, Healing draught"; minutes later, nearly dead: "No food or dressing on your quick bar".

## The bot that "stood still" at the lift cage: ours, not the game's
`_refresh` does come back. `DelveBot._pick_room()` returns room and spot in one word, and the older driver took it for a room's name: for ever the same round. The game never calls that code in play. Cured in `cloud-db-play`'s driver; with it the same crypt was cleared 3 of 3. QA's note of 06:59 is withdrawn.

## Dungeons played
Guard G, parry P, dodge D.
| Dungeon | Whose | Style | Cleared | Minutes | Falls | |
| --- | --- | --- | --- | --- | --- | --- |
| Crypt, hold, tier 2 (seed 1, first) | own | G | **cannot be** | 1.2 | 0 | the bells |
| The same, bells solved by HARNESS | own | P | yes | 2.2 | 0 | 11 of 14 rooms |
| Haunted manor, hold, tier 2 (seed 4) | own | P | yes | 3.9 | 1 | the best: dancers, candles, dumbwaiter |
| Mine, hold, tier 1 (seed 3) | own | P | yes | 1.3 | 0 | |
| Delving, hold, tier 1 (seed 7) | own | G | yes | 2.1 | 1 | |
| Crypt, den, tier 1, 3 runs | put in | G, P, D | yes | 0.7 to 1.7 | 0 | 5, 88 and 40 health left |
| Insect hive, den, **third person** | put in | G | **no** | 1.0 | 4 | above, 2 |
| Insect hive, den, **first person** | put in | G | yes | 1.5 | 0 | |
| Insect hive, den (wolf, spider in it) | put in | P | yes | 0.5 | 0 | |
| Barrow, den, tier 1 | put in | G | leader slain, then gave up | 1.8 | 4 | "well within your strength" |
| Hollowbone Barrow, **as shipped**, 2 runs | - | G, P | no | 0.6 | 1 each | the driver stops at the first fall; it was played to its end on next2 (`ROWS_1.md`, A122) |
| Sunken Vault, **as shipped**, 2 runs | - | - | all five locks | 1 | 1 | each lock gives to one gold button |

Three more were not finished by **the driver's own fault** (a mine hold, a tower hold, a hideout hold) and say nothing about the game.
- **"Well within your strength"** weighs numbers, never who lives there. With termites and in third person it is wrong; otherwise it was right.
- **What the region holds** (plans only, seeds 1 to 12): 10 of the 25 kinds; 25 holds, 10 delves, **1 den**. Holds are what a player meets; most played rows, ours and DB's, are dens.

## Bosses
"Tell" = from the start of the wind-up to the blow, seconds.
| Boss | Met | Tell: plain / to be parried / sweep | Fight | Answers |
| --- | --- | --- | --- | --- |
| Godfrey, house founder | put in | 0.7 / 1.3-1.9 / 1.1 | 24-37 s | parry 4 of 5; dodge clear of 12 of 16; guard weakest |
| Reynard, house founder | own, way opened by HARNESS | 0.7 / 1.05-1.2 / - | 21 s | parry |
| The Grey Lady | **by play** | 0.7 / - / 1.05, gaze 1.2 | 34 s, 1 fall | parry; "turn your face away" means it |
| Great cave troll | **by play** | 0.8-0.9 / 1.47 / - | 14 s | parry 4 of 4; the falling roof is warned |
| Old Bellows, forge-thrall | **by play** | 0.95 / - / 1.2-1.5 | 33 s, 1 fall | guard 2 of 4 |
| Hive queen | put in | 0.5-0.6 / - / 0.9 | 8 and 64 s | parry, guard, dodge |
| Eadwulf Under-Lord | put in | 0.55-0.75 / 1.3 / - | four descents | guard holds plain blows only |
| **The Vault's Warden** (as shipped) | **by play** | no clock | four clicks | a panel: "Heavy Overhead" four times, 17 health lost |
| **The Barrow's leader** (as shipped) | not reached here | - | - | by the code a skeleton with 64 health, no name, tell or phase of his own |

- **Good:** each great stroke says what it asks for the first time ("Meet it: a blow like that can be turned", "No guard will hold that. Get clear").
- **Too short:** whoever parries is nearly done at once. The test player's hand is steadier than a person's; weigh that before numbers change.
- **The Warden's "Iron Seal"** is claimed on the panel, and he comes home with the same purse and pack.
- With the country off none of the 25 site bosses can be met; 10 of them stand in the 36 places of seeds 1 to 12.

## Small
- **Two names for one place, the game's own:** the key says "The House That Counts Its Dead", then "You go into the Haunted Manor near Draunbrook". "Haunted Manor" also stood over a gaol, a catacomb and a hideout (`SettlementEntrances.site_name`). (DB, worldgen)
- After a fall on the lower level the mouth sets him down on that level, not at the entrance (1 run). (DB)
- "Slayed Reynard the Founder at **site_1**" on a blade; "The the great cave troll falls"; "Go down to the chapel" for a hoist that goes up; five rooms named "Stairwell". (DB)
- Deep underground: "From up here you can see far across the valley." (Y)
- *Suspicion, 2 runs:* on something half a metre high 15 and 16 blows in a row missed him. Not proved.

## Not reached
19 of the 25 site bosses; 20 of the 25 kinds to their end; five of the six hand-made places; every delve; other settings; other ways out than the sword; F5 and F9 below; town news after a boss's death.
