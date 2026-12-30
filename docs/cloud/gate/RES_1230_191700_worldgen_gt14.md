# Result 1230_191700_worldgen_gt14 (part, 2 to come, 19:35 UTC, by GT14)
- branch: claude/prod-worldgen-five-try8 @ 94d2d137f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **5 pass, 0 not**; SCRIPT ERROR lines: 0; suites with orphan or leak lines: 0

**Taken by GT14, still to come:** world/settlement/tools/zz_survey.gd (dark_age 1 to 4), world/settlement/tools/zz_survey.gd (shattered_provinces 1 to 4). What is not named is free.
Running now: world/settlement/tools/zz_survey.gd, world/settlement/tools/zz_survey.gd

**GT14 takes: every_script_loads, and the whole of zz_survey.gd (the three hot small ones and the twenty, a preset a job).** test_towns_whole and zz_plan_dump are free: name your part.

| suite | commit | verdict | exit | seconds | peak MB | SCRIPT ERROR | leak lines | beside at start |
|---|---|---|---|---|---|---|---|---|
| test_every_script_loads | 94d2d137 | pass | 0 | 174 | 3098 | 0 | 0 | 2 |
| world/settlement/tools/zz_survey.gd (x:20 small hot) | 94d2d137 | pass | 0 | 56 | 3219 | 0 | 0 | 2 |
| world/settlement/tools/zz_survey.gd (old_empire 1 to 4) | 94d2d137 | pass | 0 | 174 | 3312 | 0 | 0 | 2 |
| world/settlement/tools/zz_survey.gd (frontier_colonies 1 to 4) | 94d2d137 | pass | 0 | 160 | 3276 | 0 | 0 | 2 |
| world/settlement/tools/zz_survey.gd (free_cities 1 to 4) | 94d2d137 | pass | 0 | 208 | 3283 | 0 | 0 | 1 |
