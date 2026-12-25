# Result 1225_023944_worldgen_gt10 (complete, by GT10)
- branch: claude/prod-worldgen-places @ 0b59c99d; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 02:46 UTC: test_place_ground, test_place_room, test_wild_places_data, test_wild_country_data, test_culture_forms, test_wild_scenic_lands, test_wild_country_nests.** What is not named here is free. (test_scenic_lands, test_scenic_reach and test_country_nests are on the branch as test_wild_scenic_lands, test_wild_scenic_reach and test_wild_country_nests.)

**test_place_room, one fault in 478 places (86 of 88 kinds, 40 countries):** seed 39, the tor at (-440, -600), "a step of 0.78 m before its front"; a man climbs 0.62. Everything else is right: no slope through a wall, no trunk inside, every other front walked up to. It was green on e836d2c9 (GT8, 1224_232142), so it came since: with the country joined in, or with the search further down the road that this commit makes. `SEEDS=39` asks that one country alone.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_place_ground | 0b59c99d | pass | 279 | 3.0 | 0 |
| test_place_room | 0b59c99d | **FAIL** rc=1 | 771 | 3.5 | 0 |
| test_wild_places_data | 0b59c99d | pass | 42 | 2.6 | 0 |
| test_wild_country_data | 0b59c99d | pass | 209 | 2.7 | 0 |
| test_culture_forms | 0b59c99d | pass | 78 | 2.9 | 0 |
| test_wild_scenic_lands | 0b59c99d | pass | 209 | 2.7 | 0 |
| test_wild_country_nests | 0b59c99d | pass | 357 | 4.4 | 0 |

**test_place_room** @ 0b59c99d (rc=1, 771 s)
```
FAIL no slope through a wall, no trunk inside, the way to the door open: 1 faults
SUMMARY 1 FAILED
```
