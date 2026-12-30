# Result 1230_183309_worldgen_gt3 (final, 18:56 UTC, by GT3)
- branch: claude/prod-worldgen-four-try8 @ 2b9c7832a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**zz_plan_dump: 20 plans (s:2, s:3, s:4, s:7), SCRIPT ERROR lines: 0.** The archive: branch `claude/cloud-gt3-plans`, `docs/cloud/gate/files/plans_1230_183309.tar.gz`. The lines with "  D ", "  A ", DUMP and TIME, uncut (the lines of a journey stand before its first DUMP; no "  A " line came):

```
  D q0: open at (-500.7, 440.2)
  D settlement_hamlet_3: q0: street 1 crosses its edge at (-626.6, -769.3) and is no way in
  D q0: open at (-627.7, -766.7)
DUMP s:2:x settlement_hamlet_1  hamlet of hedgefolk, 5 houses, 1 quarters, ruled by -, river 300 m, water 356 m, walls 0, wealth 2
DUMP s:2:x settlement_hamlet_2  hamlet of fenfolk, 6 houses, 1 quarters, ruled by -, river 359 m, water 300 m, walls 0, wealth 2
DUMP s:2:x settlement_hamlet_3  hamlet of clanfolk, 7 houses, 1 quarters, ruled by -, river 293 m, water 791 m, walls 0, wealth 0
DUMP s:2:x settlement_hamlet_4  hamlet of clanfolk, 7 houses, 1 quarters, ruled by -, river 121 m, water 999 m, walls 0, wealth 1
DUMP s:2:x settlement_hamlet_5  hamlet of clanfolk, 6 houses, 1 quarters, ruled by -, river 2319 m, water 999 m, walls 0, wealth 1
TIME 80900 ms
DUMP s:3:x settlement_hamlet_1  hamlet of imperial, 5 houses, 1 quarters, ruled by -, river 40 m, water 40 m, walls 0, wealth 1
DUMP s:3:x settlement_hamlet_2  hamlet of forgefolk, 5 houses, 1 quarters, ruled by -, river 431 m, water 999 m, walls 0, wealth 1
DUMP s:3:x settlement_hamlet_3  hamlet of clanfolk, 5 houses, 1 quarters, ruled by -, river 557 m, water 999 m, walls 0, wealth 1
DUMP s:3:x settlement_hamlet_4  hamlet of hearthfolk, 7 houses, 1 quarters, ruled by -, river 341 m, water 999 m, walls 0, wealth 2
DUMP s:3:x settlement_hamlet_5  hamlet of clanfolk, 6 houses, 1 quarters, ruled by -, river 2444 m, water 700 m, walls 0, wealth 1
TIME 77123 ms
  D q0: nobody comes from its middle to the way in at (532.0, 60.1)
DUMP s:4:x settlement_hamlet_1  hamlet of steppe_riders, 7 houses, 1 quarters, ruled by -, river 88 m, water 88 m, walls 0, wealth 1
DUMP s:4:x settlement_hamlet_2  hamlet of forgefolk, 5 houses, 1 quarters, ruled by -, river 599 m, water 999 m, walls 0, wealth 0
DUMP s:4:x settlement_hamlet_3  hamlet of hedgefolk, 6 houses, 1 quarters, ruled by -, river 43 m, water 43 m, walls 0, wealth 2
DUMP s:4:x settlement_hamlet_4  hamlet of imperial, 7 houses, 1 quarters, ruled by -, river 902 m, water 999 m, walls 0, wealth 2
DUMP s:4:x settlement_hamlet_5  hamlet of hearthfolk, 7 houses, 1 quarters, ruled by -, river 2937 m, water 999 m, walls 0, wealth 1
TIME 93947 ms
  D settlement_hamlet_2: q0: street 1 crosses its edge at (646.3, -195.9) and is no way in
  D settlement_hamlet_2: q0: street 1 crosses its edge at (640.8, -202.5) and is no way in
  D settlement_hamlet_2: q0: street 1 crosses its edge at (639.3, -196.6) and is no way in
  D q0: nobody comes from its middle to the way in at (650.0, -193.6)
  D q0: nobody comes from its middle to the way in at (642.5, -199.3)
  D q0: nobody comes from its middle to the way in at (641.1, -201.4)
DUMP s:7:x settlement_hamlet_1  hamlet of fenfolk, 5 houses, 1 quarters, ruled by -, river 30 m, water 30 m, walls 0, wealth 0
DUMP s:7:x settlement_hamlet_2  hamlet of fjordfolk, 5 houses, 1 quarters, ruled by -, river 712 m, water 999 m, walls 0, wealth 2
DUMP s:7:x settlement_hamlet_3  hamlet of steppe_riders, 7 houses, 1 quarters, ruled by -, river 626 m, water 999 m, walls 0, wealth 0
DUMP s:7:x settlement_hamlet_4  hamlet of imperial, 5 houses, 1 quarters, ruled by -, river 691 m, water 999 m, walls 0, wealth 1
DUMP s:7:x settlement_hamlet_5  hamlet of imperial, 7 houses, 1 quarters, ruled by -, river 2215 m, water 999 m, walls 0, wealth 0
TIME 93341 ms
```

**test_settlement_placement, each settlement with a fault and its lines, uncut:** (one fault now; four in 1230_164551 and 1230_162503: the three towns with too few stalls are cured)

```
       seed 1 hamlet_2 hearthfolk village: 23 buildings, misses { "street": 98, "taken": 6014, "relief": 177, "door": 1, "acre": 72 }, 1 faults
         hamlet_2 quarter: the common ground lies 2.21 m off its land at (-520.5065, 60.54122) (its land 18.71; pads (-523.5, 63.5) 0.0/1.5 wide at 18.00, (-519.8, 57.8) 2.2/0.0 wide at 16.56, (-519.5, 63.8) 2.2/0.0 wide at 16.08, (-520.0, 59.8) 2.2/0.0 wide at 16.64, (-520.2, 62.0) 2.2/0.0 wide at 16.45, (-520.2, 60.0) 2.2/0.0 wide at 16.69)
FAIL nothing loose, nothing askew: 1 faults { "hamlet_2": 1 }
SUMMARY 1 FAILED
```

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_settlement_placement | **red** | 397 | 3.2 | 2 |
| zz_plan_dump.part1 | PASS | 391 | 3.2 | 2 |

test_settlement_placement:
```
FAIL nothing loose, nothing askew: 1 faults { "hamlet_2": 1 }
SUMMARY 1 FAILED
```
