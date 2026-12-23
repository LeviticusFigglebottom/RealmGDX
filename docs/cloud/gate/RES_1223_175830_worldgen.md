# Result 1223_175830_worldgen (final, 18:19 UTC, by GT3)
- branch: claude/prod-worldgen-home @ cfd25f60b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**cfd25f60: all three suites are green.** test_biome_looks 325 of 325 (the planted snow fault bites now), test_biome_flora with both renewed pins (646e12a8.../11263 and f01f36db.../6244), test_every_script_loads.

3 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_biome_flora | PASS | 516 | 3.0 | 3 |
| test_biome_looks | PASS | 125 | 2.2 | 3 |
| test_every_script_loads | PASS | 160 | 2.2 | 3 |
