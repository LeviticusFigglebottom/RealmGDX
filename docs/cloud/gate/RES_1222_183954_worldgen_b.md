# Result 1222_183954_worldgen, the 19 suites and data_tools (part, 19:34 UTC, by GT3; the seven test_ways_ridden sets are GT4's)
- branch: claude/prod-worldgen2 @ 531507db; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds |
|---|---|---|
| test_region_lay | PASS | 99 |
| test_town_variants | PASS | 20 |
| test_m4_structures_in_game | PASS | 212 |
| test_region_pages | running, **the shipped field cache is red** | - |

- test_region_pages: `FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (...; shipped -; ... voxel_field_10350584c39614bd69d67227.bin ...)`: game/shipped_cache holds no field for this commit's key. Rebake with `GODOT=... bash tools/ci/shipped_cache_check.sh --write`; the branch had the same red at 97a3168d and bc60d395 (other keys).
- test_m8_city_structures does not exist by that name: test_m8_city_structures_integrated runs in its place.
- running: data_tools, test_region_sweep, test_region_sites; the other 12 follow after 192747_dungeons.
