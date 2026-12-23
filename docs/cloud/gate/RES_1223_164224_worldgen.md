# Result 1223_164224_worldgen (final, 17:48 UTC, by GT3)
- branch: claude/pc-one-batch5 @ 78d49c980; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**All five suites are green on batch 5, 78d49c98:** test_every_script_loads, test_home_land, test_z_belorgard_fit, test_every_place_stands and test_every_place_stands_b. No SCRIPT ERROR, every one at its first run. From these suites nothing stands in the way of the trunk.

5 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: test_every_place_stands, test_every_place_stands_b, test_home_land, test_z_belorgard_fit

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_place_stands | PASS | 967 | 3.7 | 2 |
| test_every_place_stands_b | PASS | 1281 | 3.7 | 2 |
| test_every_script_loads | PASS | 97 | 2.2 | 3 |
| test_home_land | PASS | 883 | 3.7 | 3 |
| test_z_belorgard_fit | PASS | 791 | 3.2 | 3 |
