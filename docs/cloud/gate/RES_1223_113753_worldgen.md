# Result 1223_113753_worldgen (part, 6 to come, 12:30 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 5f10b7bcc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

Run on the branch's newer 5f10b7bc (1223_115723) instead of 77091d61, of which nothing had begun; test_home_land_climate stands in RES_1223_115723_worldgen.md.

4 pass, 1 not; SCRIPT ERROR 0; leaks at exit: test_two_journeys

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_biome_looks | **red** | 104 | 1.9 | 1 |
| test_config_live_world | PASS | 31 | 2.0 | 2 |
| test_preset_rules_reach | PASS | 65 | 2.0 | 2 |
| test_save_behind_play | PASS | 44 | 2.1 | 2 |
| test_two_journeys | PASS | 458 | 3.5 | 2 |

test_biome_looks:
```
FAIL border fen/deepwood: near monotone (worst step back 84 %)
FAIL: 30 passed, 1 failed
```
