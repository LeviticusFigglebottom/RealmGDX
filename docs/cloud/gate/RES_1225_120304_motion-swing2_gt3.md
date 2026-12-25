# Result 1225_120304_motion-swing2_gt3 (final, 12:12 UTC, by GT3)
- branch: claude/prod-motion-ride @ f3e220c35; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**The mended SWING measure: 0.051 rad in a frame, in both views, under load (limit 0.15; it was 0.157 when red).** Bare (no --fixed-fps), on four cores with two other jobs beside it all the time (a dungeon played by hand and data_tools). All twelve SWING rows pass:
    [PASS] SWING :: tp: mounted while she faces him, view and body end on her heading — view 3.14 -> 0.00 rad off, body 0.00
    [PASS] SWING :: tp: and turn softly, no frame more than 0.15 rad — view 0.051 rad in a frame, hips 0.201
    [PASS] SWING :: fp: mounted while she faces him, view and body end on her heading — view 3.14 -> 0.00 rad off, body 0.00
    [PASS] SWING :: fp: and turn softly, no frame more than 0.15 rad — view 0.051 rad in a frame, hips 0.221
    [PASS] SWING :: forward held meanwhile rides her on the way she faces — she turned 0.00 rad at most and went 3.88 m
    [PASS] SWING :: the mouse turns the view meanwhile, and from then on it is his — by hand 0.168 rad, afterwards 0.0000
    [PASS] SWING :: a blow ends the turn where it is — afterwards 0.0000 rad
    [PASS] SWING :: getting off ends the turn where it is — afterwards 0.0000 rad
    [PASS] SWING :: an open page ends the turn where it is — afterwards 0.0000 rad
    [PASS] SWING :: and closing the page does not start it again
    [PASS] SWING :: Reduce Camera Motion: the view is on her heading at once
    [PASS] SWING :: planted: a view that jumps is over the measure — 3.14 rad

The one red of 112 is PERF, the tick cost, measured on this full box: no judgement.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_valley_mounts

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_valley_mounts | **red** | 383 | 4.4 | 1 |

test_valley_mounts:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 222.1 us, idle 6.7 us, live average 296.4 us
```
