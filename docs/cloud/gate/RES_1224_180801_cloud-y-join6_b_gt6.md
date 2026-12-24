# Result 1224_180801_cloud-y-join6_b_gt6 (part, 3 to come, by GT6)
- branch: claude/cloud-y-join7 @ dfbac0b5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

taken by GT6: suites test_home_land, test_region_sweep, test_z_belorgard_fit, test_out_of_the_water, test_z_one_on_the_way, test_z_first_hour, test_save_released_formats, 20:32 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_region_sweep | dfbac0b5 | **FAIL** rc=1 | 761 | 3.8 | 0 |
| test_z_one_on_the_way | dfbac0b5 | pass | 215 | 4.1 | 0 |
| test_z_first_hour | dfbac0b5 | pass | 241 | 3.9 | 0 |
| test_save_released_formats | dfbac0b5 | pass | 52 | 2.6 | 0 |

**test_region_sweep** @ dfbac0b5 (rc=1, 761 s)
```
FAIL three rides leave 1735.0, 1735.5 and 1742.0 MB: the third +6.42 MB over the second
REGION SWEEP: 1 FAILED
```
