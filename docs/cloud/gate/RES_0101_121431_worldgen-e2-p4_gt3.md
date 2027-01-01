# Result 0101_121431_worldgen-e2-p4_gt3 (part, 4 to come, 12:38 UTC, by GT3)
- branch: claude/prod-worldgen-five-try49-p4 @ fdab99e19; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_quarters, test_seats, test_settlement_people, test_town_duties.** Whoever takes one of these: name it in your RES file, and it leaves this list.

```

```

**GT3 has test_hamlets_whole, test_settlement_people, test_seats, test_quarters, test_house_trades, test_town_duties**, the six GT4 left free, on fdab99e197. The whole output of each stands below as it ends.

**Every line, whole, of the runs that have ended:**

test_hamlets_whole
```
ok   75 places with 231 homes, seeds [1, 2, 4, 5, 6], climates ["temperate", "frozen", "hot"]
ok   no home stands outside its place's outline []
ok   the audit finds no fault in any of them []
SUMMARY PASS
```

test_house_trades
```
PASS HT7 70 trades, each with its room  [[]]
PASS HT1 old_empire:1: 172 homes have a trade of their quarter
PASS HT2 old_empire:1: 0 of them have one next door that does the same
PASS HT3 old_empire:1: Fenothas has 26 trades in 84 homes  [[]]
PASS HT4 old_empire:1: none too often  [[]]
PASS HT5 old_empire:1: a keeper in every house, 3 of 172 with nobody at its trade  [[]]
     Fenothas { "scribe": 6, "spice_seller": 4, "cloth_seller": 1, "scales_keeper": 4, "farrier": 2, "ploughman": 2, "wood_carver": 9, "rope_maker": 2, "spinner": 4, "painter": 1, "beekeeper": 2, "shepherd": 8, "carter": 6, "storyteller": 2, "herb_woman": 6, "baker_woman": 5, "dairy": 2, "cook": 1, "saddler": 4, "musician": 1, "thatcher": 2, "fish_smoker": 1, "healer": 2, "wheelwright": 1, "rug_weaver": 2, "stitcher": 4 }
PASS HT6 old_empire:1: twice the same
PASS P1 planted: a town of seamstresses is seen
PASS HT6 a country of number 3 has none
test_house_trades: PASS
```

2 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_hamlets_whole | PASS | 383 | 3.7 | 1 |
| test_house_trades | PASS | 138 | 3.7 | 1 |
