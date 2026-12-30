# Result 1230_162503_worldgen_gt4 (final)
- branch: claude/prod-worldgen-four-try4; run on 93897a24; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 6 pass, 0 not green; SCRIPT ERROR 0

**GT11 has named the whole round and goes from the FRONT; GT4 goes from the BACK.** All green on 93897a24d9: test_place_signs (game/tests/ui), test_hamlet_book, test_we_water_unit, test_wall_grain (whole below), test_db_mouths (22 of 22), test_post_rail (15 checks). **Final for GT4.** test_we_settlement_sky ran on try5 instead (RES_1230_162942_worldgen_gt4).

test_wall_grain, whole:
```
     townhouse of the hearthfolk        specks: 3.2 % before, 0.1 % now
     cottage of the imperial            specks: 0.1 % before, 0.4 % now
     tavern of the hearthfolk           specks: 2.1 % before, 0.3 % now
     boat_longhouse of the fjordfolk    specks: 6.9 % before, 0.3 % now
     smithy of the hearthfolk           specks: 2.1 % before, 0.3 % now
     market_hall of the imperial        specks: 7.4 % before, 0.1 % now
     barn of the clanfolk               specks: 3.1 % before, 0.2 % now
ok   WG1 the same buildings but for shades []
ok   WG2 no speckle up a wall []
ok   WG3 without the pass 6 of 7 kinds are speckled
ok   WG4 asked for by the style alone
     it costs at most 1329 ms a building, 8 % of what they take to grow (1518 of 18467 ms)
WALL GRAIN: PASS
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_place_signs | - | PASS | 53 | 3.0 | 0 | - | 93897a24 |
| test_we_water_unit | - | PASS | 204 | 3.9 | 0 | - | 93897a24 |
| test_hamlet_book | - | PASS | 559 | 3.3 | 0 | - | 93897a24 |
| test_wall_grain | - | PASS | 135 | 3.1 | 0 | - | 93897a24 |
| test_db_mouths | - | PASS | 1480 | 3.3 | 0 | - | 93897a24 |
| test_post_rail | - | PASS | 339 | 4.0 | 0 | - | 93897a24 |
