# Result 1230_115702_perf-trial_gt11b (whole, 12:21 UTC, by GT11's second session)
- branch: claude/prod-perf-unseen-trial @ 75211e489d; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **5 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 11:57 UTC: the suites named here; what nobody has named is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_room_sight | 75211e489d | pass | 177 | 4.5 | 0 | 1 | 2 |
| test_flagon_own_hall | 75211e489d | pass | 169 | 4.4 | 0 | 0 | 2 |
| test_struck_people | 75211e489d | pass | 199 | 4.4 | 0 | 0 | 2 |
| test_valley_life | 75211e489d | pass | 207 | 4.3 | 0 | 3 | 2 |
| test_valley_soak | 75211e489d | pass | 193 | 4.5 | 0 | 3 | 2 |

test_valley_life is an old red of the join (GT13: 23 residents in the town, the test counts 19).
