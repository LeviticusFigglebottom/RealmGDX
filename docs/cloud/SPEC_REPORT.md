# Where the game stands against what you asked for

30 December 2026, third report, 03:35 UTC, the instruments added until 06:00 UTC. Measured on the repair join (`claude/cloud-z-r29`, 2d2800f270), which holds everything of your build of 25 December and the repairs since. Kept by the spec ledger session; every line with its source and evidence is in `SPEC_LEDGER.md`.

**In one sentence:** of 660 demands 162 are met where 44 were a week ago, and nearly nothing is missing altogether any more; what holds the game back now is less what it has than how it is made: dungeons by formula, towns without quarters, cliffs that do not fit, and sound, pictures and speed that nobody has judged on this version.

"Met" means somebody met it whole, by a player's keys. **Half of the 162 were met only by a test that presses the keys, not by the tester,** and some of those tests hand the hero skill or coin first. The strict number is 83.

| Pillar | Demands | Met, 23 Dec | Met now | of these played by the tester | Partly there | Out of reach | Missing | Not measured |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Worlds, ways to begin, your character | 57 | 6 | 15 | 8 | 42 | 0 | 0 | 0 |
| The open country and its lands | 43 | 0 | 9 | 7 | 26 | 1 | 2 | 5 |
| Settlements and peoples | 54 | 3 | 4 | 4 | 35 | 9 | 2 | 4 |
| Dungeons and bosses | 44 | 1 | 1 | 1 | 38 | 1 | 3 | 1 |
| Fighting, magic, riding, swimming | 81 | 3 | 20 | 9 | 45 | 1 | 8 | 7 |
| Quests and being drawn in | 51 | 4 | 17 | 9 | 29 | 3 | 0 | 2 |
| Politics and war | 46 | 5 | 22 | 7 | 23 | 1 | 0 | 0 |
| Economy | 48 | 4 | 15 | 8 | 31 | 1 | 1 | 0 |
| A life: people, home, work, crime | 87 | 8 | 30 | 10 | 56 | 0 | 1 | 0 |
| A world that evolves | 60 | 2 | 10 | 4 | 50 | 0 | 0 | 0 |
| Modular: themes, mods | 19 | 0 | 7 | 5 | 12 | 0 | 0 | 0 |
| Sound, screens, saves, speed | 54 | 7 | 11 | 10 | 28 | 0 | 1 | 14 |
| Beside the slice | 16 | 1 | 1 | 1 | 6 | 1 | 1 | 7 |
| **All** | **660** | **44** | **162** | **83** | **421** | **18** | **19** | **40** |

Five more demands are put off by the lead's word. 25 demands are new: your later words of 24 to 29 December. 53 rows could not be looked at again and say so.

## What went up since 23 December
- **The country is open** for every new journey: 2 km, four places to live, twelve dungeon mouths; the tester rode and walked through it.
- **Politics:** elections, plots to join or betray, a sentence that is carried out, a war with sides. From 5 met to 22.
- **A life:** graves, heirs and births, prison and ways out of it, a homestead, day labour, dice, playing for coin. From 8 to 30.
- **Hands in the world:** digging for ore, building a hut that stands after ninety days, spells of one's own.
- **Of your points of 25 December** these are cured, played by the tester: endless free swings, the lock, the wrong weapon by Q, dead controls after a page.

## What fell back
- **Crime and law.** Killings count now, also in the inn. But a dead man calls for help twelve minutes later, a captain on the floor arrests from there, and a murder before eight people is settled for 222 coppers.
- **The first hour** brings two new things within a minute again.
- **Two quests are broken that were whole on 25 December:** an answered plea never ends, and the quest that follows from your own deed is not in the journal.

## The twelve widest gaps, and who works on each
| | Gap | Rows | Who, now |
| --- | --- | --- | --- |
| 1 | **Dungeons are a formula.** 77 of 100 rooms have a twin in the same place; every second room with foes has exactly two; 45 of 100 rooms are walked twice; more than half of the riddles are explained in another room | O05 to O07, O09 | dungeons and DB lanes, on branches |
| 2 | **Towns have no quarters and squares no reason yet.** The new layout is written, not in this version | O01 to O03 | worldgen, country number 5, batch 12 |
| 3 | **Cliffs and rock do not fit their ground** | O04 | slopes, batch 11 |
| 4 | **No far city and no view that promises a place.** The farthest village lies 1 km off; "tiny" to "huge" is really 1.6 to 2.8 km | G001, A18, V19, G009 | worldgen; the ride on a real card: **nobody** |
| 5 | **Lords are not events:** no body of their own here, no arrival, no room that answers | V62, O08 | creatures, batch 11; the rooms: DB |
| 6 | **Foes notice too late and arrows too little:** nearly all at 9 m | O10, O11 | DB, batch 11 |
| 7 | **Sound: 1,443 files, and nobody has listened** | V184, V185, A64 to A67, O17 | sound lane builds; the listening: **nobody** |
| 8 | **Speed is not reached.** The last ride on the PC had 8 frames over 100 ms in 16 minutes, the longest 291; no door and no load is timed on this version | V191 to V193 | speed lane; the ride and the times: **nobody** |
| 9 | **Rooms:** three village houses that can be bought have no inside; most kinds of house were never walked | A39, V45, O13 | rooms lane has the Flagon and halls; the three houses: X, batch 11, ordered since |
| 10 | **The worlds are not told apart.** Free Cities and the Frontier are half a life each; the choice of peoples is hidden | V01, V03, V04 | presets and themes lanes, since today |
| 11 | **Quests that do not end or do not show** (above) | V87, S10, A72 | quest lane, ordered since |
| 12 | **Riding is without danger:** nothing can hurt the horse. Written a week ago and left behind | S19 | **nobody** |

## What the instruments say
| | 23 December | now |
| --- | --- | --- |
| Notices of a month about a town he can go to | 0 or 1 | 15 to 17 in five of six worlds, 8 of 30 in Daggerfall Classic |
| Kinds of dungeon in reach | 1 | 7 to 15 in one world |
| Kinds of foe, of place, of shop | 5, 10, 7 | 30 to 63, 38 to 47, 11 to 28 |
| Pairs of worlds that are one under another name | 3 of 15 | none |
| Longest famine in 300 years | 149 years | 3.4 years |
| Crowns taken by force | in no history | in 22 of 60 |

The history is the same every time: 12 worlds, five ways of running them, not one difference. Still poor: in a month his own town sees carts and feasts and little else, and only four of eleven peoples stand anywhere in nine countries.

**Fun, in numbers** (four journeys of two days, one world number, two kinds of player):
| | 23 December, the same world number | now |
| --- | --- | --- |
| First choice, first reward | within 1.3 minutes of play | within 1.6 |
| First danger | after 6 to 17 minutes | after 9 to 12, in one of four never |
| Falls in two days | none | two, by one player, and both led on |
| Share of time reading | 47 to 53 % | **60 to 75 %** |
| The same words in two different worlds | half | 15 to 26 % |
| One goal line unchanged | 10 to 22 minutes | 5 to 17 minutes |
| Errands of the board taken and done | 28 and none (all eight journeys) | **21 and none** |

So the worlds are told apart now and something can go wrong, but he reads two thirds of the time, and who simply follows the goal line still finishes no errand. The tax collector says one sentence up to eleven times in ten minutes; reported.

**Depth:** 191 moments with a choice in town where it was 88, and 92 real decisions where it was 60. But half of the new moments are only something to look at. And loading a save does not give back everything: a villagers' matter that began before F9 does not begin again after it. Reported.

## What nobody has measured
- Every picture, sound and frame time on this version: 40 demands, most of them for the PC.
- A month of play in any world. Begun today by the presets lane.
- What a choice still means a week later: the instrument could not tell it this time.

## What only you can answer
- Does the game open in first or in third person? The plan says first, the game opens in third.
- Does the sound begin anew, and how?
- The other author's written permission before a wider public build.
