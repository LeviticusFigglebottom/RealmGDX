# Result 1225_092400_motion-cost3_gt5 (final, 10:07 UTC, by GT5; 7 of 7)
- taken by GT5, 2026-12-25 09:25 UTC
- branch: claude/prod-motion-ride @ 0e9ce8d3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_horse_ride | PASS | 63 | 2.8 | 0 | 1 |
| test_horse_gaits | PASS | 70 | 2.8 | 0 | 0 |
| test_every_script_loads | PASS | 197 | 2.9 | 0 | 0 |
| test_valley_mounts_alone_1_OLD_1_e6a20152 | **red** (exit 1) | 411 | 4.6 | 0 | 2 |
| test_valley_mounts_alone_2_NEW_1_0e9ce8d3 | **red** (exit 1) | 359 | 4.4 | 0 | 2 |
| test_valley_mounts_alone_3_NEW_2_0e9ce8d3 | **red** (exit 1) | 367 | 4.4 | 0 | 2 |
| test_valley_mounts_alone_4_OLD_2_e6a20152 | **red** (exit 1) | 361 | 4.4 | 0 | 2 |



### test_valley_mounts_alone_1_OLD_1_e6a20152: 3 lines
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 231.4 us, idle 10.8 us, live average 289.2 us
  [PASS] PERF :: posing her whole body (37 joints, four legs solved to the ground) costs under 0.4 ms a tick — 108 us
  [PASS] PERF :: the horse is one MeshInstance3D of one surface, with her tack or without (one draw call, plus its shadow)
```

### test_valley_mounts_alone_1_OLD_1_e6a20152: failing lines
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 231.4 us, idle 10.8 us, live average 289.2 us
```

### test_valley_mounts_alone_2_NEW_1_0e9ce8d3: 3 lines
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 239.1 us, idle 8.9 us, live average 227.4 us
  [PASS] PERF :: posing her whole body (37 joints, four legs solved to the ground) costs under 0.4 ms a tick — 105 us
  [PASS] PERF :: the horse is one MeshInstance3D of one surface, with her tack or without (one draw call, plus its shadow)
```

### test_valley_mounts_alone_2_NEW_1_0e9ce8d3: failing lines
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 239.1 us, idle 8.9 us, live average 227.4 us
```

### test_valley_mounts_alone_3_NEW_2_0e9ce8d3: 3 lines
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 350.2 us, idle 12.1 us, live average 225.8 us
  [PASS] PERF :: posing her whole body (37 joints, four legs solved to the ground) costs under 0.4 ms a tick — 179 us
  [PASS] PERF :: the horse is one MeshInstance3D of one surface, with her tack or without (one draw call, plus its shadow)
```

### test_valley_mounts_alone_3_NEW_2_0e9ce8d3: failing lines
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 350.2 us, idle 12.1 us, live average 225.8 us
```

### test_valley_mounts_alone_4_OLD_2_e6a20152: 3 lines
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 289.5 us, idle 12.9 us, live average 247.8 us
  [PASS] PERF :: posing her whole body (37 joints, four legs solved to the ground) costs under 0.4 ms a tick — 108 us
  [PASS] PERF :: the horse is one MeshInstance3D of one surface, with her tack or without (one draw call, plus its shadow)
```

### test_valley_mounts_alone_4_OLD_2_e6a20152: failing lines
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 289.5 us, idle 12.9 us, live average 247.8 us
```
