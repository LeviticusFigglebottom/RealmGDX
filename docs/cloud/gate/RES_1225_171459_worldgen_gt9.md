# Result 1225_171459_worldgen_gt9 (complete, by GT9)
- branch: claude/prod-worldgen-shapes-ten @ 455075e3; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 7 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 18:25 UTC: test_quarter_edge_places, test_settlement_dress.** What is not named here is free.

**test_settlement_doors, seed 1, is 52 of 53 on 455075e3 as well.** The door's name is not in the suite's print: in `_seed` the last `else:` hangs on `if kind == "inn"`, not on the open-way ray, so every house writes "the doorway is shut" (false: 53 of 53 are open), and those lines fill the six that are printed. A copy that prints only the blocked ways is running here; the name follows.
test_settlement_audit and test_settlement_city not begun here, free again (19:05 UTC): batch 10's gate comes first.

**The door is named (455075e3, seed 1): settlement_hamlet_2_b1.** Its way is blocked at (-542.14, 25.35, -298.22), 0.4 m out of 3.3, by a **bench** (prop at (-543.125, -298.5)); door (-542.19, 25.19, -296.66), outside step (-542.19, 24.75, -297.87); straight out 2.5 m and then to the street is blocked too. The probe was a local copy of the suite that prints only the blocked ways; nothing was pushed to your branch.

test_quarter_edge_places: QP1 and QP3 red on 455075e3 (22 faults on 30 quarters; 8 bare plots), lines whole below. Not compared with a base: the hamlets as quarters are this branch's own.

```
FAIL QP1 30 quarters, 23 with a line, 3734 m of it, 60 ways in, 21 open on a side; 22 faults: seed 3 settlement_hamlet_2: q0: street 0 crosses its edge at (-222.5, -537.4) and is no way in; seed 3 q0: nobody comes from its middle to the way in at (-188.0, -533.1); seed 3 q0: open at (259.7, -604.3); seed 5 q0: nobody comes from its middle to the way in at (-117.2, -620.4); seed 5 q0: nobody comes from its middle to the way in at (-112.1, -604.3); seed 5 q0: nobody comes from its middle to the way in at (520.1, -448.6); seed 5 q0: nobody comes from its middle to the way in at (531.5, -459.0); seed 5 q0: nobody comes from its middle to the way in at (499.3, -453.4); seed 5 q0: nobody comes from its middle to the way in at (503.7, -444.5); seed 5 q0: nobody comes from its middle to the way in at (508.2, -435.6); seed 6 q0: nobody comes from its middle to the way in at (280.1, -481.1); seed 6 q0: nobody comes from its middle to the way in at (268.8, -488.9); seed 8 settlement_hamlet_1: q0: no way in; seed 8 q0: open at (-73.5, 610.5); seed 9 q0: nobody comes from its middle to the way in at (-157.4, 562.1); seed 9 q0: nobody comes from its middle to the way in at (-154.7, 581.0); seed 9 q0: nobody comes from its middle to the way in at (-153.5, 582.3); seed 9 q0: nobody comes from its middle to the way in at (-144.5, 582.8); seed 10 q0: open at (-27.1, 725.4); seed 10 q0: nobody comes from its middle to the way in at (-76.5, -764.0); seed 10 q0: nobody comes from its middle to the way in at (-68.6, -767.1); seed 10 q0: nobody comes from its middle to the way in at (-55.9, -778.8)
FAIL QP3 8 breaches of the dressing's rule: seed 3 settlement_hamlet_3: the plot of settlement_hamlet_3_b2 is bare (0 pieces); seed 4 settlement_hamlet_1: the plot of settlement_hamlet_1_b1 is bare (0 pieces); seed 4 settlement_hamlet_2: the plot of settlement_hamlet_2_b4 is bare (0 pieces); seed 4 settlement_hamlet_2: the plot of settlement_hamlet_2_b5 is bare (0 pieces); seed 7 settlement_hamlet_3: the plot of settlement_hamlet_3_b3 is bare (0 pieces); seed 8 settlement_hamlet_3: the plot of settlement_hamlet_3_b3 is bare (0 pieces); seed 8 settlement_hamlet_3: the plot of settlement_hamlet_3_b6 is bare (0 pieces); seed 9 settlement_hamlet_3: the plot of settlement_hamlet_3_b3 is bare (0 pieces)
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 455075e3 | pass | 118 | 3.2 | 0 |
| test_quarters -- seeds=1,2,3,4,5,6,8 | 455075e3 | pass | 277 | 3.3 | 0 |
| test_quarters -- seeds=9,10,11,12,13,14 | 455075e3 | **FAIL** rc=1 | 213 | 3.3 | 0 |
| test_quarters -- seeds=15,16,17,18,19,20 | 455075e3 | **FAIL** rc=1 | 209 | 3.2 | 0 |
| test_settlement_doors [--fixed-fps 60] | 455075e3 | **FAIL** rc=1 | 211 | 6.1 | 0 |
| test_quarter_edge | 455075e3 | pass | 54 | 3.2 | 0 |
| test_post_rail | 455075e3 | pass | 94 | 4.1 | 0 |
| test_settlement_planner | 455075e3 | **FAIL** rc=1 | 321 | 3.2 | 0 |
| test_region_plan | 455075e3 | **FAIL** rc=1 | 68 | 3.2 | 0 |
| test_hamlets_whole | 455075e3 | **FAIL** rc=1 | 112 | 3.2 | 0 |
| test_quarter_edge_places | 455075e3 | **FAIL** rc=1 | 353 | 3.3 | 0 |
| test_settlement_dress | 455075e3 | pass | 100 | 3.2 | 0 |

test_quarters -- seeds=1,2,3,4,5,6,8 @ 455075e3, lines asked for:
```
ok   seed 8 hamlet_2 is one quarter: ["landing, bank"]
```

**test_quarters -- seeds=9,10,11,12,13,14** @ 455075e3 (rc=1, 213 s)
```
FAIL seed 9 hamlet_1: no fault ["hamlet_1 square: log_pile at (455.25, -533.75) stands alone, 3.8 m from any way"]
FAIL seed 12 hamlet_1: no fault ["hamlet_1 square: log_pile at (-479.75, 196.375) stands alone, 3.8 m from any way"]
FAIL seed 13 hamlet_1: no fault ["hamlet_1 quarter: a farm without a field"]
FAIL seed 14 hamlet_1: no fault ["hamlet_1 square: log_pile at (-181.875, -577.0) stands alone, 4.1 m from any way"]
FAIL seed 14 hamlet_3: no fault ["hamlet_3 quarter q0 posting_yard: its middle is a notice_board, not its hitching_rail"]
QUARTERS: 5 FAILED
```

test_quarters -- seeds=9,10,11,12,13,14 @ 455075e3, lines asked for:
```
ok   seed 14 hamlet_2 is one quarter: ["landing, bank"]
```

**test_quarters -- seeds=15,16,17,18,19,20** @ 455075e3 (rc=1, 209 s)
```
FAIL seed 15 hamlet_2: no fault ["hamlet_2 square: log_pile at (-16.625, -567.875) stands alone, 4.3 m from any way"]
FAIL seed 16 hamlet_1: no fault ["hamlet_1 square: log_pile at (625.75, -233.5) stands alone, 3.1 m from any way"]
FAIL seed 19 hamlet_2: no fault ["hamlet_2 square: log_pile at (-632.875, -767.875) stands alone, 4.6 m from any way"]
QUARTERS: 3 FAILED
```

test_quarters -- seeds=15,16,17,18,19,20 @ 455075e3, lines asked for:
```
ok   seed 17 hamlet_3 is one quarter: ["landing, bank"]
ok   seed 19 hamlet_1 is one quarter: ["landing, bank"]
```

**test_settlement_doors [--fixed-fps 60]** @ 455075e3 (rc=1, 211 s)
```
FAIL seed 1: 52 of 53 have a clear way at knee height from the step before the door to the street
SETTLEMENT DOORS: 1 FAILED
SUMMARY 29/30
```

**test_settlement_planner** @ 455075e3 (rc=1, 321 s)
```
FAIL planted: hamlets that string out along the road are found (1)
SETTLEMENT PLANNER: 1 FAILED
SUMMARY 22/23
```

**test_region_plan** @ 455075e3 (rc=1, 68 s)
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 7f7519b5e9e13d8eb07b1a9f0089432776201b4a0bc3d0ba1c0ea9a2a361752c got bd7a492d34e195864d36191180ebcf75f9ec1d1f2f04f1ca097d13ed49f4f885
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 1a0539cec79ce5c34a74ca0109cd9c1d1ac53be061ae8a744bfb34d40679207f got 4ab0006351443f0eede93e9196c97d634f0f81f3aae801dcbd7a61b9e3a397e8
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected d1fe8c2ece2bb485c3743d09ce2bd378985df16ef0fc7c6ee33fd98727726eaa got 200c384720810c89c997557da5ab186ff9547ebbf592827917e16911ba9cef5a
```

**test_hamlets_whole** @ 455075e3 (rc=1, 112 s)
```
FAIL the audit finds no fault in any of them ["1 temperate hamlet_1: hamlet_1 square: 1 scraps of grass on its green, the greatest 2 m2", "1 temperate hamlet_2: hamlet_2 square: 2 scraps of grass on its green, the greatest 3 m2", "1 frozen hamlet_1: hamlet_1 square: 1 scraps of grass on its green, the greatest 2 m2", "1 frozen hamlet_2: hamlet_2 square: 1 scraps of grass on its green, the greatest 4 m2", "1 hot hamlet_2: hamlet_2 square: 1 scraps of grass on its green, the greatest 4 m2", "1 hot hamlet_3: hamlet_3 square: 1 scraps of grass on its green, the greatest 2 m2", "4 frozen hamlet_1: 
SUMMARY 1 FAILED
```

**test_quarter_edge_places** @ 455075e3 (rc=1, 353 s)
```
FAIL QP1 30 quarters, 23 with a line, 3734 m of it, 60 ways in, 21 open on a side; 22 faults: seed 3 settlement_hamlet_2: q0: street 0 crosses its edge at (-222.5, -537.4) and is no way in; seed 3 q0: nobody comes from its middle to the way in at (-188.0, -533.1); seed 3 q0: open at (259.7, -604.3); seed 5 q0: nobody comes from its middle to the way in at (-117.2, -620.4); seed 5 q0: nobody comes from its middle to the way in at (-112.1, -604.3); seed 5 q0: nobody comes from its middle to the way in at (520.1, -448.6); seed 5 q0: nobody comes from its middle to the way in at (531.5, -459.0); s
FAIL QP3 8 breaches of the dressing's rule: seed 3 settlement_hamlet_3: the plot of settlement_hamlet_3_b2 is bare (0 pieces); seed 4 settlement_hamlet_1: the plot of settlement_hamlet_1_b1 is bare (0 pieces); seed 4 settlement_hamlet_2: the plot of settlement_hamlet_2_b4 is bare (0 pieces); seed 4 settlement_hamlet_2: the plot of settlement_hamlet_2_b5 is bare (0 pieces); seed 7 settlement_hamlet_3: the plot of settlement_hamlet_3_b3 is bare (0 pieces); seed 8 settlement_hamlet_3: the plot of settlement_hamlet_3_b3 is bare (0 pieces); seed 8 settlement_hamlet_3: the plot of settlement_hamlet_
SUMMARY test_quarter_edge_places: 2 failed
```
