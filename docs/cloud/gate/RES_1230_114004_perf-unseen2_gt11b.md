# Result 1230_114004_perf-unseen2_gt11b (part, 6 to come, 11:58 UTC, by GT11's second session)
- branch: claude/prod-perf-unseen @ 82619fde41; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **2 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 11:40 UTC: the suites named here; what nobody has named is free.

Still to come: test_ai_round_three, test_room_sight, test_struck_people, test_town_dead, test_valley_life, test_valley_soak

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | 82619fde41 | pass | 124 | 3.1 | 0 | 0 | 2 |
| test_live_play_fixes_b | 82619fde41 | pass | 143 | 6.0 | 0 | 1 | 1 |
