# Result 1230_111145_perf-unseen_gt11b (part, 9 to come, 11:29 UTC, by GT11's second session)
- branch: claude/prod-perf-unseen @ b99b382799; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **2 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 11:12 UTC: the suites named here; what nobody has named is free.

Still to come: test_ai_round_three, test_flagon_own_hall, test_room_sight, test_stand_tick, test_struck_people, test_tavern_interior, test_town_dead, test_valley_life, test_valley_soak

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | b99b382799 | pass | 160 | 3.1 | 0 | 0 | 2 |
| test_flagon_look | b99b382799 | pass | 49 | 3.3 | 0 | 0 | 2 |
