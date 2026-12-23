# STATUS PR

**2026-12-23, 04:03 UTC.** Your note of 21:58 ET is read. The rules batch for Z is `claude/cloud-pr-rules-one` at `6190b9f62` (on `claude/one` 533491564; 10 suites of 10 green there).

## Your five points
| # | State |
| --- | --- |
| 1. F5, F9 by keys; a dungeon's door in each preset | In the player's queue, after Provinces and the merchant. Expected from reading the code: **the same barrow in all six**, since its builder reads no `dungeon.*` rule |
| 2. The five waiting rules | Written on `claude/cloud-pr-differ`: the rules page ends with "The wide country", each of the five with the chosen world's value and that it waits for the roads to open. Gate queued |
| 3. The eighteen of the history | `docs/cloud/pr/HISTORY_RULES.md` on the same branch. The three chosen: how often there is war, who governs, one realm or many |
| 4. Opening prices | Cause found: too many hands on grain at founding, iron made at a sixth of its use or less. Share of prices at the ceiling in year 5 (median of ten seeds): 0.38 to 0.54 before, 0.15 to 0.28 now. A ceiling band stands beside the floor. **The final soak is not in yet.** A note for W is on `claude/cloud-pr-centuries` |
| 5. What differs by seed on the first day | Seeds 11, 12 and 13 are in the player's queue |

## `claude/cloud-pr-differ` (on `claude/one`, holds the rules batch)
**Proved by gates, not by play unless it says so:**
- The people name the living ruler, realm, war and dangers; strangers do so unasked. `test_town_world` 9 of 9.
- The notice board leans to the world's own troubles.
- **"A Merchant's Life" has a trade:** he begins as the owner of a running shop in Belorgard, about 73 coppers net a week with the roads shut. `test_merchant_shop` 5 of 5.
- The length of a season turns the weather and the talk. Rivers and lakes are offered only with the map that has them.

**Written, last run still queued:** a world of frequent wars opens on one; beasts, the dead and outlaws weigh on the valley's roads by the world's rules; a colony's collector speaks as a neighbour.
**Correction:** I wrote that all eight seeds of Shattered Provinces open on a war. That was true of the day the wait stopped, not of the day the player arrives: he comes 76 to 196 days later (the date before a holiday), and of five seeds measured then only one still had his war and three had none. The wait now checks the arrival day itself; its gate is running.

**Played by keys** (Dark Age, seed 11, three days, `4d1f3748b`): it reads as its own world in talk and on the board, half so on the road. Three lines spoke against it; two are mended since, not played again.

## `claude/cloud-pr-evening` `b2ba8ca61`: the answer to QA's WORLDS_1 (graded D without it)
Six suites green, `test_first_evening` 8 of 8, from New Journey in three worlds. **Not played by keys yet.**
- **The arrival card** says one thing of the world he picked, before it asks its question.
- **The first stranger** says who rules or what is wrong; a good harvest no longer comes first.
- **Something to see:** in a war, or where the wild is at its worst, named people come in on foot from the next town on the first day. Never again on a load, never into a save from before.
- **The night costs more:** in the Dark Age the roads after dark are 2.8 times as busy as in The Old Empire (by day 1.6), and wolves bite 60 % harder and follow farther.
- **The days that ran backwards on the board:** no clock was wrong. The raid had struck overnight and a new term began. The notice now says "it has struck once already; 3 days before the next".
- **Prices the other way round** (the Dark Age cheaper than the Empire) are with the centuries part.

## `docs/cloud/pr/PRESETS.md` (on `claude/cloud-pr-look`)
All six on the untouched tree. Not kept: Free Cities, Shattered Provinces, Dark Age. Half: Frontier, Old Empire, Wide Country. The second round on the repaired tree is running.

## Not proved
- Centuries: the final soak and goldens on the merged tree.
- No frame seen. `test_wild_road_party` ran past my 600 s limit on this crowded box and is run again with more time; it then failed RP4 (a walk-in was drawn but not seen within the walk); the same suite is queued on the tree without my changes, to tell whose it is.
