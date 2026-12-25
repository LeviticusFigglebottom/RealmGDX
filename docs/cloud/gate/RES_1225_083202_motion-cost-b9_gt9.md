# Result 1225_083202_motion-cost-b9_gt9 (complete, by GT9)
- branch: claude/prod-motion-ride @ 66a1a634; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 8

**Taken by GT9, 08:45 UTC: OLD NEW NEW OLD on this one machine, one after the other, nothing beside them** (they begin when what runs now has ended).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_valley_mounts (1_OLD) | 66a1a634 | **FAIL** rc=1 | 239 | 4.7 | 0 |
| test_valley_mounts (2_NEW) | df0b7761 | **FAIL** rc=1 | 235 | 4.6 | 0 |
| test_valley_mounts (3_NEW) | df0b7761 | **FAIL** rc=1 | 233 | 4.5 | 0 |
| test_valley_mounts (4_OLD) | 66a1a634 | **FAIL** rc=1 | 229 | 4.7 | 0 |

**test_valley_mounts (1_OLD)** @ 66a1a634 (rc=1, 239 s)
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 161.8 us, idle 8.6 us, live average 183.5 us
SUMMARY 111/112
```

test_valley_mounts (1_OLD) @ 66a1a634, lines asked for:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 161.8 us, idle 8.6 us, live average 183.5 us
  [PASS] PERF :: posing her whole body (37 joints, four legs solved to the ground) costs under 0.4 ms a tick — 84 us
  [PASS] PERF :: the horse is one MeshInstance3D of one surface, with her tack or without (one draw call, plus its shadow)
```

**test_valley_mounts (2_NEW)** @ df0b7761 (rc=1, 235 s)
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 189.8 us, idle 12.2 us, live average 178.3 us
SUMMARY 111/112
```

test_valley_mounts (2_NEW) @ df0b7761, lines asked for:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 189.8 us, idle 12.2 us, live average 178.3 us
  [PASS] PERF :: posing her whole body (37 joints, four legs solved to the ground) costs under 0.4 ms a tick — 84 us
  [PASS] PERF :: the horse is one MeshInstance3D of one surface, with her tack or without (one draw call, plus its shadow)
```

**test_valley_mounts (3_NEW)** @ df0b7761 (rc=1, 233 s)
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 191.7 us, idle 11.6 us, live average 177.2 us
SUMMARY 111/112
```

test_valley_mounts (3_NEW) @ df0b7761, lines asked for:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 191.7 us, idle 11.6 us, live average 177.2 us
  [PASS] PERF :: posing her whole body (37 joints, four legs solved to the ground) costs under 0.4 ms a tick — 85 us
  [PASS] PERF :: the horse is one MeshInstance3D of one surface, with her tack or without (one draw call, plus its shadow)
```

**test_valley_mounts (4_OLD)** @ 66a1a634 (rc=1, 229 s)
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 144.8 us, idle 7.5 us, live average 155.8 us
SUMMARY 111/112
```

test_valley_mounts (4_OLD) @ 66a1a634, lines asked for:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 144.8 us, idle 7.5 us, live average 155.8 us
  [PASS] PERF :: posing her whole body (37 joints, four legs solved to the ground) costs under 0.4 ms a tick — 80 us
  [PASS] PERF :: the horse is one MeshInstance3D of one surface, with her tack or without (one draw call, plus its shadow)
```
