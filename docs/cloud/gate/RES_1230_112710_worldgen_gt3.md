# Result 1230_112710_worldgen_gt3 (part, 1 to come, 11:49 UTC, by GT3)
- branch: claude/prod-country-b11 @ 1d6a9896d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: data_tools.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**Points 1, 2 and 3 are green on 1d6a9896d9.** **Point 4 is RED: two lints, five rows, new with this join** (below); shader_lint has not had its turn yet.
- Journeys, seeds 5, 9, 11 and 1, country 3: 3 places each, 0 faults; all four planted faults told, in both runs. Told as OPEN, and nothing else: seed 5 hamlet_3 (4 stalls, 6 are the least); seed 9 hamlet_2 (inn b6 without a hitching rail; plot b65 bare; no paving 15 m inside the gate at (-580, -240)); seed 11 hamlet_1 (plot b29 bare; two wall pieces overlap at (298, -576)). They are the faults GT4 found on 908d1d16: known, not mended.
- test_village_ground default, seed 1 and seed 3 green, 0 SCRIPT ERROR (the Vector2 row is mended). seed 2 not run, as asked.

**Point 4, the Python gates (still running; what has failed so far)**
- **theme_lint, tests and check: 4 T01, new.** The word 'alehouse' in `quarter.gd:722` (34aef7389a); 'parish' in `quarter.gd:148`, `settlement_city.gd:847`, `settlement_planner.gd:1417` (69b1544f01). 12664 findings, the baseline is 12660.
- **land_lint, tests and check: 1 row, new.** `wild_country.gd:455` (c63762ad2a) names "temperate_meadow" itself; 435 and 437 are the two known ones (on cloud-z-r29 they are 318 and 320). It must ask LandOf.
- **cloud-z-r29 4d2c38e5bf is clean in both** (run here just now), so they come with the country's commits, not from the trunk.
- audio_audit tests: red only because this box had no scipy; 25 of 25 green on this tree once it was there. Not the commit's.


6 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 143 | 3.0 | 1 |
| test_journey_countries.SEEDS_11_1 | PASS | 162 | 3.2 | 2 |
| test_journey_countries.SEEDS_5_9 | PASS | 165 | 3.2 | 1 |
| test_village_ground | PASS | 109 | 3.3 | 1 |
| test_village_ground_seed_1 | PASS | 114 | 3.3 | 1 |
| test_village_ground_seed_3 | PASS | 132 | 3.4 | 1 |
