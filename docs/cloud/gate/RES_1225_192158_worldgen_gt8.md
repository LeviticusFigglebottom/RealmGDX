# Result 1225_192158_worldgen_gt8 (final, 20:33 UTC, by GT8)
- branch: claude/prod-worldgen-shapes-ten@34aef738; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| overlaps_daggerfall_classic | PASS | 0 | 835 | 0 | 0 |
| overlaps_dark_age | PASS | 0 | 779 | 0 | 0 |
| overlaps_free_cities | PASS | 0 | 766 | 0 | 0 |
| test_every_script_loads | PASS | 0 | 139 | 0 | 0 |
| test_hamlets_whole | **FAIL** | 1 | 109 | 0 | 0 |
| test_quarter_edge | PASS | 0 | 67 | 0 | 0 |
| test_quarters_seeds_1_2 | PASS | 0 | 157 | 0 | 0 |
| test_quarters_seeds_5_7 | PASS | 0 | 173 | 0 | 0 |
| test_quarters_seeds_9_10 | **FAIL** | 1 | 181 | 0 | 0 |
| test_settlement_doors | **FAIL** | 1 | 172 | 0 | 0 |
| test_settlement_planner | PASS | 0 | 383 | 0 | 0 |

**overlaps_daggerfall_classic** (rc=0, 835 s)
```
```

**overlaps_dark_age** (rc=0, 779 s)
```
```

**overlaps_free_cities** (rc=0, 766 s)
```
```

**test_every_script_loads** (rc=0, 139 s)
```
```

**test_hamlets_whole** (rc=1, 109 s)
```
FAIL the audit finds no fault in any of them ["5 frozen hamlet_1: hamlet_1 square: roadside_well stands in the way to a stall at (-185.5, -572.5)", "5 hot hamlet_1: hamlet_1 square: village_well stands in the way to a stall at (-185.5, -572.5)", "5 hot hamlet_3: hamlet_3 square: roadside_well stands in the way to a stall at (513.5, 6.5)"]
SUMMARY 1 FAILED
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

ok   45 places with 310 homes, seeds [1, 2, 4, 5, 6], climates ["temperate", "frozen", "hot"]
ok   no home stands outside its place's outline []
FAIL the audit finds no fault in any of them ["5 frozen hamlet_1: hamlet_1 square: roadside_well stands in the way to a stall at (-185.5, -572.5)", "5 hot hamlet_1: hamlet_1 square: village_well stands in the way to a stall at (-185.5, -572.5)", "5 hot hamlet_3: hamlet_3 square: roadside_well stands
SUMMARY 1 FAILED
```

**test_quarter_edge** (rc=0, 67 s)
```
SUMMARY test_quarter_edge: 35 checks, 0 failed
```

**test_quarters_seeds_1_2** (rc=0, 157 s)
```
```

**test_quarters_seeds_5_7** (rc=0, 173 s)
```
```

**test_quarters_seeds_9_10** (rc=1, 181 s)
```
FAIL seed 9 hamlet_2: no fault ["door hamlet_2: lamp_fen at (-533.0, -217.5) blocks the door of settlement_hamlet_2_b2", "hamlet_2 quarter q0 farmyard: its middle is a water_trough, not its shepherd_fold"]
(tail)
ok   seed 10 hamlet_2: no fault []
ok   seed 10 hamlet_2: a field begins 1.6 m from the road
ok   seed 10 hamlet_2: a field begins 1.6 m from the road
ok   seed 10 hamlet_2: a field begins 1.6 m from the road
ok   seed 10 hamlet_3 is one quarter: ["pit_head, climb"]
ok   seed 10 hamlet_3: no fault []
ok   2 farms have 6 fields
QUARTERS: 1 FAILED
```

**test_settlement_doors** (rc=1, 172 s)
```
FAIL seed 1: 52 of 53 have a clear way at knee height from the step before the door to the street
SUMMARY 15/16
(tail)
ok   seed 1: 241 of 241 home and inn spots are the door's threshold (not the planner's door in the yard)
ok   seed 1: 134 of 134 walks home or to the inn pass the step before the door last
ok   seed 1: at 03:00 all 66 are indoors
-- region off
ok   region off: no doors
ok   region off: no settlement crowd
SETTLEMENT DOORS: 1 FAILED
SUMMARY 15/16
```

**test_settlement_planner** (rc=0, 383 s)
```
SUMMARY 23/23
```

**Taken by GT8, 19:26 UTC: test_every_script_loads, test_settlement_doors, test_settlement_planner, test_hamlets_whole, test_quarter_edge, test_quarters (three runs), and the count of house_overlaps.** What is not named here is not mine.

**test_hamlets_whole, its red in full:**
```
ok   45 places with 310 homes, seeds [1, 2, 4, 5, 6], climates ["temperate", "frozen", "hot"]
ok   no home stands outside its place's outline []
FAIL the audit finds no fault in any of them ["5 frozen hamlet_1: hamlet_1 square: roadside_well stands in the way to a stall at (-185.5, -572.5)", "5 hot hamlet_1: hamlet_1 square: village_well stands in the way to a stall at (-185.5, -572.5)", "5 hot hamlet_3: hamlet_3 square: roadside_well stands in the way to a stall at (513.5, 6.5)"]
SUMMARY 1 FAILED
```

**test_settlement_doors (seeds=1) 15 of 16; the three lines:**
```
       settlement_hamlet_2_b1: the way to the street is blocked at (-542.1428, 25.35, -298.2188) (0.4 m out of 3.3; door (-542.1875, 25.1875, -296.6562), outside (-542.1875, 24.75, -297.8687), sill 0.44 m over the ground)
           straight out 2.5 m, then to the street: blocked too
           what stands there: nothing of the dressing within 1.5 m; the collider: prop bench at (-543.125, -298.5)
ok   seed 1: 53 homes and inns, 53 with the grown prefab's doorway (walk-in); the planner door was up to 3.6 m off it
FAIL seed 1: 52 of 53 have a clear way at knee height from the step before the door to the street
```
**test_quarters: seeds 1,2 and 5,7 green; seeds 9,10 one red:**
```
FAIL seed 9 hamlet_2: no fault ["door hamlet_2: lamp_fen at (-533.0, -217.5) blocks the door of settlement_hamlet_2_b2", "hamlet_2 quarter q0 farmyard: its middle is a water_trough, not its shepherd_fold"]
```

**house_overlaps (seeds 1 to 6, revs 2 and 3), what has run; no overlap is named in any of them:**
```
OVERLAPS daggerfall_classic rev 2: 0 pairs among 1349 houses
OVERLAPS daggerfall_classic rev 3: 0 pairs among 1360 houses
OVERLAPS dark_age rev 2: 0 pairs among 886 houses
OVERLAPS dark_age rev 3: 0 pairs among 869 houses
OVERLAPS free_cities rev 2: 0 pairs among 1619 houses
OVERLAPS free_cities rev 3: 0 pairs among 1752 houses
```
**FREE: the presets not in this list, not begun by GT8** (the owner's pause).

