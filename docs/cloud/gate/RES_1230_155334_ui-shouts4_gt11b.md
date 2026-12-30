# Result 1230_155334_ui-shouts4_gt11b (part, 4 to come, 16:35 UTC, by GT11's second session)
- branch: claude/prod-ui-shouts @ 1a6c5725d5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **2 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 15:58 UTC: the suites named here; what nobody has named is free.

Still to come: test_every_script_loads, test_killing_in_the_hall, test_toast_whole, test_town_talk

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_crime_chain | 1a6c5725d5 | pass | 37 | 3.1 | 0 | 0 | 2 |
| test_people_rules_r29 | 1a6c5725d5 | pass | 46 | 3.1 | 0 | 0 | 2 |
