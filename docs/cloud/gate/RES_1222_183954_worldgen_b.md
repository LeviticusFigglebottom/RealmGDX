# Result 1222_183954_worldgen, 16 of the suites (part, 19:38 UTC, by GT3; the rest is GT4's, in RES_1222_183954_worldgen.md)
- branch: claude/prod-worldgen2 @ 531507db; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds |
|---|---|---|
| test_region_lay | PASS | 99 |
| test_town_variants | PASS | 20 |
| test_m4_structures_in_game | PASS | 212 |
| test_region_sites | PASS | 213 |
| test_region_sweep | PASS | 409 |
| test_region_pages | **1 FAILED: the shipped field cache** | 447 |

- test_region_pages: `FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (...; shipped -; ... voxel_field_10350584c39614bd69d67227.bin ...)`: game/shipped_cache holds no field for this commit's key. Rebake with `GODOT=... bash tools/ci/shipped_cache_check.sh --write`; the branch had the same red at 97a3168d and bc60d395 (other keys).
- test_m8_city_structures does not exist by that name: test_m8_city_structures_integrated runs in its place.
- to come: test_region_entrances, test_settlement_build, looks, people, services, doors, planner, dress, tiers, placement, test_m8_city_structures_integrated.
