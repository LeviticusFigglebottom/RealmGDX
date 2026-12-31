# Result 1231_213452_motion-ride8-p4_gt5 (FINAL, 22:36 UTC, by GT5; 1 of 4)
- taken by GT5, 2026-12-31 21:46 UTC
- branch: claude/prod-motion-p4 @ 64508b28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_ride_smooth_144 | **red** (exit -15) | 186 | 3.4 | 0 | 0 |

Nothing to come here.

### test_ride_smooth_144: failing lines
```
  [FAIL] RIDE 144 a second, rough, trot (6.0 m/s): his hips 27.6 m/s2 at the sharpest, 11.1 all along, 29.0 cm up and down
  [FAIL] RIDE 144 a second, rough, gallop (10.7 m/s): his hips 24.2 m/s2 at the sharpest, 11.2 all along, 29.2 cm up and down
```

## Notes
- **No verdict from here:** replaced by 1231_222542_motion-ride10-p4 at the lane's word. test_ride_smooth_144 was broken off by hand; the others had not begun. The exit -15 is that hand, but the two rows above are the game's: they were red before it was broken off (rough ground at 144, trot 27.6 and gallop 24.2 m/s2 at the sharpest). On 813d1425 the suite was green here. Look at them in ride10.
