# Result 1225_120158_motion-swing1_gt5 (final, 12:43 UTC, by GT5; 2 of 2)
- taken by GT5, 2026-12-25 12:22 UTC
- branch: claude/prod-motion-ride @ 43c53166; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_valley_mounts | **red** (exit 1) | 459 | 4.2 | 0 | 2 |
| test_valley_mounts_fixed_fps_60 | **red** (exit 1) | 451 | 4.4 | 0 | 2 |



### test_valley_mounts: 12 lines
```
  [PASS] SWING :: tp: mounted while she faces him, view and body end on her heading — view 3.14 -> 0.00 rad off, body 0.00
  [PASS] SWING :: tp: and turn softly, no frame more than 0.15 rad — view 0.079 rad in a frame, hips 0.190
  [PASS] SWING :: fp: mounted while she faces him, view and body end on her heading — view 3.14 -> 0.00 rad off, body 0.00
  [PASS] SWING :: fp: and turn softly, no frame more than 0.15 rad — view 0.087 rad in a frame, hips 0.170
  [PASS] SWING :: forward held meanwhile rides her on the way she faces — she turned 0.00 rad at most and went 3.80 m
  [PASS] SWING :: the mouse turns the view meanwhile, and from then on it is his — by hand 0.168 rad, afterwards 0.0000
  [PASS] SWING :: a blow ends the turn where it is — afterwards 0.0000 rad
  [PASS] SWING :: getting off ends the turn where it is — afterwards 0.0000 rad
  [PASS] SWING :: an open page ends the turn where it is — afterwards 0.0000 rad
  [PASS] SWING :: and closing the page does not start it again
  [PASS] SWING :: Reduce Camera Motion: the view is on her heading at once
  [PASS] SWING :: planted: a view that jumps is over the measure — 3.14 rad
```

### test_valley_mounts: failing lines
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 237.5 us, idle 8.7 us, live average 240.4 us
```

### test_valley_mounts_fixed_fps_60: 12 lines
```
  [PASS] SWING :: tp: mounted while she faces him, view and body end on her heading — view 3.14 -> 0.00 rad off, body 0.00
  [PASS] SWING :: tp: and turn softly, no frame more than 0.15 rad — view 0.051 rad in a frame, hips 0.143
  [PASS] SWING :: fp: mounted while she faces him, view and body end on her heading — view 3.14 -> 0.00 rad off, body 0.00
  [PASS] SWING :: fp: and turn softly, no frame more than 0.15 rad — view 0.051 rad in a frame, hips 0.143
  [PASS] SWING :: forward held meanwhile rides her on the way she faces — she turned 0.00 rad at most and went 3.64 m
  [PASS] SWING :: the mouse turns the view meanwhile, and from then on it is his — by hand 0.168 rad, afterwards 0.0000
  [PASS] SWING :: a blow ends the turn where it is — afterwards 0.0000 rad
  [PASS] SWING :: getting off ends the turn where it is — afterwards 0.0000 rad
  [PASS] SWING :: an open page ends the turn where it is — afterwards 0.0000 rad
  [PASS] SWING :: and closing the page does not start it again
  [PASS] SWING :: Reduce Camera Motion: the view is on her heading at once
  [PASS] SWING :: planted: a view that jumps is over the measure — 3.14 rad
```

### test_valley_mounts_fixed_fps_60: failing lines
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 256.6 us, idle 9.5 us, live average 313.6 us
```
