# Result 1225_084342_motion-b9c_gt4 (final)
- branch: claude/prod-motion-ride; run on bd5ab63c, e6a20152; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 4 pass, 2 not green; SCRIPT ERROR 0

**test_whistle_town: 4 of 4. Sixty whistles, two with no way for a horse, and all 58 others bring her,** the slowest in 25.2 s; on badc86013 five did not. From the three old places she comes in 15.9, 7.3 and 21.1 s.
The load, the horse's ride and the river country are green as well. test_valley_mounts runs alone on this box, first e6a20152c, then bd5ab63c0.

**test_valley_mounts, each alone on this box, one after the other (09:08 to 09:16 UTC, 4 cores; only small file work beside them):**

| commit | ridden tick | standing | live average | posing her | rows |
|---|---|---|---|---|---|
| e6a20152c, batch 9 alone | **124.0 us** | 6.5 us | 195.7 us | 68 us | 111 of 112 |
| bd5ab63c0, with the ride | **150.7 us** | 9.9 us | 211.1 us | 70 us | 111 of 112 |

The one red row of each is this one (100 us allowed), so batch 9 is over it by itself; the ride adds some 27 us, a fifth, to a ridden tick. One run each: GT10 does the same in the order old, new, new, old (1225_083202_motion-cost-b9), that is the better measure of how much of it is chance.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_horse_ride | - | PASS | 52 | 2.8 | 0 | - | bd5ab63c |
| test_every_script_loads | - | PASS | 146 | 2.9 | 0 | - | bd5ab63c |
| test_horse_river_country | - | PASS | 184 | 4.6 | 0 | 1415 | bd5ab63c |
| test_whistle_town | --fixed-fps 60 | PASS | 886 | 4.3 | 0 | 1414 | bd5ab63c |
| test_valley_mounts on e6a20152c, batch 9 alone | - | RED (exit 1) | 238 | 4.5 | 0 | 2829 | e6a20152 |
| test_valley_mounts on bd5ab63c0 | - | RED (exit 1) | 238 | 4.3 | 0 | 2829 | bd5ab63c |

test_valley_mounts on e6a20152c, batch 9 alone, the failing lines:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 124.0 us, idle 6.5 us, live average 195.7 us
SUMMARY 111/112
```

test_valley_mounts on e6a20152c, batch 9 alone, the lines asked for:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 124.0 us, idle 6.5 us, live average 195.7 us
  [PASS] PERF :: posing her whole body (37 joints, four legs solved to the ground) costs under 0.4 ms a tick — 68 us
  [PASS] PERF :: the horse is one MeshInstance3D of one surface, with her tack or without (one draw call, plus its shadow)
```

test_valley_mounts on bd5ab63c0, the failing lines:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 150.7 us, idle 9.9 us, live average 211.1 us
SUMMARY 111/112
```

test_valley_mounts on bd5ab63c0, the lines asked for:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 150.7 us, idle 9.9 us, live average 211.1 us
  [PASS] PERF :: posing her whole body (37 joints, four legs solved to the ground) costs under 0.4 ms a tick — 70 us
  [PASS] PERF :: the horse is one MeshInstance3D of one surface, with her tack or without (one draw call, plus its shadow)
```
