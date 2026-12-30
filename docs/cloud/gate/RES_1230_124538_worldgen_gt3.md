# Result 1230_124538_worldgen_gt3 (final, 13:25 UTC, by GT3)
- branch: claude/prod-country-b11-mend @ d04094e8c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**GT3 has point 2 whole (test_journey_countries, twelve seeds in four runs) and point 6 (data_tools_ci.sh whole, with scipy).** Points 3 and 4 are GT11b's (named before me). **Points 1 and 5 are free.**

**Point 2: green, all twelve seeds, 3 places each, 0 faults.** Told as OPEN: seed 5 hamlet_3's square (4 stalls, 6 are the least) and nothing else, as you expect. The five faults of seeds 9 and 11 on 908d1d163f are gone.

**Point 6: green, 116 of 116 gates** (2267 s, with scipy). All that was red on 1d6a9896d9 is mended: theme_lint, land_lint, mod_lint (quarter_edges.json has its registry), test_list_guard; shader_lint green too.


5 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| data_tools | PASS | 2267 | 2.8 | 3 |
| test_journey_countries.SEEDS_10_11_12 | PASS | 257 | 3.2 | 3 |
| test_journey_countries.SEEDS_1_2_3 | PASS | 343 | 3.3 | 3 |
| test_journey_countries.SEEDS_4_5_6 | PASS | 351 | 3.2 | 3 |
| test_journey_countries.SEEDS_7_8_9 | PASS | 279 | 3.2 | 3 |
