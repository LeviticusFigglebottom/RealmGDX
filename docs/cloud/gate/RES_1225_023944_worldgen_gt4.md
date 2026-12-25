# Result 1225_023944_worldgen_gt4 (part, 03:03 UTC, 2 to come)
- branch: claude/prod-worldgen-places; run on 0b59c99d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 5 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_region_plan | - | PASS | 77 | 2.7 | 0 | - | 0b59c99d |
| test_every_script_loads | - | PASS | 136 | 2.5 | 0 | - | 0b59c99d |
| test_settlement_placement | - | PASS | 176 | 2.8 | 0 | - | 0b59c99d |
| test_region_sites | - | PASS | 224 | 3.5 | 0 | - | 0b59c99d |
| test_settlement_looks | - | PASS | 119 | 2.8 | 0 | - | 0b59c99d |

To come: test_wild_country_places, test_region_pages
