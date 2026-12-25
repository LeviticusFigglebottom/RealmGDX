# Result 1225_152208_weapons-quarteredge3_gt8 (final, 15:53 UTC, by GT8)
- branch: claude/prod-slopes-edges@d780be36; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_quarter_edge | PASS | 0 | 63 | 0 | 0 |
| test_settlement_doors | **FAIL** | 1 | 278 | 0 | 0 |

**test_quarter_edge** (rc=0, 63 s)
```
SUMMARY test_quarter_edge: 33 checks, 0 failed
```

**test_settlement_doors** (rc=1, 278 s)
```
FAIL seed 1: 52 of 53 have a clear way at knee height from the step before the door to the street
SUMMARY 29/30
(tail)
ok   seed 2: 240 of 240 home and inn spots are the door's threshold (not the planner's door in the yard)
ok   seed 2: 128 of 128 walks home or to the inn pass the step before the door last
ok   seed 2: at 03:00 all 66 are indoors
-- region off
ok   region off: no doors
ok   region off: no settlement crowd
SETTLEMENT DOORS: 1 FAILED
SUMMARY 29/30
```

**Taken by GT8, 15:24 UTC: test_quarter_edge, test_settlement_doors.** What is not named here is not mine.

**The house is settlement_hamlet_2_b1 of seed 1: a `prop bench` at (-543.125, -298.5) stands 0.4 m into the way** from its door (-542.19, 25.19, -296.66) to the street; outside step (-542.19, 24.75, -297.87), going straight out is blocked too. (From a copy of the test on d780be36 that prints all it finds but "the doorway is shut"; not pushed.) The test itself hides it: it prints only the first six lines, and those are the shut doorways.

