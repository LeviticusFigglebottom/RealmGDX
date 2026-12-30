# Result 1230_134010_worldgen_gt3 (final, 14:27 UTC, by GT3)
- branch: claude/prod-country-b11-mend @ 5877ce1b9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Taken by GT3, 13:41 UTC: point 4 (test_journey_countries SEEDS=1,5,9,11,13; test_village_ground default and seed=2) and point 6 (data_tools_ci.sh whole, with scipy).** Points 1, 2, 3 and 5 are free.

**Point 4: green.** Journeys on seeds 1, 5, 9, 11 and 13: 3 places each, 0 faults; OPEN only seed 5's square (4 stalls, 6 are the least). test_village_ground default and seed 2: green.

**Point 6: green, 116 of 116 gates** (2569 s, with scipy). **Both my points of the round for the name are green on 5877ce1b9c.**


5 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| data_tools | PASS | 2569 | 2.9 | 2 |
| test_journey_countries.SEEDS_11_13 | PASS | 196 | 3.2 | 2 |
| test_journey_countries.SEEDS_1_5_9 | PASS | 241 | 3.3 | 2 |
| test_village_ground | PASS | 144 | 3.3 | 3 |
| test_village_ground_seed_2 | PASS | 126 | 3.3 | 2 |
