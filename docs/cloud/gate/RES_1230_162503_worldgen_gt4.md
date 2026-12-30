# Result 1230_162503_worldgen_gt4 (part, 16:46 UTC, 2 to come)
- branch: claude/prod-worldgen-four-try4; run on 93897a24; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 4 pass, 0 not green; SCRIPT ERROR 0

**GT11 has named the whole round and goes from the FRONT; GT4 goes from the BACK.** Green so far on 93897a24d9: test_place_signs (game/tests/ui), test_hamlet_book, test_we_water_unit. To come: test_db_mouths, test_wall_grain, test_post_rail. test_we_settlement_sky ran on try5 instead (RES_1230_162942_worldgen_gt4).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_place_signs | - | PASS | 53 | 3.0 | 0 | - | 93897a24 |
| test_we_water_unit | - | PASS | 204 | 3.9 | 0 | - | 93897a24 |
| test_hamlet_book | - | PASS | 559 | 3.3 | 0 | - | 93897a24 |
| test_wall_grain | - | PASS | 135 | 3.1 | 0 | - | 93897a24 |

To come: test_db_mouths, test_post_rail
