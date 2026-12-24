# Result 1224_021702_perf-key-looks (complete, by GT6)
- branch: claude/prod-key-looks @ 1bdac007; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 8

**The branch is not slower than the trunk.** Alone on this box, ridden tick (100 us allowed): key-looks 1bdac007 100.9 and 97.2 us; trunk 37ceeb025 105.3 us and what the row "trunk_again" shows below. The limit lies where this machine stands (GT4's box gave 80 us for batch 5), so red or green here is chance.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_valley_mounts | 1bdac007 | **FAIL** rc=1 | 227 | 3.6 | 0 |
| test_valley_mounts (again) | 1bdac007 | pass | 203 | 3.7 | 0 |
| test_valley_mounts (trunk) | 37ceeb02 | **FAIL** rc=1 | 190 | 3.7 | 0 |
| test_valley_mounts (trunk_again) | 37ceeb02 | pass | 190 | 3.7 | 0 |

**test_valley_mounts** @ 1bdac007 (rc=1, 227 s)
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 100.9 us, idle 5.7 us, live average 164.8 us
SUMMARY 111/112
```

test_valley_mounts @ 1bdac007, lines asked for:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 100.9 us, idle 5.7 us, live average 164.8 us
  [PASS] PERF :: posing her whole body (37 joints, four legs solved to the ground) costs under 0.4 ms a tick — 72 us
  [PASS] PERF :: the horse is one MeshInstance3D of one surface, with her tack or without (one draw call, plus its shadow)
```

test_valley_mounts (again) @ 1bdac007, lines asked for:
```
  [PASS] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 97.2 us, idle 5.6 us, live average 143.5 us
  [PASS] PERF :: posing her whole body (37 joints, four legs solved to the ground) costs under 0.4 ms a tick — 77 us
  [PASS] PERF :: the horse is one MeshInstance3D of one surface, with her tack or without (one draw call, plus its shadow)
```

**test_valley_mounts (trunk)** @ 37ceeb02 (rc=1, 190 s)
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 105.3 us, idle 5.8 us, live average 144.1 us
SUMMARY 111/112
```

test_valley_mounts (trunk) @ 37ceeb02, lines asked for:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 105.3 us, idle 5.8 us, live average 144.1 us
  [PASS] PERF :: posing her whole body (37 joints, four legs solved to the ground) costs under 0.4 ms a tick — 66 us
  [PASS] PERF :: the horse is one MeshInstance3D of one surface, with her tack or without (one draw call, plus its shadow)
```

test_valley_mounts (trunk_again) @ 37ceeb02, lines asked for:
```
  [PASS] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 99.5 us, idle 6.0 us, live average 114.5 us
  [PASS] PERF :: posing her whole body (37 joints, four legs solved to the ground) costs under 0.4 ms a tick — 66 us
  [PASS] PERF :: the horse is one MeshInstance3D of one surface, with her tack or without (one draw call, plus its shadow)
```
