# Result 1230_131949_worldgen_gt13 (part, 5 to come, 13:48 UTC, by GT13)
- branch: claude/prod-country-b11-mend @ 169f771489; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 13:40 UTC: test_every_script_loads, test_no_lawn, test_post_rail, test_settlement_dress, test_quarter_edge, test_quarter_edge_places, test_yard_animals, test_kept_ground, test_kept_ground_newer, test_region_switch, test_biome_flora.** What is not named here is free.
- **5 pass, 1 not, 5 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 0

Still to come: test_quarter_edge_places, test_kept_ground, test_kept_ground_newer, test_region_switch, test_biome_flora

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_no_lawn | 169f771489 | PASS | 86 | 3.0 | 2 | 0 |
| test_every_script_loads | 169f771489 | PASS | 175 | 3.0 | 2 | 0 |
| test_post_rail | 169f771489 | PASS | 132 | 3.8 | 2 | 0 |
| test_quarter_edge | 169f771489 | PASS | 70 | 3.0 | 2 | 0 |
| test_settlement_dress | 169f771489 | PASS | 143 | 3.1 | 2 | 0 |
| test_yard_animals | 169f771489 | **red** | 183 | 4.3 | 2 | 0 |

### test_yard_animals
```
  [FAIL] GREET :: a dog runs up to somebody who comes quietly, wags, and stops short of him - nearest 3.05 m
```
