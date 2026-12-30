# Result 1230_162942_worldgen_gt4 (final)
- branch: claude/prod-worldgen-four-try5; run on 45902487; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 2 pass, 4 not green; SCRIPT ERROR 0

**GT4 has the round whole.** **Final:** test_town_inn_bed plain is green, 9 of 9 (seed 1, The Piper's Rest in Draunbrook). (Its two let=1 runs are asked again on try6, 1230_165518, and GT4 has them there.)

- **test_who_stands_where: green, 4 of 4,** its whole output below.
- **test_we_settlement_sky: 18 of 25, seven red: SS3, SS11 and SS7 on seeds 1 and 4, SS2 on seed 4.** The rows' own figures point one way: the place has twelve people, 5 and 4 of them out at 11:00, so in the rain 0 and 1 are out where workers are wanted, in the plague 1 of 5 and 1 of 4, and as the storm breaks 3 (seed 4). Too few out of doors for what these rows ask; whether the hamlets should send more out, or the suite should look at a village (the table below has 16 to 38 out there by day), is WORLDGEN's to say. SS7's -1.0 (nobody was seen walking in at all) follows from the same, by reading.
- **test_hamlet_hours: 12 of 13, HH5 red in one place:** "the beasts are seen to, morning and evening -- 2: s2 Osemar, plain day: 0 with them in the morning, 1 in the evening; s2 Osemar, winter day: 0 with them in the morning, 1 in the evening". The table below says the same of Osemar (a hamlet of 10): beasts only at 17:00.

- **test_town_inn_bed let=1, seeds 1 and 2: 0 of 1 each, IB0 "no inn in".** It stops there; no other row ran. Not a missing house: in the country laid by itself (old_empire, seed 1) the hamlet Fenunmere has its tavern with `let=true`, but the town-life plan opens no "inn" business for it (`TownModel.may_have` says no), while the test asked for kind "inn". try6 no longer asks for that kind, so this row should be judged there.

Seed 1 let 1, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Draunbrook" at (320, -580): timber, street round green, 18 buildings, clanfolk, pine_upland
region settlement hamlet_2 "Ithenholt" at (0, 700): grain, green round green, 18 buildings, clanfolk, blossom_vale
region settlement hamlet_3 "Ulogard" at (400, 460): trade, green round shrine_close, 5 buildings, clanfolk, blossom_vale
region settlement hamlet_4 "Fenothas" at (-1720, 120): iron, street round forge_yard, 122 buildings, clanfolk, pine_upland
region settlement hamlet_5 "Rosiador" at (2480, -2220): trade, green round well_square, 60 buildings, clanfolk, temperate_meadow
region settlement hamlet_6 "Varuford" at (-2200, -2540): cloth, street round green, 18 buildings, clanfolk, pine_upland
region settlement hamlet_7 "Draunbrook Landing" at (180, -700): fish, strand round well_square, 5 buildings, clanfolk, pine_upland
region settlement hamlet_8 "Draunbrook Cross" at (460, -660): trade, street round market, 5 buildings, clanfolk, pine_upland
region settlement hamlet_9 "Draunbrook Forge" at (420, -460): iron, strand round well_square, 6 buildings, clanfolk, pine_upland
region settlement hamlet_10 "Ithenholt Mill" at (120, 600): grain, cross round well_square, 5 buildings, clanfolk, blossom_vale
region settlement hamlet_11 "Fenothas Hearths" at (-1940, 200): timber, strand round timber_yard, 7 buildings, clanfolk, pine_upland
region settlement hamlet_12 "Rosiador Grange" at (2540, -2020): grain, street round fold, 7 buildings, clanfolk, temperate_meadow
region settlement hamlet_13 "Rosiador Pit" at (2680, -2280): stone, green round well_square, 7 buildings, clanfolk, blossom_vale
region settlement hamlet_14 "Varuford Hearths" at (-2300, -2380): timber, scatter round timber_yard, 5 buildings, clanfolk, taiga
FAIL IB0 New Journey, seed 1: no inn in 
TOWN INN BED: 0/1 passed
```

test_who_stands_where, whole:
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

test_we_settlement_sky, all rows:
```
PASS SS1 seed 1: fair: everybody by their own day  [12 people, 5 out at 11:00]
PASS SS10 seed 1: asked, they say what the weather will do  [There's rain in that wind. I'd say by evening, in six hours or so.]
FAIL SS3 seed 1: rain: the idle and the children are in, whoever works is out  [0 out, 0 of them idle]
FAIL SS11 seed 1: a plague: the sick, the idle and the children keep in, the rest go on  [1 out of 5, 3 sick, 0 out who should not be; 0 at noon]
PASS SS11 seed 1: and the sick walk like it  []
PASS SS11 seed 1: it is over: everybody by their own day  []
PASS SS2 seed 1: a storm: they leave one by one, and within two hours all are under a roof  [5 out as it breaks, 0 at 12:59]
PASS SS4 seed 1: it has passed: everybody where they would have been  []
PASS SS8 seed 1: the storm of the live sky reached them  [hard]
PASS SS6 seed 1: the drawn walk in, nobody is set down elsewhere  [fastest 1.90 m/s, at most 4 walking at once, 0 still out]
FAIL SS7 seed 1: a day later nobody walks in a second time  [-1.0]
PASS SS5 seed 1: come upon in a storm: they are in already  [hard]
PASS SS1 seed 4: fair: everybody by their own day  [12 people, 4 out at 11:00]
PASS SS10 seed 4: asked, they say what the weather will do  [It'll come down by evening, in six hours or so. The smoke's lying flat.]
FAIL SS3 seed 4: rain: the idle and the children are in, whoever works is out  [1 out, 1 of them idle]
FAIL SS11 seed 4: a plague: the sick, the idle and the children keep in, the rest go on  [1 out of 4, 1 sick, 0 out who should not be; 0 at noon]
PASS SS11 seed 4: and the sick walk like it  []
PASS SS11 seed 4: it is over: everybody by their own day  []
FAIL SS2 seed 4: a storm: they leave one by one, and within two hours all are under a roof  [3 out as it breaks, 0 at 12:59]
PASS SS4 seed 4: it has passed: everybody where they would have been  []
PASS SS8 seed 4: the storm of the live sky reached them  [hard]
PASS SS6 seed 4: the drawn walk in, nobody is set down elsewhere  [fastest 1.80 m/s, at most 3 walking at once, 0 still out]
FAIL SS7 seed 4: a day later nobody walks in a second time  [-1.0]
PASS SS5 seed 4: come upon in a storm: they are in already  [hard]
PASS SS9 no orphan nodes  [0]
test_we_settlement_sky: 18/25
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_who_stands_where | - | PASS | 191 | 3.2 | 0 | - | 45902487 |
| test_we_settlement_sky | - | RED (exit 1) | 192 | 3.2 | 0 | - | 45902487 |
| test_hamlet_hours | - | RED (exit 1) | 249 | 3.2 | 0 | - | 45902487 |
| test_town_inn_bed seed 1 let 1 | seed=1 let=1 | RED (exit 1) | 290 | 4.2 | 0 | - | 45902487 |
| test_town_inn_bed seed 2 let 1 | seed=2 let=1 | RED (exit 1) | 346 | 4.3 | 0 | - | 45902487 |
| test_town_inn_bed | - | PASS | 646 | 4.9 | 0 | 2 | 45902487 |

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

test_hamlet_hours, the failing lines:
```
  [FAIL] HH5 the beasts are seen to, morning and evening -- 2: s2 Osemar, plain day: 0 with them in the morning, 1 in the evening; s2 Osemar, winter day: 0 with them in the morning, 1 in the evening
SUMMARY 12 passed, 1 failed
```

test_town_inn_bed seed 1 let 1, the failing lines:
```
FAIL IB0 New Journey, seed 1: no inn in 
TOWN INN BED: 0/1 passed
```

test_town_inn_bed seed 2 let 1, the failing lines:
```
FAIL IB0 New Journey, seed 2: no inn in 
TOWN INN BED: 0/1 passed
```
