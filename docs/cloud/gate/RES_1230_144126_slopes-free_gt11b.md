# Result 1230_144126_slopes-free_gt11b (part, 2 to come, 14:45 UTC, by GT11's second session)
- branch: claude/prod-slopes-falls @ ccd6ee2101; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **2 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 14:42 UTC: the suites named here; what nobody has named is free.

Still to come: test_falls_footing, test_plant_bodies

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_house_back | ccd6ee2101 | pass | 43 | 3.3 | 0 | 0 | 2 |
| test_falls_rim | ccd6ee2101 | pass | 119 | 4.3 | 0 | 0 | 2 |
