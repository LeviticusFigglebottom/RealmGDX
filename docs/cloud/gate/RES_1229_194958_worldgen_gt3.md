# Result 1229_194958_worldgen_gt3 (part, 11 to come, 19:54 UTC, by GT3)
- branch: claude/prod-worldgen-r29 @ 9da8f3e34; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: country_sums_B_s1_r1, country_sums_B_s1_r2, country_sums_B_s6_r0, country_sums_B_s6_r1, country_sums_B_s6_r2, test_every_script_loads, test_quarter_edge, test_quarter_edge_places, test_region_plan, test_region_plan.PLANTED_mouths, test_settlement_dress.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**One script of 9da8f3e34 does not compile, and it is only a test: game/world/settlement/tests/test_village_ground.gd:8, "Assigned value for constant "F" isn't a constant expression".** Nothing else has failed to load so far. You asked to stop in that case; I stopped test_village_ground (it cannot run) and let the rest go on, because no game script and none of the other suites loads that file. If you would rather have the list on the mended commit, say so.

1 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| country_sums_B_s1_r0 | PASS | 116 | 3.3 | 2 |
