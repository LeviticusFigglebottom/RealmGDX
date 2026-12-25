# Result 1225_104936_perf-horse2_gt4 (final)
- branch: claude/prod-perf-mounts; run on 6af7c4f1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 3 pass, 1 not green; SCRIPT ERROR 0

**test_valley_mounts, 110 of 112.**
- **PERF: 114.0 us a ridden tick, 4.3 standing** (100 and 10 allowed), with other jobs beside it. Batch 9 without this, on this box today: 124.0 alone, 123.5 with one job beside; with the ride 121.9. So some 10 us better, still over.
- **SWING, 0.151 rad in a frame for 0.15: the load, not the horse.** It counts what the view turns from one drawn frame to the next, and a long frame turns more: today 0.064, 0.140 and now 0.151 on this box, for the same turn.

test_horse_ride: green, "a ridden tick costs" 35.3 us (that row mostly measures a horse that stands before a cliff, see RES_1225_101523_motion-cost4_gt4). Every script loads.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_horse_ride | - | PASS | 59 | 2.9 | 0 | - | 6af7c4f1 |
| test_every_script_loads | - | PASS | 162 | 3.1 | 0 | - | 6af7c4f1 |
| test_horse_asks | - | PASS | 44 | 2.9 | 0 | - | 6af7c4f1 |
| test_valley_mounts | - | RED (exit 2) | 287 | 4.5 | 0 | 2829 | 6af7c4f1 |

test_horse_ride, the lines asked for:
```
  [PASS] PERF :: a ridden tick costs under 100 us — 35.3 us
```

test_valley_mounts, the failing lines:
```
  [FAIL] SWING :: tp: and turn softly, no frame more than 0.15 rad — view 0.151 rad in a frame, hips 0.168
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 114.0 us, idle 4.3 us, live average 224.1 us
SUMMARY 110/112
```

test_valley_mounts, the lines asked for:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 114.0 us, idle 4.3 us, live average 224.1 us
  [PASS] PERF :: posing her whole body (37 joints, four legs solved to the ground) costs under 0.4 ms a tick — 68 us
  [PASS] PERF :: the horse is one MeshInstance3D of one surface, with her tack or without (one draw call, plus its shadow)
```
