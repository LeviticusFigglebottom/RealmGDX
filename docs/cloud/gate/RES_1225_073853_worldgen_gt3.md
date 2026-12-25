# Result 1225_073853_worldgen_gt3 (part, 2 to come, 08:03 UTC, by GT3)
- branch: claude/prod-worldgen-kept-nine @ 83d5fa033; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_country_kept.well_travelled, test_dungeon_roster.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_country_kept, for the owner's version: seeds 1, 2 and 3 GREEN on 83d5fa033, 27 rows each, opened, saved by today's game and opened again; no red.** Then the box ran out of memory (my scheduling, a build beside it) in the first of the three well travelled journeys; 36 rows of those were green until then, none red. They run once more by themselves (`-- well`, row test_country_kept.well_travelled).

test_region_plan, test_region_lay, test_db_mouths, test_every_script_loads: green.

6 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: test_wild_country_nests

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_country_kept.seeds_1_2_3 | PASS | 739 | 4.6 | 1 |
| test_db_mouths | PASS | 275 | 3.1 | 2 |
| test_every_script_loads | PASS | 178 | 3.0 | 2 |
| test_region_lay | PASS | 150 | 3.0 | 2 |
| test_region_plan | PASS | 117 | 2.9 | 2 |
| test_wild_country_nests | PASS | 554 | 4.5 | 2 |
