# Result 1230_131949_worldgen_gt13 (finished, 14:30 UTC, by GT13)
- branch: claude/prod-country-b11-mend @ 169f771489; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 13:40 UTC: test_every_script_loads, test_no_lawn, test_post_rail, test_settlement_dress, test_quarter_edge, test_quarter_edge_places, test_yard_animals, test_kept_ground, test_kept_ground_newer, test_region_switch, test_biome_flora.** What is not named here is free.
- **9 pass, 2 not, 0 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 0


- **test_biome_flora, the digests you asked for:** Belorgard's flora scatter and shared variants 3801b8f80fca9414 / 11077 (the pin: a02d0c922049fc0a / 11064, so 13 more); the woods the game plants in Belorgard 1aad5c7964da82fd / 6150 (the pin: eac46e3a7b81416c / 6150, the same count, other places or sizes). These two are its only red rows.
- **test_yard_animals GREET, 3.05 m: OLD and the test's**, it comes and goes on every commit: the first four frames run on the real clock (six runs, RES_1230_idle_z-r29-full_gt13).

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_no_lawn | 169f771489 | PASS | 86 | 3.0 | 2 | 0 |
| test_every_script_loads | 169f771489 | PASS | 175 | 3.0 | 2 | 0 |
| test_post_rail | 169f771489 | PASS | 132 | 3.8 | 2 | 0 |
| test_quarter_edge | 169f771489 | PASS | 70 | 3.0 | 2 | 0 |
| test_settlement_dress | 169f771489 | PASS | 143 | 3.1 | 2 | 0 |
| test_yard_animals | 169f771489 | **red** | 183 | 4.3 | 2 | 0 |
| test_biome_flora | 169f771489 | **red** | 495 | 4.1 | 2 | 0 |
| test_quarter_edge_places | 169f771489 | PASS | 549 | 3.2 | 2 | 0 |
| test_kept_ground | 169f771489 | PASS | 218 | 4.8 | 1 | 0 |
| test_kept_ground_newer | 169f771489 | PASS | 257 | 4.9 | 0 | 0 |
| test_region_switch | 169f771489 | PASS | 235 | 4.8 | 1 | 0 |

### test_yard_animals
```
  [FAIL] GREET :: a dog runs up to somebody who comes quietly, wags, and stops short of him - nearest 3.05 m
```

### test_biome_flora
```
FAIL A Belorgard's flora scatter and shared variants unchanged (3801b8f80fca9414/11077, expected a02d0c922049fc0a/11064)
FAIL A the woods the game plants in Belorgard unchanged (1aad5c7964da82fd/6150, expected eac46e3a7b81416c/6150)
FAILS 2
```
