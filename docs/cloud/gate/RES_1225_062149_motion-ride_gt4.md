# Result 1225_062149_motion-ride_gt4 (final)
- branch: claude/prod-motion-ride; run on c1f8cea8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_valley_mounts | - | RED (exit 1) | 272 | 4.5 | 0 | 2829 | c1f8cea8 |

test_valley_mounts, the failing lines:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 166.5 us, idle 9.7 us, live average 243.6 us
SUMMARY 111/112
```
