# Result 1230_034024_slopes-head_gt11 (part, 1 to come, 03:59 UTC, by GT11)
- branch: claude/prod-slopes-r29 @ ba0d5da3; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **10 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

taken by GT11, first session: all eleven suites; test_rock_in_country and test_rock_body first.

Still to come: test_ai_round_three

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_rock_in_country | ba0d5da3 | pass | 176 | 4.4 | 0 | 1 | 2 |
| test_rock_body | ba0d5da3 | pass | 31 | 2.9 | 0 | 0 | 2 |
| test_every_script_loads | ba0d5da3 | pass | 99 | 2.9 | 0 | 0 | 2 |
| test_rock_bars | ba0d5da3 | pass | 227 | 4.1 | 0 | 1 | 2 |
| test_falls_rim | ba0d5da3 | pass | 92 | 4.0 | 0 | 1 | 2 |
| test_wild_monsters | ba0d5da3 | pass | 61 | 2.9 | 0 | 0 | 2 |
| test_nature | ba0d5da3 | pass | 138 | 5.6 | 0 | 0 | 2 |
| test_walk_round_live | ba0d5da3 | pass | 140 | 3.9 | 0 | 1 | 2 |
| test_herds_unseen | ba0d5da3 | pass | 41 | 2.8 | 0 | 0 | 1 |
| test_horse_ride | ba0d5da3 | pass | 32 | 2.9 | 0 | 1 | 0 |
