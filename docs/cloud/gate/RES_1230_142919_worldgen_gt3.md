# Result 1230_142919_worldgen_gt3 (final, 14:46 UTC, by GT3)
- branch: claude/prod-country-b11-mend @ b03e855c8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**tools/op_lint/op_lint.py on b03e855c80: ok.** "116 worker entries, 6033 functions reached, 0 open operators in 0 of them (and 2659 whole-number / and %)", baseline 0.
**All the names in the headless list that hold "earth":** test_earth_ground, test_dg_earth_e2e, and by the letter test_campcraft_hearth_integrated. They run here with test_every_script_loads.

**All five green on b03e855c80:** op_lint, test_every_script_loads, test_earth_ground, test_dg_earth_e2e, test_campcraft_hearth_integrated.


4 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: test_dg_earth_e2e

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_campcraft_hearth_integrated | PASS | 46 | 3.0 | 1 |
| test_dg_earth_e2e | PASS | 411 | 5.1 | 2 |
| test_earth_ground | PASS | 59 | 3.1 | 2 |
| test_every_script_loads | PASS | 186 | 3.0 | 2 |
