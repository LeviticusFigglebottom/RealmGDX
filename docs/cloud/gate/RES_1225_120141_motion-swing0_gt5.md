# Result 1225_120141_motion-swing0_gt5 (final, 12:20 UTC, by GT5; 2 of 2)
- taken by GT5, 2026-12-25 12:02 UTC
- branch: claude/prod-motion-ride @ c667554d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_valley_mounts_fixed_fps_60 | **red** (exit 1) | 707 | 4.3 | 0 | 2 |
| test_valley_mounts | **red** (exit 5) | 746 | 4.4 | 0 | 2 |



### test_valley_mounts_fixed_fps_60: 12 lines
```
  [PASS] SWING :: tp: mounted while she faces him, view and body end on her heading — view 3.14 -> 0.00 rad off, body 0.00
  [PASS] SWING :: tp: and turn softly, no frame more than 0.15 rad — view 0.051 rad in a frame, hips 0.143
  [PASS] SWING :: fp: mounted while she faces him, view and body end on her heading — view 3.14 -> 0.00 rad off, body 0.00
  [PASS] SWING :: fp: and turn softly, no frame more than 0.15 rad — view 0.051 rad in a frame, hips 0.143
  [PASS] SWING :: forward held meanwhile rides her on the way she faces — she turned 0.00 rad at most and went 3.15 m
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
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 363.2 us, idle 18.1 us, live average 606.1 us
```

### test_valley_mounts: 12 lines
```
  [PASS] SWING :: tp: mounted while she faces him, view and body end on her heading — view 3.14 -> 0.00 rad off, body 0.00
  [PASS] SWING :: tp: and turn softly, no frame more than 0.15 rad — view 0.063 rad in a frame, hips 0.141
  [PASS] SWING :: fp: mounted while she faces him, view and body end on her heading — view 3.14 -> 0.00 rad off, body 0.00
  [PASS] SWING :: fp: and turn softly, no frame more than 0.15 rad — view 0.073 rad in a frame, hips 0.147
  [PASS] SWING :: forward held meanwhile rides her on the way she faces — she turned 0.00 rad at most and went 3.34 m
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
  [FAIL] RIDE :: sprint held gallops — 0.00 m/s halt refusal { &"water": 431 }
  [FAIL] RIDE :: the gallop drains her stamina — 100.0 -> 100.0
  [FAIL] RIDE :: the boom and FOV grow with the gait — boom 5.60 -> 5.00, fov +0.0
  [FAIL] RIDE :: the rider is carried at her speed (what the wildlife reads) — sneak
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 422.4 us, idle 22.3 us, live average 497.2 us
```

## Notes
- **The answer: no. Without the ride (c667554d) every SWING row is green, bare and with --fixed-fps 60, twelve rows each.** It is close, though: the hips turn 0.147 rad in a frame at most, bare, and 0.143 at 60, where 0.15 is allowed. Two other games ran beside. Not asked, but seen: in the bare run the gallop's four RIDE rows are red, the horse with sprint held stands before water ({water: 431}); with fixed 60 they are green.
- Put right: the 0.15 rad of 'turn softly' holds for the view alone, which had 0.063 and 0.073 bare, so it is not close; the 0.147 GT5 called close is the hips, printed beside it and without a limit. The runs with the ride stand in RES_1225_120158_motion-swing1_gt5.
