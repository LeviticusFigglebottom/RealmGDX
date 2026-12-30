# Result 1230_175815_worldgen_gt4 (part, 18:48 UTC, 1 to come)
- branch: claude/prod-worldgen-four-try7; run on 4ea6b4d3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 0

**GT4 has test_who_stands_where, test_hamlet_hours and test_town_inn_bed twice (seed=1 let=1; seed=2 let=1).** To come: the inn beds.

- **test_hamlet_hours: green, 13 of 13. HH5 is cured** (on try5 Osemar had nobody with the beasts in the morning).
- **test_who_stands_where: green, 4 of 4.** The table shows nobody with Osemar's beasts at 08 (one at 17), but HH5 is content with the morning as a whole. Whole output:
```
PLACE s1 Fenunmere, a hamlet of 9
  08    7 out of doors; most at one thing: 2 at the smithy; { work: 4, on the way: 2, home (in): 1, beasts: 1, inn (in): 1 }
  12    4 out of doors; most at one thing: 0 at the ; { on the way: 4, home (in): 4, inn (in): 1 }
  17    4 out of doors; most at one thing: 1 at the smithy; { work: 2, on the way: 2, inn (in): 2, home (in): 3 }
  21    3 out of doors; most at one thing: 0 at the ; { on the way: 3, home (in): 5, inn (in): 1 }
PLACE s1 Evilmund, a village of 35
  08   17 out of doors; most at one thing: 2 at the clan_hall; { home (in): 17, field: 1, work: 13, inn (in): 1, beasts: 1, on the way: 2 }
  12   22 out of doors; most at one thing: 2 at the bench; { centre: 2, field: 1, home (in): 12, on the way: 17, work: 2, inn (in): 1 }
  17   23 out of doors; most at one thing: 2 at the clan_hall; { home (in): 11, field: 1, on the way: 6, centre: 2, work: 13, inn (in): 1, beasts: 1 }
  21    9 out of doors; most at one thing: 1 at the chapel; { on the way: 8, inn (in): 4, home (in): 22, work: 1 }
PLACE s1 Belofell, a village of 49
  08   27 out of doors; most at one thing: 4 at the clan_hall; { work: 18, home (in): 21, on the way: 6, beasts: 3, inn (in): 1 }
  12   28 out of doors; most at one thing: 3 at the clan_hall; { on the way: 22, work: 6, home (in): 20, inn (in): 1 }
  17   32 out of doors; most at one thing: 2 at the clan_hall; { work: 15, on the way: 17, home (in): 16, inn (in): 1 }
  21    8 out of doors; most at one thing: 1 at the apothecary; { home (in): 30, on the way: 7, inn (in): 11, work: 1 }
PLACE s2 Bramunstead, a village of 54
  08   23 out of doors; most at one thing: 2 at the moot_hall; { work: 16, home (in): 30, on the way: 4, field: 2, inn (in): 1, beasts: 1 }
  12   30 out of doors; most at one thing: 2 at the bench; { on the way: 21, home (in): 23, work: 6, centre: 2, field: 1, inn (in): 1 }
  17   38 out of doors; most at one thing: 2 at the moot_hall; { work: 17, home (in): 15, centre: 7, on the way: 12, field: 2, inn (in): 1 }
  21   19 out of doors; most at one thing: 1 at the barn; { on the way: 17, home (in): 33, work: 1, inn (in): 2, centre: 1 }
PLACE s2 Halarven, a village of 34
  08   16 out of doors; most at one thing: 2 at the clan_hall; { work: 11, home (in): 17, on the way: 2, beasts: 2, field: 1, inn (in): 1 }
  12   19 out of doors; most at one thing: 1 at the clan_hall; { work: 2, on the way: 13, home (in): 14, centre: 2, field: 1, meal: 1, inn (in): 1 }
  17   19 out of doors; most at one thing: 2 at the clan_hall; { work: 10, inn (in): 2, home (in): 13, centre: 2, on the way: 5, field: 2 }
  21    9 out of doors; most at one thing: 1 at the tavern; { home (in): 18, on the way: 8, inn (in): 7, post: 1 }
PLACE s2 Osemar, a hamlet of 10
  08    6 out of doors; most at one thing: 1 at the farmstead; { work: 3, home (in): 3, on the way: 1, field: 1, inn (in): 1, centre: 1 }
  12    6 out of doors; most at one thing: 0 at the ; { on the way: 5, home (in): 3, field: 1, inn (in): 1 }
  17    5 out of doors; most at one thing: 1 at the farmstead; { work: 3, home (in): 4, field: 1, inn (in): 1, beasts: 1 }
  21    4 out of doors; most at one thing: 1 at the farmstead; { work: 1, on the way: 3, home (in): 4, inn (in): 2 }
  [PASS] WW1 no more at one thing than have something to do there
  [PASS] WW2 by their own trade and age
  [PASS] WW3 at noon some are out and some are in (hamlet, village)
  [PASS] WW4 planted: everybody at the well at noon is caught, 6 of 6
SUMMARY 4 passed, 0 failed
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_who_stands_where | - | PASS | 185 | 3.2 | 0 | - | 4ea6b4d3 |
| test_hamlet_hours | - | PASS | 317 | 3.2 | 0 | - | 4ea6b4d3 |
| test_town_inn_bed seed 1 let 1 | seed=1 let=1 | RED (exit 1) | 607 | 4.8 | 0 | 2 | 4ea6b4d3 |

test_town_inn_bed seed 1 let 1, the failing lines:
```
FAIL IL3 inside, on its floor, and a bed or the stair to it is there  [0.7 m in, 0.00 m over the sill, [] of []]
TOWN INN BED: 9/10 passed
```

To come: test_town_inn_bed seed 2 let 1
