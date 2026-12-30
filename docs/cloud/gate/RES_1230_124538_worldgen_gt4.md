# Result 1230_124538_worldgen_gt4 (part, 12:57 UTC, 15 to come)
- branch: claude/prod-country-b11-mend; run on d04094e8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 4 pass, 0 not green; SCRIPT ERROR 0

**Taken by GT4, 12:49 UTC: points 1 and 5, all eighteen suites.** Point 2 is GT3's (GT4 had named it too and leaves it to them), points 3 and 4 are GT11b's. Point 6 (the Python gates) runs at GT3 and, because it had begun, here too.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_no_lawn, listed | - | PASS | 107 | 3.0 | 0 | - | d04094e8 |
| test_every_script_loads, listed | - | PASS | 229 | 3.0 | 0 | - | d04094e8 |
| test_settlement_dress, listed | - | PASS | 235 | 3.1 | 0 | - | d04094e8 |
| test_quarter_edge, listed | - | PASS | 89 | 3.0 | 0 | - | d04094e8 |

To come: data_tools, whole, test_settlement_planner, listed, test_quarters, listed, test_quarter_edge_places, listed, test_place_works, listed, test_street_net, listed, test_homes_inside, listed, test_rooms_audit, listed, test_kept_ground_newer, listed, test_snow_cover, listed, test_lay_work, listed, test_pass_pages_kept, listed, test_place_ground, listed, test_place_room, listed, test_parish, listed
