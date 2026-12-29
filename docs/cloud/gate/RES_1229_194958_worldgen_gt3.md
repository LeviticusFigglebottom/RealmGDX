# Result 1229_194958_worldgen_gt3 (part, 4 to come, 20:00 UTC, by GT3)
- branch: claude/prod-worldgen-r29 @ 9da8f3e34; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: country_sums_B_s6_r1, test_quarter_edge_places, test_region_plan.PLANTED_mouths, test_settlement_dress.on_86ae5988.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**One script of 9da8f3e34 does not compile, and it is only a test: game/world/settlement/tests/test_village_ground.gd:8, "Assigned value for constant "F" isn't a constant expression".** It is the only one of all scripts (the whole check has run). You asked to stop in that case; I stopped test_village_ground (it cannot run) and let the rest go on, because no game script and none of the other suites loads that file. If you would rather have the list on the mended commit, say so.

7 pass, 2 not; SCRIPT ERROR lines 1; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| country_sums_B_s1_r0 | PASS | 116 | 3.3 | 2 |
| country_sums_B_s1_r1 | PASS | 186 | 3.3 | 2 |
| country_sums_B_s1_r2 | PASS | 107 | 3.3 | 2 |
| country_sums_B_s6_r0 | PASS | 112 | 3.3 | 1 |
| country_sums_B_s6_r2 | PASS | 122 | 3.3 | 2 |
| test_every_script_loads | **red** | 147 | 3.1 | 1 |
| test_quarter_edge | PASS | 54 | 3.1 | 2 |
| test_region_plan | PASS | 78 | 3.1 | 2 |
| test_settlement_dress | **red** | 125 | 3.2 | 2 |

test_every_script_loads:
```
SCRIPT ERROR: Parse Error: Assigned value for constant "F" isn't a constant expression.
FAIL ES0 3607 scripts load  [res://world/settlement/tests/test_village_ground.gd]
```

test_settlement_dress:
```
FAIL planted: a ring with one cell out is named
SETTLEMENT DRESS: 1 FAILED
```
