# Result 1224_180801_cloud-y-join6_b_gt6 (complete, by GT6)
- branch: claude/cloud-y-join7 @ dfbac0b5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 5

taken by GT6: suites test_home_land, test_region_sweep, test_z_belorgard_fit, test_out_of_the_water, test_z_one_on_the_way, test_z_first_hour, test_save_released_formats, 20:32 UTC. **What is not named here is free.**

**test_region_sweep, one row red, no verdict yet:** three rides past the same country leave 1735.0, 1735.5 and 1742.0 MB: the third adds 6.42 MB, 2.0 allowed. The same row gave +0.28 MB twice here today (look-ground 02115305, slopes-water2 34bdca2a). The step comes in the third ride alone, not in the second, so it may be something made once and late; it runs again on this commit and on next6 c1294f9b (rows "again", "base_next6"). Also to be seen: the whole stands 265 MB higher than on those two trees (1735 against 1470).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_home_land | dfbac0b5 | pass | 1060 | 4.5 | 0 |
| test_region_sweep | dfbac0b5 | **FAIL** rc=1 | 761 | 3.8 | 0 |
| test_z_belorgard_fit | dfbac0b5 | pass | 935 | 3.8 | 0 |
| test_out_of_the_water | dfbac0b5 | pass | 920 | 3.8 | 0 |
| test_z_one_on_the_way | dfbac0b5 | pass | 215 | 4.1 | 0 |
| test_z_first_hour | dfbac0b5 | pass | 241 | 3.9 | 0 |
| test_save_released_formats | dfbac0b5 | pass | 52 | 2.6 | 0 |
| test_region_sweep (again) | dfbac0b5 | pass | 767 | 3.8 | 0 |
| test_region_sweep (base_next6) | c1294f9b | **FAIL** rc=1 | 767 | 3.8 | 0 |

**test_region_sweep** @ dfbac0b5 (rc=1, 761 s)
```
FAIL three rides leave 1735.0, 1735.5 and 1742.0 MB: the third +6.42 MB over the second
REGION SWEEP: 1 FAILED
```

**test_region_sweep (base_next6)** @ c1294f9b (rc=1, 767 s)
```
FAIL three rides leave 1674.8, 1675.2 and 1681.7 MB: the third +6.44 MB over the second
REGION SWEEP: 1 FAILED
```
