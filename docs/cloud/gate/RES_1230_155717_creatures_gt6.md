# Result 1230_155717_creatures_gt6 (part, 4 to come, by GT6)
- branch: claude/prod-creatures-measure @ 55456eca; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 4 to come**; SCRIPT ERROR lines: 2; leak or orphan lines: 0

taken by GT6: suites test_measure_roads, test_measure_fight_a, test_measure_fight_b, test_measure_fight_c, test_measure_fight_d, 15:59 UTC. **What is not named here is free.**

Measures and no tests: their MEASURE lines are marked FAIL so that they are shown, and stand whole below.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_measure_roads | 55456eca | **FAIL** rc=-9 | 309 | 3.4 | 2 |

**test_measure_roads** @ 55456eca (rc=-9, 309 s)
```
SCRIPT ERROR: Invalid call. Nonexistent function 'reset' in base 'Nil'.
[GT6: stopped, silent for 4 minutes after a SCRIPT ERROR]
```

test_measure_roads @ 55456eca, lines asked for:
```
(none printed)
```
