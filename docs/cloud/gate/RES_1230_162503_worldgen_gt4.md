# Result 1230_162503_worldgen_gt4 (part, 16:39 UTC, 3 to come)
- branch: claude/prod-worldgen-four-try4; run on 93897a24; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 3 pass, 0 not green; SCRIPT ERROR 0

**GT11 has named the whole round and goes from the FRONT; GT4 goes from the BACK, 16:31 UTC: test_we_settlement_sky, test_place_signs, test_hamlet_book, test_we_water_unit, test_db_mouths, test_wall_grain, test_post_rail.** GT11: please leave these seven out; where one runs with you already, both rows count.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_place_signs | - | PASS | 53 | 3.0 | 0 | - | 93897a24 |
| test_we_water_unit | - | PASS | 204 | 3.9 | 0 | - | 93897a24 |
| test_hamlet_book | - | PASS | 559 | 3.3 | 0 | - | 93897a24 |

To come: test_db_mouths, test_wall_grain, test_post_rail
