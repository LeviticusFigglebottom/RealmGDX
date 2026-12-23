# Result 1223_154137_worldgen (final, 16:09 UTC, by GT3)
- branch: claude/pc-one-batch5 @ b8ae65db5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**On b8ae65db test_home_land is PASS (71 rows, 790 s): an old journey keeps its ground and its 35 houses with the natural slopes in.** test_every_script_loads PASS. **test_z_belorgard_fit PASS, 9 of 9: FIT7 is mended with the ferry landing.**

**test_region_sweep, one red row, the known one of the natural slopes (GT5 found it: 9037f89c, RES_1223_114906_perf-sweep-batch3.md), and better than on batch 3:** from east to west the ground under the rider was late at 4 of 319 looks (17 to 47 on batches 2 and 3) and 250 m ahead at 141; corner to corner no miss at all. Memory: ok   static memory is back where it began: 2225 MB before, 2787 MB at the peak of the sweep, 2270 MB after. Up to three jobs ran beside it.
**So of the four suites three are green and the fourth has one known row.**

3 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_home_land, test_z_belorgard_fit

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 96 | 2.2 | 2 |
| test_home_land | PASS | 790 | 3.8 | 2 |
| test_region_sweep | **red** | 377 | 4.1 | 2 |
| test_z_belorgard_fit | PASS | 748 | 3.2 | 2 |

test_region_sweep:
```
FAIL east to west (2120 m in 64 s): the ground under the focus was live at every one of 319 looks (4 misses) and so was the ground 250 m ahead (141 misses)
REGION SWEEP: 1 FAILED
```
