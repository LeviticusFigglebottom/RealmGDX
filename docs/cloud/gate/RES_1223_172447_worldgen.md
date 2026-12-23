# Result 1223_172447_worldgen (part, 2 to come, 18:03 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 03c938348; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

03c93834 differs from f115f6dc in three tests and one number of biome_looks.json only.

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_sweep | **red** | 437 | 4.0 | 2 |
| test_settlement_tiers | PASS | 358 | 2.2 | 3 |

test_region_sweep:
```
FAIL east to west (2120 m in 64 s): the ground under the focus was live at every one of 321 looks (9 misses) and so was the ground 250 m ahead (131 misses)
FAIL corner to corner (2998 m in 91 s): the ground under the focus was live at every one of 453 looks (0 misses) and so was the ground 250 m ahead (72 misses)
FAIL static memory is back where it began: 2261 MB before, 2790 MB at the peak of the sweep, 2313 MB after
REGION SWEEP: 3 FAILED
```
