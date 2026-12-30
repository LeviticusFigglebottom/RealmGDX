# Result 1230_193129_worldgen_gt3 (final, 19:54 UTC, by GT3)
- branch: claude/prod-worldgen-four-try9 @ 6284501fc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Mine:** test_quarter_edge_places, test_settlement_dress, test_hamlets_whole and zz_plan_dump. The other two are GT14's.

**zz_plan_dump: 15 plans (s:1, s:2, s:4), SCRIPT ERROR lines: 0.** The archive: branch `claude/cloud-gt3-plans`, `docs/cloud/gate/files/plans_1230_193129.tar.gz`. The lines with "  D ", "  A ", DUMP and TIME, uncut:

```
DUMP s:1:x settlement_hamlet_1  hamlet of clanfolk, 6 houses, 1 quarters, ruled by -, river 85 m, water 92 m, walls 0, wealth 2
DUMP s:1:x settlement_hamlet_2  hamlet of clanfolk, 6 houses, 1 quarters, ruled by -, river 351 m, water 999 m, walls 0, wealth 0
DUMP s:1:x settlement_hamlet_3  hamlet of imperial, 6 houses, 1 quarters, ruled by -, river 39 m, water 39 m, walls 0, wealth 2
DUMP s:1:x settlement_hamlet_4  hamlet of hedgefolk, 5 houses, 1 quarters, ruled by -, river 672 m, water 999 m, walls 0, wealth 2
DUMP s:1:x settlement_hamlet_5  hamlet of hedgefolk, 5 houses, 1 quarters, ruled by -, river 221 m, water 999 m, walls 0, wealth 1
TIME 105326 ms
  D q0: open at (-500.7, 440.2)
DUMP s:2:x settlement_hamlet_1  hamlet of hedgefolk, 5 houses, 1 quarters, ruled by -, river 300 m, water 356 m, walls 0, wealth 2
DUMP s:2:x settlement_hamlet_2  hamlet of fenfolk, 6 houses, 1 quarters, ruled by -, river 359 m, water 300 m, walls 0, wealth 2
DUMP s:2:x settlement_hamlet_3  hamlet of clanfolk, 7 houses, 1 quarters, ruled by -, river 293 m, water 791 m, walls 0, wealth 0
DUMP s:2:x settlement_hamlet_4  hamlet of clanfolk, 7 houses, 1 quarters, ruled by -, river 121 m, water 999 m, walls 0, wealth 1
DUMP s:2:x settlement_hamlet_5  hamlet of clanfolk, 6 houses, 1 quarters, ruled by -, river 2319 m, water 999 m, walls 0, wealth 1
TIME 104176 ms
  D q0: nobody comes from its middle to the way in at (532.0, 60.1)
DUMP s:4:x settlement_hamlet_1  hamlet of steppe_riders, 7 houses, 1 quarters, ruled by -, river 88 m, water 88 m, walls 0, wealth 1
DUMP s:4:x settlement_hamlet_2  hamlet of forgefolk, 5 houses, 1 quarters, ruled by -, river 599 m, water 999 m, walls 0, wealth 0
DUMP s:4:x settlement_hamlet_3  hamlet of hedgefolk, 6 houses, 1 quarters, ruled by -, river 43 m, water 43 m, walls 0, wealth 2
DUMP s:4:x settlement_hamlet_4  hamlet of imperial, 7 houses, 1 quarters, ruled by -, river 902 m, water 999 m, walls 0, wealth 2
DUMP s:4:x settlement_hamlet_5  hamlet of hearthfolk, 7 houses, 1 quarters, ruled by -, river 2937 m, water 999 m, walls 0, wealth 1
TIME 119222 ms
```

**test_settlement_dress: one row red, seed 2, 1 breach** (3 in 1230_162503): `q0: open at (-500.7, 440.2)` is left. The same place stands in the "  D " lines above, and s:4 has "nobody comes from its middle to the way in at (532.0, 60.1)".

**test_hamlets_whole: green. test_quarter_edge_places: QP1 red, 5 faults** (10 in 1230_162503 and 1230_164551):

```
FAIL QP1 50 quarters, 33 with a line, 4796 m of it, 77 ways in, 25 open on a side; 5 faults: seed 2 q0: open at (-500.7, 440.2); seed 4 q0: nobody comes from its middle to the way in at (532.0, 60.1); seed 7 q0: nobody comes from its middle to the way in at (650.0, -193.6); seed 7 q0: nobody comes from its middle to the way in at (645.5, -196.9); seed 7 q0: nobody comes from its middle to the way in at (641.1, -201.4)
```

2 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_hamlets_whole | PASS | 485 | 3.2 | 3 |
| test_quarter_edge_places | **red** | 864 | 3.3 | 3 |
| test_settlement_dress | **red** | 416 | 3.2 | 2 |
| zz_plan_dump.part1 | PASS | 379 | 3.2 | 2 |

test_quarter_edge_places:
```
FAIL QP1 50 quarters, 33 with a line, 4796 m of it, 77 ways in, 25 open on a side; 5 faults: seed 2 q0: open at (-500.7, 440.2); seed 4 q0: nobody comes from its middle to the way in at (532.0, 60.1); seed 7 q0: nobody comes from its middle to the way in at (650.0, -193.6); seed 7 q0: nobody comes from its middle to the way in at (645.5, -196.9); seed 7 q0: nobody comes from its middle to the way 
```

test_settlement_dress:
```
FAIL seed 2: the rule holds on 5 settlements (1 breaches)
SETTLEMENT DRESS: 1 FAILED
```
