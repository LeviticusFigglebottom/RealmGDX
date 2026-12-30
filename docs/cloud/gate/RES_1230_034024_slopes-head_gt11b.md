# Result 1230_034024_slopes-head_gt11b (part, 7 to come, 04:19 UTC, by GT11's second session)
- branch: claude/prod-slopes-r29 @ ba0d5da3aa; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **4 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

taken whole; test_rock_in_country and test_rock_body first.

Still to come: test_ai_round_three, test_every_script_loads, test_falls_rim, test_horse_ride, test_nature, test_rock_bars, test_walk_round_live

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_rock_body | ba0d5da3aa | pass | 38 | 2.9 | 0 | 0 | 1 |
| test_rock_in_country | ba0d5da3aa | pass | 197 | 4.3 | 0 | 1 | 2 |
| test_herds_unseen | ba0d5da3aa | pass | 42 | 2.9 | 0 | 0 | 2 |
| test_wild_monsters | ba0d5da3aa | pass | 58 | 2.9 | 0 | 0 | 2 |
