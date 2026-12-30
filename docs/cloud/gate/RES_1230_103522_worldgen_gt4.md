# Result 1230_103522_worldgen_gt4 (final)
- branch: claude/prod-country-b11; run on 7d0542fe, 908d1d16, 908dtry; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 15 pass, 6 not green; SCRIPT ERROR 3

**FINAL, points 1 to 4 on 908d1d163f (point 5 is GT11b's).**
1. test_every_script_loads: green.
2. The old journeys: **0 differing** on both seeds.
3. The new suite: ten of twelve seeds clean; **seed 9 has three faults, seed 11 two** (on A they had 15 and 8).
4. test_falls_rim, test_region_plan, test_region_callers, test_rock_bars: green. **test_village_ground: red by a slip in the test, one line cures it (tried).**

**Point 2: 0 differing, none only on A or only on B, both seeds.** Seed 1: 10,093 sums on each (number 0: 2431, 1: 5031, 2: 2631). Seed 6: 9733 on each (1632, 6232, 1869). Run with pages=0 ground=3, as asked.

**Point 3: twelve seeds, ten without a fault, 9 and 11 with five faults between them** (seed 5 has its known OPEN line; JC2's four planted ones were told in all four runs).
- **FAIL JC1 seed 9, country 3, 3 faults:** "settlement_hamlet_2: the inn settlement_hamlet_2_b6 has no hitching rail"; "settlement_hamlet_2: the plot of settlement_hamlet_2_b65 is bare (0 pieces)"; "settlement_hamlet_2 way hamlet_2: no paving 15 m inside the gate at (-580, -240)".
- **FAIL JC1 seed 11, country 3, 2 faults:** "settlement_hamlet_1: the plot of settlement_hamlet_1_b29 is bare (0 pieces)"; "settlement_hamlet_1 wall hamlet_1: two pieces overlap at (298, -576)".
- ok JC1: seeds 1, 2, 3, 4, 5, 6, 7, 8, 10, 12, each 3 places, 0 faults.
- **On A (7d0542feb, the suite copied in) the same two seeds are worse: seed 9 has 15 faults, now 3; seed 11 has 8, now 2.** So the three commits mended 18 and these five are left. Older for certain, there on A too: seed 9's inn b6 without a rail; seed 11's plot b29 and the wall's overlap at (298, -576). Not known for seed 9's plot b65 and the missing paving at (-580, -240): the suite prints only the first twelve of the fifteen, and these two are not among them.

**Point 1: test_every_script_loads is green.** Point 5 is GT11b's.

**Point 4: all green but one, and that one by a slip in the test.** test_falls_rim, test_region_plan, test_region_callers, test_rock_bars PASS.
- **test_village_ground is red, by the test itself:** the new planted row gives a place `pos` as Vector2 (`r2["pos"] = q`), PlaceSigns.way_of wants a Vector3: SCRIPT ERROR, and the planted fault is therefore not seen. **With `r2["pos"] = Vector3(q.x, (r["pos"] as Vector3).y, q.y)` in a copy of GT4 the suite is GREEN** (seed 6, the default; the planted way is seen). Seeds 1 and 3 with that line are green, seed 2 has only its known row left ("its green has 1 things by its trodden lines: ["bench_tree"]").

(`908dtry` is GT4's copy of 908d1d163f with that one line, nothing pushed.)

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| country_sums A seed 1 | -- seeds=1 revs=0,1,2 pages=0 ground=3 | PASS | 358 | 3.2 | 0 | - | 7d0542fe |
| country_sums B seed 1 | -- seeds=1 revs=0,1,2 pages=0 ground=3 | PASS | 337 | 3.2 | 0 | - | 908d1d16 |
| country_sums A seed 6 | -- seeds=6 revs=0,1,2 pages=0 ground=3 | PASS | 312 | 3.2 | 0 | - | 7d0542fe |
| country_sums B seed 6 | -- seeds=6 revs=0,1,2 pages=0 ground=3 | PASS | 340 | 3.2 | 0 | - | 908d1d16 |
| test_journey_countries SEEDS=1_2 | - | PASS | 392 | 3.2 | 0 | - | 908d1d16 |
| test_journey_countries SEEDS=5_6 | - | PASS | 339 | 3.2 | 0 | - | 908d1d16 |
| test_every_script_loads | - | PASS | 271 | 3.0 | 0 | - | 908d1d16 |
| test_journey_countries SEEDS=3_4_7_8 | - | PASS | 598 | 3.2 | 0 | - | 908d1d16 |
| test_journey_countries SEEDS=9_10_11_12 | - | RED (exit 1) | 601 | 3.3 | 0 | - | 908d1d16 |
| test_region_plan | - | PASS | 147 | 3.1 | 0 | - | 908d1d16 |
| test_falls_rim | - | PASS | 282 | 4.3 | 0 | - | 908d1d16 |
| test_region_callers | - | PASS | 233 | 4.1 | 0 | - | 908d1d16 |
| test_village_ground | - | RED (exit 1) | 217 | 3.3 | 1 | - | 908d1d16 |
| test_village_ground seed 1 | seed=1 | RED (exit 1) | 257 | 3.3 | 1 | - | 908d1d16 |
| test_village_ground seed 2 | seed=2 | RED (exit 1) | 248 | 3.3 | 1 | - | 908d1d16 |
| test_village_ground one line mended | - | PASS | 192 | 3.3 | 0 | - | 908dtry |
| test_rock_bars | - | PASS | 493 | 5.4 | 0 | - | 908d1d16 |
| test_village_ground one line mended seed 2 | seed=2 | RED (exit 1) | 163 | 3.3 | 0 | - | 908dtry |
| test_village_ground one line mended seed 3 | seed=3 | PASS | 252 | 3.3 | 0 | - | 908dtry |
| test_journey_countries on A SEEDS=9_11 | - | RED (exit 1) | 299 | 3.2 | 0 | - | 7d0542fe |
| test_village_ground one line mended seed 1 | seed=1 | PASS | 119 | 3.3 | 0 | - | 908dtry |

test_journey_countries SEEDS=9_10_11_12, the failing lines:
```
FAIL JC1 seed 9, country 3: 3 places, 3 faults ["settlement_hamlet_2: the inn settlement_hamlet_2_b6 has no hitching rail", "settlement_hamlet_2: the plot of settlement_hamlet_2_b65 is bare (0 pieces)", "settlement_hamlet_2 way hamlet_2: no paving 15 m inside the gate at (-580, -240)"]
FAIL JC1 seed 11, country 3: 3 places, 2 faults ["settlement_hamlet_1: the plot of settlement_hamlet_1_b29 is bare (0 pieces)", "settlement_hamlet_1 wall hamlet_1: two pieces overlap at (298, -576)"]
```

test_village_ground, the failing lines:
```
SCRIPT ERROR: Invalid type in function 'way_of' in base 'GDScript'. Cannot convert argument 3 from Vector2 to Vector3.
FAIL planted: a way laid as if nothing were tilled is seen: []
```

test_village_ground seed 1, the failing lines:
```
SCRIPT ERROR: Invalid type in function 'way_of' in base 'GDScript'. Cannot convert argument 3 from Vector2 to Vector3.
FAIL planted: a way laid as if nothing were tilled is seen: []
```

test_village_ground seed 2, the failing lines:
```
FAIL its green has 1 things by its trodden lines: ["bench_tree"]
SCRIPT ERROR: Invalid type in function 'way_of' in base 'GDScript'. Cannot convert argument 3 from Vector2 to Vector3.
FAIL planted: a way laid as if nothing were tilled is seen: []
```

test_village_ground one line mended seed 2, the failing lines:
```
FAIL its green has 1 things by its trodden lines: ["bench_tree"]
```

test_journey_countries on A SEEDS=9_11, the failing lines:
```
FAIL JC1 seed 9, country 3: 3 places, 15 faults ["settlement_hamlet_1: the inn settlement_hamlet_1_b6 has no hitching rail", "settlement_hamlet_1: the plot of settlement_hamlet_1_b12 is bare (0 pieces)", "settlement_hamlet_1: the plot of settlement_hamlet_1_b55 is bare (0 pieces)", "settlement_hamlet_1: the plot of settlement_hamlet_1_b61 is bare (0 pieces)", "settlement_hamlet_1: the plot of settlement_hamlet_1_b62 is bare (0 pieces)", "settlement_hamlet_2: the plot of settlement_hamlet_2_b6 is bare (0 pieces)", "settlement_hamlet_2: the inn settlement_hamlet_2_b6 has no hitching rail", "sett
FAIL JC1 seed 11, country 3: 3 places, 8 faults ["settlement_hamlet_1: the inn settlement_hamlet_1_b6 has no hitching rail", "settlement_hamlet_1: the plot of settlement_hamlet_1_b29 is bare (0 pieces)", "settlement_hamlet_1: the plot of settlement_hamlet_1_b51 is bare (0 pieces)", "settlement_hamlet_1: the plot of settlement_hamlet_1_b55 is bare (0 pieces)", "settlement_hamlet_2: the inn settlement_hamlet_2_b2 has no hitching rail", "settlement_hamlet_2: the plot of settlement_hamlet_2_b10 is bare (0 pieces)", "settlement_hamlet_2: the plot of settlement_hamlet_2_b13 is bare (0 pieces)", "set
```
