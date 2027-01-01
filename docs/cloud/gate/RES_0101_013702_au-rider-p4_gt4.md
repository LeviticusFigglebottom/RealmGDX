# Result 0101_013702_au-rider-p4_gt4 (FINAL)
- branch: claude/cloud-au-p4-rider; run on fd4aa5db; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 0

**world_audio_bridge green; valley_mounts 111 of 112, and the one row was the clock:** ridden 112.7 us with another game beside it, 72.8 us alone (under 100), idle 1.9 us, live average 116.2 us.
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_world_audio_bridge | --fixed-fps 60 | PASS | 58 | 3.6 | 0 | - | fd4aa5db |
| test_valley_mounts | - | RED (exit 1) | 295 | 5.1 | 0 | 2 | fd4aa5db |
| test_valley_mounts (again, alone) | - | PASS | 252 | 5.0 | 0 | 2 | fd4aa5db |

test_valley_mounts, the failing lines:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 112.7 us, idle 3.4 us, live average 141.3 us
SUMMARY 111/112
```

test_valley_mounts, the lines asked for:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 112.7 us, idle 3.4 us, live average 141.3 us
  [PASS] PERF :: posing her whole body (37 joints, four legs solved to the ground) costs under 0.4 ms a tick — 143 us
  [PASS] PERF :: the horse is one MeshInstance3D of one surface, with her tack or without (one draw call, plus its shadow)
```

test_valley_mounts (again, alone), the lines asked for:
```
  [PASS] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 72.8 us, idle 1.9 us, live average 116.2 us
  [PASS] PERF :: posing her whole body (37 joints, four legs solved to the ground) costs under 0.4 ms a tick — 86 us
  [PASS] PERF :: the horse is one MeshInstance3D of one surface, with her tack or without (one draw call, plus its shadow)
```
