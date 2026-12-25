# Cloud SK: seven bots, thirty days (the curves)

`game/tests/sk/test_sk_bots.gd` on the real data: seven bots, one a path, each with a day's hours of its activities
(`data/progression/skill_trees/bots.json`), spending focus on its path's skills and attribute points on its
attributes as they come, choosing its lean's side at every tier. A model-level run (the SkillBook with the rules and
all 400 perks), not the walked valley: `xp_per_hour` is the raw practice an hour of the activity gives through its
sources and is an assumption written in the data, to be checked against live play (see "Open").

## Tuning done on this run

| Run | Finding | Change |
| --- | --- | --- |
| 1 (blade only) | a warrior maxed blades (300) by day 14 | XP step got a quadratic term (`30 + 3L + 0.05L^2`); rate per attribute 0.2 -> 0.15, per focus 0.4 -> 0.25; character level `1000 + 600(n-1)` |
| 2 (all twenty) | first perks came after 3.5-7.5 hours of mixed play (lord, thief slowest) | below level 25 the rate is doubled (`novice_mult`), so the first choice comes within about an hour of the path's own activity |

## Bands (all pass)

| Gate | Band | Result |
| --- | --- | --- |
| BOT1 first choice | main skill tier 1 within 1.5 h of doing it | 0.75 h (warrior) .. 1.25 h (thief, lord) |
| BOT2 grown, not maxed | main skill 100..260 on day 30 | 147 (lord) .. 242 (warrior) |
| BOT3 variety | 3+ skills at 25 on day 30 | 5 for every path |
| BOT4 power | most perks / fewest <= 2.0 | 17..22 |
| BOT5 pace | character levels within 1.8x | 25..39 |
| BOT6 no chore | the main skill's first choice comes from its own play | all |

## The curves (day: character level / main skill level / its limit / skills at 25+ / perks held)

| path | day | char level | main skill | main level | limit | skills 25+ | perks |
| --- | --- | --- | --- | --- | --- | --- | --- |
| warrior | 1 | 4 | blade | 41 | 175 | 1 | 1 |
| warrior | 3 | 9 | blade | 75 | 275 | 3 | 5 |
| warrior | 7 | 15 | blade | 117 | 300 | 5 | 9 |
| warrior | 14 | 24 | blade | 168 | 300 | 5 | 13 |
| warrior | 21 | 31 | blade | 207 | 300 | 5 | 17 |
| warrior | 30 | 39 | blade | 242 | 300 | 5 | 22 |
| thief | 1 | 4 | roguery | 31 | 175 | 2 | 2 |
| thief | 3 | 7 | roguery | 53 | 255 | 3 | 4 |
| thief | 7 | 11 | roguery | 82 | 275 | 5 | 8 |
| thief | 14 | 18 | roguery | 117 | 300 | 5 | 11 |
| thief | 21 | 23 | roguery | 145 | 300 | 5 | 15 |
| thief | 30 | 30 | roguery | 174 | 300 | 5 | 19 |
| merchant | 1 | 4 | trade | 34 | 175 | 1 | 1 |
| merchant | 3 | 7 | trade | 61 | 255 | 2 | 3 |
| merchant | 7 | 12 | trade | 97 | 295 | 5 | 8 |
| merchant | 14 | 19 | trade | 139 | 300 | 5 | 12 |
| merchant | 21 | 25 | trade | 171 | 300 | 5 | 16 |
| merchant | 30 | 32 | trade | 204 | 300 | 5 | 20 |
| healer | 1 | 4 | medicine | 34 | 175 | 1 | 1 |
| healer | 3 | 7 | medicine | 60 | 255 | 2 | 3 |
| healer | 7 | 12 | medicine | 93 | 295 | 5 | 8 |
| healer | 14 | 19 | medicine | 133 | 300 | 5 | 12 |
| healer | 21 | 25 | medicine | 165 | 300 | 5 | 15 |
| healer | 30 | 32 | medicine | 196 | 300 | 5 | 19 |
| mage | 1 | 4 | elements | 37 | 175 | 1 | 1 |
| mage | 3 | 8 | elements | 65 | 255 | 4 | 5 |
| mage | 7 | 13 | elements | 101 | 295 | 4 | 8 |
| mage | 14 | 21 | elements | 145 | 300 | 5 | 13 |
| mage | 21 | 29 | elements | 178 | 300 | 5 | 18 |
| mage | 30 | 36 | elements | 211 | 300 | 5 | 22 |
| lord | 1 | 4 | leadership | 28 | 175 | 1 | 1 |
| lord | 3 | 7 | leadership | 46 | 255 | 3 | 3 |
| lord | 7 | 10 | leadership | 71 | 275 | 5 | 6 |
| lord | 14 | 15 | leadership | 101 | 300 | 5 | 10 |
| lord | 21 | 20 | leadership | 125 | 300 | 5 | 14 |
| lord | 30 | 25 | leadership | 151 | 300 | 5 | 17 |
| crafter | 1 | 4 | smithing | 36 | 175 | 1 | 1 |
| crafter | 3 | 8 | smithing | 65 | 255 | 3 | 4 |
| crafter | 7 | 12 | smithing | 101 | 295 | 5 | 8 |
| crafter | 14 | 19 | smithing | 144 | 300 | 5 | 11 |
| crafter | 21 | 25 | smithing | 178 | 300 | 5 | 15 |
| crafter | 30 | 32 | smithing | 212 | 300 | 5 | 18 |

## Outliers and open

- The lord is the slowest path (leadership 147 on day 30, character level 25) and the warrior the fastest (242, 39):
  the bots' `xp_per_hour` gives fighting 1500 and leadership 800 raw XP an hour. Inside the bands, but the spread is
  the widest; the first thing to measure in live play is how much leadership a real hour with the war band teaches
  (`band_hire`, `band_order`, `band_rally`, `battle_fought`).
- Engineering is slow by doing (one plot per slot): its teachers or books are the next way up (see REACH).
- No bot was run in the walked valley (30 days of the valley by input is hours of CPU per bot); the per-part live
  tests prove each source moves its skill.
