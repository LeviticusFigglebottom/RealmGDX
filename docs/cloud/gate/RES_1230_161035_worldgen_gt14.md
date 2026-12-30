# Result 1230_161035_worldgen_gt14 (part, 1 to come, 16:22 UTC, by GT14)
- branch: claude/prod-worldgen-five @ a66afba48; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **2 pass, 0 not**; SCRIPT ERROR lines: 0; suites with orphan or leak lines: 1

**Taken by GT14, still to come:** test_seat_in_reach. What is not named is free.
Running now: test_seat_in_reach

GT14 begins with the first two, as asked, and region_plan. **Everything else is free.**

| suite | commit | verdict | exit | seconds | peak MB | SCRIPT ERROR | leak lines | beside at start |
|---|---|---|---|---|---|---|---|---|
| test_every_script_loads | a66afba4 | pass | 0 | 160 | 3090 | 0 | 0 | 2 |
| test_region_plan | a66afba4 | pass | 0 | 82 | 3186 | 0 | 1 | 2 |
