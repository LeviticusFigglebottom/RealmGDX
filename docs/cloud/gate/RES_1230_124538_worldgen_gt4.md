# Result 1230_124538_worldgen_gt4 (part, 13:29 UTC, 2 to come)
- branch: claude/prod-country-b11-mend; run on d04094e8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 16 pass, 1 not green; SCRIPT ERROR 0

**Taken by GT4, 12:49 UTC: points 1 and 5, all eighteen suites.** Point 2 is GT3's (GT4 had named it too and leaves it to them), points 3 and 4 are GT11b's. Point 6 (the Python gates) runs at GT3 and, because it had begun, here too.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_no_lawn, listed | - | PASS | 107 | 3.0 | 0 | - | d04094e8 |
| test_every_script_loads, listed | - | PASS | 229 | 3.0 | 0 | - | d04094e8 |
| test_settlement_dress, listed | - | PASS | 235 | 3.1 | 0 | - | d04094e8 |
| test_quarter_edge, listed | - | PASS | 89 | 3.0 | 0 | - | d04094e8 |
| test_settlement_planner, listed | - | RED (exit 1) | 528 | 3.1 | 0 | - | d04094e8 |
| test_quarters, listed | - | PASS | 470 | 3.2 | 0 | - | d04094e8 |
| test_street_net, listed | - | PASS | 155 | 3.1 | 0 | - | d04094e8 |
| test_place_works, listed | - | PASS | 228 | 3.1 | 0 | - | d04094e8 |
| test_rooms_audit, listed | - | PASS | 85 | 3.0 | 0 | - | d04094e8 |
| test_homes_inside, listed | - | PASS | 202 | 3.1 | 0 | - | d04094e8 |
| test_snow_cover, listed | - | PASS | 61 | 3.0 | 0 | - | d04094e8 |
| test_lay_work, listed | - | PASS | 170 | 3.1 | 0 | - | d04094e8 |
| test_quarter_edge_places, listed | - | PASS | 955 | 3.2 | 0 | - | d04094e8 |
| test_kept_ground_newer, listed | - | PASS | 486 | 4.8 | 0 | - | d04094e8 |
| test_place_ground, listed | - | PASS | 620 | 3.1 | 0 | - | d04094e8 |
| test_pass_pages_kept, listed | - | PASS | 748 | 3.2 | 0 | - | d04094e8 |
| test_parish, listed | - | PASS | 307 | 3.2 | 0 | - | d04094e8 |

test_settlement_planner, listed, the failing lines:
```
FAIL the planner costs 463.6 ms a settlement at load (gate 400 ms)
SUMMARY 22/23
```

To come: data_tools, whole, test_place_room, listed
