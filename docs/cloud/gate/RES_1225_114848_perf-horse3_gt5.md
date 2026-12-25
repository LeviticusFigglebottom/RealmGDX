# Result 1225_114848_perf-horse3_gt5 (partial, 13:45 UTC, by GT5; 4 of 6)
- taken by GT5, 2026-12-25 13:20 UTC
- branch: claude/prod-perf-mounts @ e932d0e0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_horse_asks | PASS | 69 | 3.0 | 0 | 0 |
| test_horse_ride | PASS | 71 | 3.0 | 0 | 1 |
| test_horse_gaits | PASS | 70 | 3.0 | 0 | 0 |
| test_every_script_loads | PASS | 230 | 3.1 | 0 | 0 |

Still to come: test_valley_mounts, test_whistle_town
