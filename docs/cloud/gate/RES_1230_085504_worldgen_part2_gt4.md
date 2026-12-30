# Result 1230_085504_worldgen_part2_gt4 (part, 09:04 UTC, 7 to come)
- branch: claude/prod-country-b11; run on a304b320; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_lay_work | - | PASS | 202 | 3.2 | 0 | - | a304b320 |
| test_quarter_edge | - | PASS | 104 | 3.0 | 0 | - | a304b320 |

To come: test_quarter_edge_places, test_village_ground, test_place_ground, test_region_callers, test_post_rail, test_homes_inside, test_wild_monsters
