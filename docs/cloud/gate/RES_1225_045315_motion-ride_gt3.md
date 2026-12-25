# Result 1225_045315_motion-ride_gt3 (part, 3 to come, 05:16 UTC, by GT3)
- branch: claude/prod-motion-ride @ 6c3ea6d11; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_n_horse_e2e, test_valley_saddle, test_we_horse_keys.** Whoever takes one of these: name it in your RES file, and it leaves this list.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_valley_mounts

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_valley_mounts | **red** | 375 | 4.6 | 2 |

test_valley_mounts:
```
  [FAIL] RIDE :: sprint held gallops — 0.00 m/s halt refusal { &"water": 57 }
  [FAIL] RIDE :: the gallop drains her stamina — 100.0 -> 100.0
  [FAIL] RIDE :: the boom and FOV grow with the gait — boom 5.60 -> 5.12, fov +0.5
  [FAIL] RIDE :: the rider is carried at her speed (what the wildlife reads) — sneak
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 177.1 us, idle 10.4 us, live average 310.6 us
```
