# Result 1230_112710_worldgen_gt3 (part, 1 to come, 11:38 UTC, by GT3)
- branch: claude/prod-country-b11 @ 1d6a9896d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: data_tools.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**Points 1, 2 and 3 are green on 1d6a9896d9.** Point 4 (data_tools) stands in the table when it has ended.
- Journeys, seeds 5, 9, 11 and 1, country 3: 3 places each, 0 faults; all four planted faults told, in both runs. Told as OPEN, and nothing else: seed 5 hamlet_3 (4 stalls, 6 are the least); seed 9 hamlet_2 (inn b6 without a hitching rail; plot b65 bare; no paving 15 m inside the gate at (-580, -240)); seed 11 hamlet_1 (plot b29 bare; two wall pieces overlap at (298, -576)). They are the faults GT4 found on 908d1d16: known, not mended.
- test_village_ground default, seed 1 and seed 3 green, 0 SCRIPT ERROR (the Vector2 row is mended). seed 2 not run, as asked.


6 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 143 | 3.0 | 1 |
| test_journey_countries.SEEDS_11_1 | PASS | 162 | 3.2 | 2 |
| test_journey_countries.SEEDS_5_9 | PASS | 165 | 3.2 | 1 |
| test_village_ground | PASS | 109 | 3.3 | 1 |
| test_village_ground_seed_1 | PASS | 114 | 3.3 | 1 |
| test_village_ground_seed_3 | PASS | 132 | 3.4 | 1 |
