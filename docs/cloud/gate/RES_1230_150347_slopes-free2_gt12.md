# Result 1230_150347_slopes-free2_gt12 (complete, by GT12, 15:35 UTC)
- branch: claude/prod-slopes-falls @ 7332e30932; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **0 pass, 2 not, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**test_falls_footing FF1, uncut:** 2 of 62,800 places round the falls still hold a man. Run once (the repeat was stopped: 13 minutes for a place that does not change).
```
FAIL-LIST (-69.0, 11.21971, -174.5) [(0.08, 0.12, 0.0) on floor false, hangs 0.0 s, way []] [(0.08, 0.12, -0.01) on floor false, hangs 0.0 s, way []] [(0.06, 0.13, -0.03) on floor false, hangs 0.2 s, way []] [(0.06, 0.13, -0.03) on floor false, hangs 0.2 s, way []] [(0.08, 0.12, 0.0) on floor false, hangs 0.0 s, way []] [(0.08, 0.12, -0.01) on floor false, hangs 0.0 s, way []] [(0.13, 0.22, 0.01) on floor false, hangs 0.0 s, way [(-67.91117, 11.45413, -175.4675)]] [(-0.43, 0.36, -0.32) on floor false, hangs 0.2 s, way []]
FAIL-LIST (-66.5, 2.377387, -163.75) [(0.11, 0.17, 0.07) on floor false, hangs 0.1 s, way []] [(0.12, 0.4, -0.32) on floor false, hangs 0.1 s, way []] [(0.12, 0.4, -0.32) on floor false, hangs 0.0 s, way []] [(0.12, 0.4, -0.32) on floor false, hangs 0.0 s, way []] [(0.12, 0.4, -0.32) on floor false, hangs 0.0 s, way []] [(0.12, 0.4, -0.32) on floor false, hangs 0.0 s, way []] [(0.04, 0.15, 0.04) on floor false, hangs 0.2 s, way []] [(0.12, 0.4, -0.32) on floor false, hangs 0.0 s, way []]
FAIL-LIST (-60.25, 7.230211, -152.25) [(0.66, 0.35, 0.0) on floor false, hangs 0.0 s, way []] [(0.66, 0.41, -0.16) on floor false, hangs 0.0 s, way []] [(-0.01, 0.61, -0.16) on floor false, hangs 0.0 s, way []] [(-0.16, 0.51, -0.16) on floor false, hangs 0.0 s, way []] [(-0.16, 0.5, 0.0) on floor false, hangs 0.0 s, way []] [(-0.16, 0.5, 0.66) on floor false, hangs 0.0 s, way []] [(-0.01, 0.59, 0.66) on floor false, hangs 0.0 s, way []] [(0.66, 0.39, 0.66) on floor false, hangs 0.0 s, way []]
FAIL-LIST (-60.0, 7.376039, -152.25) [(0.41, 0.81, 0.0) on floor false, hangs 0.0 s, way []] [(0.41, 0.83, -0.16) on floor false, hangs 0.0 s, way []] [(0.0, 0.62, -0.16) on floor false, hangs 0.0 s, way []] [(-0.41, 0.43, -0.16) on floor false, hangs 0.0 s, way []] [(-0.41, 0.42, 0.0) on floor false, hangs 0.0 s, way []] [(-0.41, 0.42, 0.66) on floor false, hangs 0.0 s, way []] [(0.0, 0.61, 0.66) on floor false, hangs 0.0 s, way []] [(0.41, 0.81, 0.66) on floor false, hangs 0.0 s, way []]
FAIL-LIST (-59.75, 7.499414, -152.25) [(0.16, 0.69, 0.0) on floor false, hangs 0.0 s, way []] [(0.16, 0.7, -0.16) on floor false, hangs 0.0 s, way []] [(0.0, 0.62, -0.16) on floor false, hangs 0.0 s, way []] [(-0.66, 0.3, -0.16) on floor false, hangs 0.0 s, way []] [(-0.66, 0.3, 0.0) on floor false, hangs 0.0 s, way []] [(-0.66, 0.29, 0.66) on floor false, hangs 0.0 s, way []] [(0.0, 0.6, 0.66) on floor false, hangs 0.0 s, way []] [(0.16, 0.68, 0.66) on floor false, hangs 0.0 s, way []]
FAIL FF1 2 of 62800 places round the falls hold a man [(-69.0, 11.21971, -174.5), (-66.5, 2.377387, -163.75)] (35 looked into); planted, a pit: 9 of 9
test_falls_footing: 1 FAILED
```
**test_plant_bodies PB6 planted:** the known fault of the test (STATUS_GT3, 29 December), not repeated:
```
FAIL PB6 planted: one shut in is seen to be held (5)
PLANT BODIES FAIL, 1 fails
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_falls_footing | 7332e309 | **FAIL** rc=1 | 797 | 4.9 | 0 | 1 |
| test_plant_bodies | 7332e309 | **FAIL** rc=1 | 765 | 3.1 | 0 | 2 |

**test_falls_footing** @ 7332e309 (rc=1, 797 s)
```
FAIL-LIST (-69.0, 11.21971, -174.5) [(0.08, 0.12, 0.0) on floor false, hangs 0.0 s, way []] [(0.08, 0.12, -0.01) on floor false, hangs 0.0 s, way []] [(0.06, 0.13, -0.03) on floor false, hangs 0.2 s, way []] [(0.06, 0.13, -0.03) on floor false, hangs 0.2 s, way []] [(0.08, 0.12, 0.0) on floor false, hangs 0.0 s, way []] [(0.08, 0.12, -0.01) on floor false, hangs 0.0 s, way []] [(0.13, 0.22, 0.01) on floor false, hangs 0.0 s, way [(-67.91117, 11.45413, -175.4675)]] [(-0.43, 0.36, -0.32) on floor 
FAIL-LIST (-66.5, 2.377387, -163.75) [(0.11, 0.17, 0.07) on floor false, hangs 0.1 s, way []] [(0.12, 0.4, -0.32) on floor false, hangs 0.1 s, way []] [(0.12, 0.4, -0.32) on floor false, hangs 0.0 s, way []] [(0.12, 0.4, -0.32) on floor false, hangs 0.0 s, way []] [(0.12, 0.4, -0.32) on floor false, hangs 0.0 s, way []] [(0.12, 0.4, -0.32) on floor false, hangs 0.0 s, way []] [(0.04, 0.15, 0.04) on floor false, hangs 0.2 s, way []] [(0.12, 0.4, -0.32) on floor false, hangs 0.0 s, way []]
FAIL-LIST (-60.25, 7.230211, -152.25) [(0.66, 0.35, 0.0) on floor false, hangs 0.0 s, way []] [(0.66, 0.41, -0.16) on floor false, hangs 0.0 s, way []] [(-0.01, 0.61, -0.16) on floor false, hangs 0.0 s, way []] [(-0.16, 0.51, -0.16) on floor false, hangs 0.0 s, way []] [(-0.16, 0.5, 0.0) on floor false, hangs 0.0 s, way []] [(-0.16, 0.5, 0.66) on floor false, hangs 0.0 s, way []] [(-0.01, 0.59, 0.66) on floor false, hangs 0.0 s, way []] [(0.66, 0.39, 0.66) on floor false, hangs 0.0 s, way []]
FAIL-LIST (-60.0, 7.376039, -152.25) [(0.41, 0.81, 0.0) on floor false, hangs 0.0 s, way []] [(0.41, 0.83, -0.16) on floor false, hangs 0.0 s, way []] [(0.0, 0.62, -0.16) on floor false, hangs 0.0 s, way []] [(-0.41, 0.43, -0.16) on floor false, hangs 0.0 s, way []] [(-0.41, 0.42, 0.0) on floor false, hangs 0.0 s, way []] [(-0.41, 0.42, 0.66) on floor false, hangs 0.0 s, way []] [(0.0, 0.61, 0.66) on floor false, hangs 0.0 s, way []] [(0.41, 0.81, 0.66) on floor false, hangs 0.0 s, way []]
FAIL-LIST (-59.75, 7.499414, -152.25) [(0.16, 0.69, 0.0) on floor false, hangs 0.0 s, way []] [(0.16, 0.7, -0.16) on floor false, hangs 0.0 s, way []] [(0.0, 0.62, -0.16) on floor false, hangs 0.0 s, way []] [(-0.66, 0.3, -0.16) on floor false, hangs 0.0 s, way []] [(-0.66, 0.3, 0.0) on floor false, hangs 0.0 s, way []] [(-0.66, 0.29, 0.66) on floor false, hangs 0.0 s, way []] [(0.0, 0.6, 0.66) on floor false, hangs 0.0 s, way []] [(0.16, 0.68, 0.66) on floor false, hangs 0.0 s, way []]
FAIL FF1 2 of 62800 places round the falls hold a man [(-69.0, 11.21971, -174.5), (-66.5, 2.377387, -163.75)] (35 looked into); planted, a pit: 9 of 9
test_falls_footing: 1 FAILED
```

**test_plant_bodies** @ 7332e309 (rc=1, 765 s)
```
FAIL PB6 planted: one shut in is seen to be held (5)
PLANT BODIES FAIL, 1 fails
```
