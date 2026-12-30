# Result 1230_190522_slopes-mark2_gt11 (part, 2 to come, 19:10 UTC, by GT11)
- branch: claude/prod-slopes-one-reader @ b47d0f2c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **3 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 19:06 UTC: test_one_mark, test_finished_houses, test_settlement_looks, test_hamlet_integration, test_house_entries.** What is not named here is free.

Still to come: test_hamlet_integration, test_house_entries

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_one_mark | b47d0f2c | pass | 43 | 4.6 | 0 | 0 | 2 |
| test_finished_houses | b47d0f2c | pass | 67 | 3.7 | 0 | 0 | 2 |
| test_settlement_looks | b47d0f2c | pass | 79 | 3.2 | 0 | 0 | 2 |
