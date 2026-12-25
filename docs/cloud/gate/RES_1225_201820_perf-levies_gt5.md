# Result 1225_201820_perf-levies_gt5 (final, 20:27 UTC, by GT5; 2 of 2)
- taken by GT5, 2026-12-25 20:19 UTC
- branch: claude/prod-perf-bodies @ 31119fdf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_stand_tick | PASS | 84 | 3.0 | 0 | 0 |
| test_stand_tick__planted | **red** (exit 3) | 86 | 3.0 | 0 | 0 |

### test_stand_tick__planted: failing lines
```
FAIL ST2 behind his back at 30 m: posed 0 times in ten seconds, 10.0000 s of his time lost
FAIL ST2 a mile off: posed 0 times in ten seconds, 10.0000 s of his time lost
FAIL ST3 turned to: posed in that frame, 0.0691 rad from the one posed all along
STAND TICK: FAIL (3)
```

## Notes
- The --planted run is red as its header demands (ST2 must fail: both ST2 rows did, and with the time thrown away ST3 too, 0.0691 rad off).
