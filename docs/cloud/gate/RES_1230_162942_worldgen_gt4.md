# Result 1230_162942_worldgen_gt4 (part, 16:41 UTC, 4 to come)
- branch: claude/prod-worldgen-four-try5; run on 45902487; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**GT4 has the round whole. test_who_stands_where is GREEN, 4 of 4, its whole output below.** To come: test_we_settlement_sky, test_hamlet_hours, test_town_inn_bed (seed=1 let=1; seed=2 let=1; plain).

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
| test_who_stands_where | - | PASS | 191 | 3.2 | 0 | - | 45902487 |
| test_we_settlement_sky | - | RED (exit 1) | 192 | 3.2 | 0 | - | 45902487 |

test_we_settlement_sky, the failing lines:
```
FAIL SS3 seed 1: rain: the idle and the children are in, whoever works is out  [0 out, 0 of them idle]
FAIL SS11 seed 1: a plague: the sick, the idle and the children keep in, the rest go on  [1 out of 5, 3 sick, 0 out who should not be; 0 at noon]
FAIL SS7 seed 1: a day later nobody walks in a second time  [-1.0]
FAIL SS3 seed 4: rain: the idle and the children are in, whoever works is out  [1 out, 1 of them idle]
FAIL SS11 seed 4: a plague: the sick, the idle and the children keep in, the rest go on  [1 out of 4, 1 sick, 0 out who should not be; 0 at noon]
FAIL SS2 seed 4: a storm: they leave one by one, and within two hours all are under a roof  [3 out as it breaks, 0 at 12:59]
FAIL SS7 seed 4: a day later nobody walks in a second time  [-1.0]
```

To come: test_town_inn_bed, test_hamlet_hours, test_town_inn_bed seed 1 let 1, test_town_inn_bed seed 2 let 1
