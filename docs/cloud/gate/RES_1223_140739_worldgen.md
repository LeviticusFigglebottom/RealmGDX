# Result 1223_140739_worldgen (part, 2 to come, 14:20 UTC, by GT3)
- branch: claude/prod-worldgen-duty @ 3a37f1082; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**3a37f108: test_town_duties PASS with 40 villages and towns of 10 peoples (villages are looked at now), test_town_kinds1 and test_town_kinds2 PASS.** test_settlement_tiers follows; test_settlement_actors, which was not asked for, is run here too, since this commit means to mend it (nobody walked from 07:00 to 08:00).

3 pass, 0 not; SCRIPT ERROR 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_town_duties_seeds_2 | PASS | 148 | 1.9 | 3 |
| test_town_kinds1 | PASS | 27 | 1.9 | 3 |
| test_town_kinds2 | PASS | 2 | 0 | 3 |
