# Result 1230_115702_perf-trial_gt11b (part, 4 to come, 12:10 UTC, by GT11's second session)
- branch: claude/prod-perf-unseen-trial @ 75211e489d; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **1 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 11:57 UTC: the suites named here; what nobody has named is free.

Still to come: test_flagon_own_hall, test_struck_people, test_valley_life, test_valley_soak

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_room_sight | 75211e489d | pass | 177 | 4.5 | 0 | 1 | 2 |
