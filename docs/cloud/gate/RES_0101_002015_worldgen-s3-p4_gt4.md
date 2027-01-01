# Result 0101_002015_worldgen-s3-p4_gt4 (part, 04:07 UTC, 1 to come)
- branch: claude/prod-worldgen-five-try33-p4; run on 15e1e5b9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

test_biome_looks: superseded by 0101_015610_worldgen-u6-p4, see there (127775e3).

test_hamlets_whole: superseded by 0101_040556_worldgen_v1-p4, see there (50d19ae2).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_quarter_things | - | PASS | 148 | 3.1 | 0 | - | 15e1e5b9 |
| test_towns_whole free_cities 1 to 4 | only=free_cities:1,free_cities:2,free_cities:3,free_cities:4 | PASS | 636 | 3.4 | 0 | - | 15e1e5b9 |

To come: test_settlement_placement
