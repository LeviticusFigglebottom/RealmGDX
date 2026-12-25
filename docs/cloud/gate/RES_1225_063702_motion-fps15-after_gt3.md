# Result 1225_063702_motion-fps15-after_gt3 (final, 07:24 UTC, by GT3)
- branch: claude/prod-motion-ride @ 7707490c5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**The cure holds. test_valley_mounts at 15 frames a second: 111 of 112 on 7707490c5, against 107 of 112 on c1f8cea8e (1225_063624, before).** The four RIDE rows (gallop, stamina, boom, carried at her speed) are green at a quarter of the frames. Left is PERF alone, 254 us a ridden tick of 100, on a full box.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_valley_mounts.fixed_fps_15

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_valley_mounts.fixed_fps_15 | **red** | 367 | 4.5 | 1 |

test_valley_mounts.fixed_fps_15:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 254.4 us, idle 12.5 us, live average 224.7 us
```
