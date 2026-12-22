# QA audit 3 (2026-12-22, 22:14 UTC): the six players on Z's candidate, before its gate is green

**Tree:** `claude/cloud-z-gatefix` 2c226b87b = the candidate `cloud-z-step34` 42ccc890 + the fixes its gate asked for. Z has **not** named it green
(244 of 298 rows at 21:00 UTC). Grades are for this tree and are **provisional**.
**How:** the round 3 drivers, unchanged, New Journey by clicks, then keys and card buttons, seed 11. Headless Linux, llvmpipe, **NOT GPU-verified**.
Drivers: `claude/cloud-qa-audit3`. Hours of game time: first-timer 37, explorer 37, fighter 37, trader about 68, lord 61, chaos-maker 61, night arson 11.
**0 SCRIPT ERROR, no crash, no stuck modal.**

## Verdict

**For a player this is the tree of AUDIT_2.** The drivers met the same good things and the same faults, several to the same copper.
The repairs exist: most of them are READY on lane branches and none of them is in the candidate. What holds the game back tonight is
not missing work but the road into the common tree: a gate of 298 rows that takes more than five hours, on a base chosen in the afternoon.

| Area | AUDIT_1 | AUDIT_2 | AUDIT_3 | One line |
| --- | --- | --- | --- | --- |
| Reach | D | C | **C** | The other towns are still Belorgard renamed; war never arrives |
| First hour | D | C+ | **C+** | At most 1 notice in each ten minutes of the first 40. Still 18:00 with the stalls shut, and "before full dark" still on the screen at 02:20 |
| Town life, work, rest | C- | B- | **B-** | Forge once a day, a dog that is full, a room that asks. Two blade lessons still cost no time (18:15, -60 and -62) |
| Combat | C | C+ | **C+** | Single defeats that move both clocks. The barrow's foes: ten rounds, 0 swings, nobody came |
| Trade | F | C | **C** | Luxury run +1034 on the first day, +535 on the second: the same numbers as in AUDIT_2 |
| Ruling | F | C | **C** | The march answers in words, wages are taken each night, the band stays. War is empty |
| Crime | D | B- | **B-** | Seen crimes are charged and paid cleanly. Unseen arson: nothing for ten hours, then 20 copper |
| Exploring | C- | B- | **B-** | Every place answers. Two shrines still share a spot; "stow the a sack of flour" |
| Saves | D | B- | **not graded** | These runs did not test awkward saves again |
| Writing | C | C | **C** | The slips of AUDIT_2 #9 are all still met |

## AUDIT_2's ten, on this tree

| # | Item | Here | Where the repair is |
| --- | --- | --- | --- |
| 1 | War must happen | **Open.** 183 marched, 61 h, no host, battle, siege or terms. A second war cost nothing and raised nobody | `cloud-u-war`, `cloud-u-warloss`: in neither the candidate nor `cloud-z-next` |
| 2 | Other towns | **Open.** "You reach Wilimere": Vespera stands at (2,-20) there too. The trip is still a 40 s frame here, its card "It is y  5 m07." | `cloud-y-country`; the switch is the lead's |
| 3 | The luxury run | **Open.** Bought at 74, sold at 240 | `cloud-w-fix-luxury`: in `cloud-z-next` |
| 4 | Crime unseen | **Open.** Arson 18:11, wanted at 04:00, bounty 40, plea 20 copper, the clock not moved by "two hours in the stocks" | `cloud-x-crime2`: in `cloud-z-next` |
| 5 | The first evening | **Open** | `cloud-z-fix-audit2`: not merged |
| 6 | No progress without time | **Open** (drill-master) | `cloud-x-lessons`: in `cloud-z-next` |
| 7 | One E, one shrine | **Half.** "Kneel at the wayside shrine" now opens its own card. The old shrine beside it still reads the stars free, again and again | `cloud-z-fix-audit2` |
| 8 | The barrow fights back | **Open** here | `fix-foes-come`: works on `trial-s4b` (they come, and hard); not in Z's trees |
| 9 | Words | **Open** | `cloud-x-voice`, `-lessons`: in `cloud-z-next` |
| 10 | The public repository | **Path scrub merged**; not measured again | the owner, for history and binaries |

## What would now help most, in order

1. **Z: stop polishing 42ccc890 for players' sake; make the next batch the candidate.** It already holds 3, 4, 6 and 9. (Lane: Z, with the lead.)
2. **Bring in `cloud-z-fix-audit2`** (first evening, shrine, trips). Every player meets it in the first minutes. (Z)
3. **War: merge `cloud-u-war` and `-warloss`, or take the decree off the table until then.** One war at a time, with a price. (U, Z)
4. **Take `fix-foes-come` and the playtest's repairs from `trial-s4b`** (Esc, E's reach, health in the save, the spar). Two trees that repair the same
   faults apart will cost more each day. (Z, lead)
5. **A shorter gate for a candidate that players see:** the six players' first hour and one night take about 15 minutes. QA offers them as Z's first check. (Z, QA)

## Not proved

- The new breadth on this tree (sellswords, town shops, the ferry, the counting house, wanted notices, the tower): seen on the survey, not played.
- Sieges, plots, loan default, lock-up, fence and permadeath: not reached.
- `cloud-z-next` itself: not played. That is QA's next round, as soon as it imports and its first suites pass.
