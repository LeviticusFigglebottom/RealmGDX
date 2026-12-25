# Result 1225_030042_motion-ride_gt4 (final)
- branch: claude/prod-motion-ride; run on 8822956c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 6 pass, 1 not green; SCRIPT ERROR 0

**test_n_water_e2e: green, 63 of 63:** the couched lance strikes (10.8 m/s, triple damage), and he is beaten by the water after 12.2 s.
**test_valley_mounts, 110 of 112:**
- RIDE "the gallop drains her stamina": 100.0 -> 95.0 in 240 frames, the row wants more than 5. The gait's new drain is 2.0 a second where it was 8.0, so the row's bound is of the old gait; half a point would do.
- PERF: ridden gallop 105.1 us of 100, idle 8.8 of 10, live average 167.1, with two other suites beside. A number for the PC and no verdict (137 to 307 us were read on full boxes tonight).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_n_water_e2e | - | PASS | 273 | 4.2 | 0 | 4242 | 8822956c |
| test_valley_saddle | - | PASS | 242 | 4.2 | 0 | 4242 | 8822956c |
| test_valley_mounts | - | RED (exit 2) | 186 | 4.0 | 0 | 2828 | 8822956c |
| test_dismount_hillside | - | PASS | 41 | 2.5 | 0 | - | 8822956c |
| test_ride_pose | - | PASS | 37 | 2.5 | 0 | - | 8822956c |
| test_we_water_unit | - | PASS | 98 | 3.5 | 0 | - | 8822956c |
| test_n_horse_e2e | --fixed-fps 60 | PASS | 184 | 4.2 | 0 | 1414 | 8822956c |

test_valley_mounts, the failing lines:
```
  [FAIL] RIDE :: the gallop drains her stamina — 100.0 -> 95.0
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 105.1 us, idle 8.8 us, live average 167.1 us
SUMMARY 110/112
```
