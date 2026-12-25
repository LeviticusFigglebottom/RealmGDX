# Result 1225_030042_motion-ride_gt4 (part, 03:13 UTC, 4 to come)
- branch: claude/prod-motion-ride; run on 8822956c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_n_water_e2e | - | PASS | 273 | 4.2 | 0 | 4242 | 8822956c |
| test_valley_saddle | - | PASS | 242 | 4.2 | 0 | 4242 | 8822956c |
| test_valley_mounts | - | RED (exit 2) | 186 | 4.0 | 0 | 2828 | 8822956c |

test_valley_mounts, the failing lines:
```
  [FAIL] RIDE :: the gallop drains her stamina — 100.0 -> 95.0
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 105.1 us, idle 8.8 us, live average 167.1 us
SUMMARY 110/112
```

To come: test_dismount_hillside, test_n_horse_e2e, test_we_water_unit, test_ride_pose
