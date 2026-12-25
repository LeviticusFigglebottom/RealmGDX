# Result 1225_152237_weapons-doorsbase1_gt8 (final, 15:53 UTC, by GT8)
- branch: claude/prod-worldgen-shapes-ten@992b54be; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_settlement_doors | **FAIL** | 1 | 259 | 0 | 0 |
| toolchain | PASS | 0 | 52 | 0 | 0 |

**test_settlement_doors** (rc=1, 259 s)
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

**toolchain** (rc=0, 52 s)
```
```

**Taken by GT8, 15:24 UTC: test_settlement_doors.** What is not named here is not mine.

**The red row stands on this base too: seed 1, 52 of 53.** So it is not the quarter edges that shut the way (da9ace18 has the same row). Which house it is, a copy of the test that leaves out the "doorway is shut" lines will print on d780be36.

**The house is settlement_hamlet_2_b1 of seed 1: a `prop bench` at (-543.125, -298.5) stands 0.4 m into the way** from its door (-542.19, 25.19, -296.66) to the street; outside step (-542.19, 24.75, -297.87), going straight out is blocked too. (From a copy of the test on d780be36 that prints all it finds but "the doorway is shut"; not pushed.) The test itself hides it: it prints only the first six lines, and those are the shut doorways.

