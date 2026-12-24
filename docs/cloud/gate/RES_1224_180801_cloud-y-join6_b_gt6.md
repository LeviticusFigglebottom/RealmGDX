# Result 1224_180801_cloud-y-join6_b_gt6 (complete, by GT6)
- branch: claude/cloud-y-join7 @ dfbac0b5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 5

taken by GT6: suites test_home_land, test_region_sweep, test_z_belorgard_fit, test_out_of_the_water, test_z_one_on_the_way, test_z_first_hour, test_save_released_formats, 20:32 UTC. **What is not named here is free.**

**test_region_sweep: not Y's, and no leak.** After each of three rides past the same country, MB:

| run | 1st | 2nd | 3rd | row (3rd over 2nd, 2.0 allowed) |
|---|---|---|---|---|
| join7 dfbac0b5 | 1735.0 | 1735.5 | 1742.0 | +6.42, red |
| join7 again | 1735.1 | 1741.7 | 1742.0 | +0.32, green |
| next6 c1294f9b | 1674.8 | 1675.2 | 1681.7 | +6.44, red |

One step of about 6.4 MB comes once, now in the second ride, now in the third: something made once and late, by the clock and not by the ride. The row is red when the step falls into the third. It came with next6: look-ground 02115305 and slopes-water2 34bdca2a have no such step (+0.28 twice). For Z: name it among the things made once, or make it before the first ride.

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
