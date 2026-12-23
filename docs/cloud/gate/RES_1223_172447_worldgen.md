# Result 1223_172447_worldgen (final, 18:14 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 03c938348; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

03c93834 differs from f115f6dc in three tests and one number of biome_looks.json only.

**test_region_sweep: the three known rows of this base, not of the lands:** the ground comes late from east to west (9 looks under the rider, 131 at 250 m ahead) and corner to corner (72 ahead), and 52 MB are not given back (48 allowed). The same rows were red on earlier commits of this branch (125532, 133233: 82 to 125 ahead, 51 to 56 MB). Perf's keep 3bc13753 mends them and is not in 03c93834: the suite is green on 3bc13753 and on batch 5 78d49c98 (RES 163800, 164226; 0 misses). Not repeated for that reason; two other jobs ran beside it.

test_settlement_tiers and test_z_belorgard_fit PASS. **test_region_far** did not run here: 1223_181215 (200a955b, the next commit) asks for it again and has its answer.

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_z_belorgard_fit

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_sweep | **red** | 437 | 4.0 | 2 |
| test_settlement_tiers | PASS | 358 | 2.2 | 3 |
| test_z_belorgard_fit | PASS | 1008 | 3.3 | 2 |

test_region_sweep:
```
FAIL east to west (2120 m in 64 s): the ground under the focus was live at every one of 321 looks (9 misses) and so was the ground 250 m ahead (131 misses)
FAIL corner to corner (2998 m in 91 s): the ground under the focus was live at every one of 453 looks (0 misses) and so was the ground 250 m ahead (72 misses)
FAIL static memory is back where it began: 2261 MB before, 2790 MB at the peak of the sweep, 2313 MB after
REGION SWEEP: 3 FAILED
```
