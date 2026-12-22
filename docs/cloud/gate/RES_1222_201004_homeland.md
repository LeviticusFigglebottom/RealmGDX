# Result 1222_201004_homeland (part, 20:49 UTC, by GT3)
- branch: claude/prod-home-land @ bf8dbfa4 (on trial-s4b b0ed0215); Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, 3 other jobs beside; SCRIPT ERROR 0
- core: the 5 Python checks are green; the 184 Godot rows not named below come after the named suites, about 70 minutes

| suite | verdict | seconds |
|---|---|---|
| test_journey_continuity | PASS | 216 |
| test_save_released_formats | PASS | 52 |
| test_save_scale_recovery_and_migration | PASS | 6 |
| data_tools | PASS 76/76 | 690 |
| test_home_land | PASS | 549 |
| test_valley_save_behind_play | PASS | 196 |
| test_journey_experiences | PASS | 169 |
| test_your_place | PASS | 270 |
| test_launcher | PASS | 296 |
| test_config_seed_worlds | PASS | 36 |
| test_landmarks_dry | PASS | 56 |
| test_tavern_interior | PASS | 56 |
| test_shipped_cache | PASS | 40 |
| test_living_valley_integrated, test_config_region_reach | running | - |
| test_region_valley_build | alone, after the core | - |
| test_overhaul_p4_valley_world | **FAIL 9/11: P4-06, P4-09** | 141 |

```
[FAIL] [P4-06] ... mesh_surfaces=86 multimeshes=15 ... trees=3893 cover=8278 undergrowth=651 cells50=100 bare=0 least=16
[FAIL] [P4-09] Consecutive full ValleyWorld builds produce 100% bit-identical landscape & flora SHA-256 digests -- digest=d3abcce86bbe0788 dc=101/102
```
- P4-06 is known (the floor of 8000 trees). P4-09: the digest is the same, the draw calls differ by one; GT4 saw this come and go on trial/s4b (97/96). Two repeats here and two on b0ed0215 follow.
