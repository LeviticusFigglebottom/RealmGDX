# Result 1230_122859_perf-wake1_gt11b (part, 1 to come, 13:29 UTC, by GT11's second session)
- branch: claude/prod-perf-wake @ 8427cfcb4a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **5 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 12:30 UTC: the suites named here; what nobody has named is free.

Still to come: test_sleep_frame

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | 8427cfcb4a | pass | 110 | 3.0 | 0 | 0 | 2 |
| test_ten_screens_host | 8427cfcb4a | pass | 50 | 3.0 | 0 | 0 | 2 |
| test_life_captive | 8427cfcb4a | pass | 298 | 4.6 | 0 | 2 | 2 |
| test_defeat_frame | 8427cfcb4a | pass | 228 | 4.8 | 0 | 2 | 2 |
| test_pages_new_day | 8427cfcb4a | pass | 149 | 4.4 | 0 | 0 | 2 |
