# Result 1231_202145_motion-walkold-p4_gt5 (FINAL, 21:05 UTC, by GT5; 2 of 2)
- taken by GT5, 2026-12-31 20:24 UTC; the request names the SAME commit as motion-walknew-p4 (2fb58f6f), so the old side runs on batch 11, fab4e31a, where the branch began; if another old one was meant, please name it
- claude/prod-motion-cloak-p4 @ fab4e31a; Godot 4.8-beta5 Linux headless (no GPU)

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_walk_smooth_crowds_60_old_first | **red** (exit 1) | 173 | 6.8 | 0 | 0 |
| test_walk_smooth_crowds_60_old_second | **red** (exit 1) | 177 | 6.8 | 0 | 0 |



### test_walk_smooth_crowds_60_old_first: 43 lines
```
== test_walk_smooth ==
    settlement on foot 0-6 m   walkers  3  walk    9.8 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.04
  [PASS] crowds@60 settlement on foot 0-6 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement on foot 0-6 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement on foot 0-6 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement on foot 0-6 m feet -- the standing foot moves at 0.04 of the body's speed, 0 frames a foot jumps
    settlement on foot 6-18 m  walkers  6  walk   38.6 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.05
  [PASS] crowds@60 settlement on foot 6-18 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement on foot 6-18 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement on foot 6-18 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement on foot 6-18 m feet -- the standing foot moves at 0.05 of the body's speed, 0 frames a foot jumps
    settlement on foot 18-33 m walkers  2  walk    4.8 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.04
  [PASS] crowds@60 settlement on foot 18-33 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement on foot 18-33 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement on foot 18-33 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement on foot 18-33 m feet -- the standing foot moves at 0.04 of the body's speed, 0 frames a foot jumps
    settlement on foot 33-60 m walkers  1  walk    5.4 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.08
  [PASS] crowds@60 settlement on foot 33-60 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement on foot 33-60 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement on foot 33-60 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement on foot 33-60 m feet -- the standing foot moves at 0.08 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 0-6 m    walkers  2  walk    9.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.00
  [PASS] crowds@60 Belorgard on foot 0-6 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 Belorgard on foot 0-6 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 Belorgard on foot 0-6 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 Belorgard on foot 0-6 m feet -- the standing foot moves at 0.00 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 6-18 m   walkers  2  walk   23.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.00
  [PASS] crowds@60 Belorgard on foot 6-18 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 Belorgard on foot 6-18 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 Belorgard on foot 6-18 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 Belorgard on foot 6-18 m feet -- the standing foot moves at 0.00 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 18-33 m  walkers  4  walk    8.6 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.13
  [PASS] crowds@60 Belorgard on foot 18-33 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 Belorgard on foot 18-33 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 Belorgard on foot 18-33 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 Belorgard on foot 18-33 m feet -- the standing foot moves at 0.13 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 33-60 m  walkers  2  walk    9.6 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.26
  [PASS] crowds@60 Belorgard on foot 33-60 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 Belorgard on foot 33-60 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 Belorgard on foot 33-60 m stride -- covers 1.00 m for each metre the legs walk
  [FAIL] crowds@60 Belorgard on foot 33-60 m feet -- the standing foot moves at 0.26 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 60-125 m walkers  0  walk    0.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 0.00  jitter 0.00  slide 0.00
== test_walk_smooth: 55 passed, 1 failed ==
```

### test_walk_smooth_crowds_60_old_first: failing lines
```
  [FAIL] crowds@60 Belorgard on foot 33-60 m feet -- the standing foot moves at 0.26 of the body's speed, 0 frames a foot jumps
```

### test_walk_smooth_crowds_60_old_second: 43 lines
```
== test_walk_smooth ==
    settlement on foot 0-6 m   walkers  3  walk    9.8 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.04
  [PASS] crowds@60 settlement on foot 0-6 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement on foot 0-6 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement on foot 0-6 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement on foot 0-6 m feet -- the standing foot moves at 0.04 of the body's speed, 0 frames a foot jumps
    settlement on foot 6-18 m  walkers  6  walk   38.6 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.05
  [PASS] crowds@60 settlement on foot 6-18 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement on foot 6-18 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement on foot 6-18 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement on foot 6-18 m feet -- the standing foot moves at 0.05 of the body's speed, 0 frames a foot jumps
    settlement on foot 18-33 m walkers  2  walk    4.8 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.04
  [PASS] crowds@60 settlement on foot 18-33 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement on foot 18-33 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement on foot 18-33 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement on foot 18-33 m feet -- the standing foot moves at 0.04 of the body's speed, 0 frames a foot jumps
    settlement on foot 33-60 m walkers  1  walk    5.4 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.08
  [PASS] crowds@60 settlement on foot 33-60 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement on foot 33-60 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement on foot 33-60 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement on foot 33-60 m feet -- the standing foot moves at 0.08 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 0-6 m    walkers  2  walk    9.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.00
  [PASS] crowds@60 Belorgard on foot 0-6 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 Belorgard on foot 0-6 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 Belorgard on foot 0-6 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 Belorgard on foot 0-6 m feet -- the standing foot moves at 0.00 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 6-18 m   walkers  2  walk   23.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.00
  [PASS] crowds@60 Belorgard on foot 6-18 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 Belorgard on foot 6-18 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 Belorgard on foot 6-18 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 Belorgard on foot 6-18 m feet -- the standing foot moves at 0.00 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 18-33 m  walkers  4  walk    8.6 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.13
  [PASS] crowds@60 Belorgard on foot 18-33 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 Belorgard on foot 18-33 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 Belorgard on foot 18-33 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 Belorgard on foot 18-33 m feet -- the standing foot moves at 0.13 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 33-60 m  walkers  2  walk    9.6 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.26
  [PASS] crowds@60 Belorgard on foot 33-60 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 Belorgard on foot 33-60 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 Belorgard on foot 33-60 m stride -- covers 1.00 m for each metre the legs walk
  [FAIL] crowds@60 Belorgard on foot 33-60 m feet -- the standing foot moves at 0.26 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 60-125 m walkers  0  walk    0.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 0.00  jitter 0.00  slide 0.00
== test_walk_smooth: 55 passed, 1 failed ==
```

### test_walk_smooth_crowds_60_old_second: failing lines
```
  [FAIL] crowds@60 Belorgard on foot 33-60 m feet -- the standing foot moves at 0.26 of the body's speed, 0 frames a foot jumps
```

## Notes
- Old side, first run (fab4e31a): one row red, Belorgard on foot 33-60 m feet: the standing foot moves at 0.26 of the body's speed (0.25 allowed), 0 frames a foot jumps. The nearer rows: 0.00, 0.00 and 0.13. So that row is at its bound on the old build already.
- Old side, second run: the same row red with the same figure, 0.26. So it does not swing: on fab4e31a Belorgard on foot 33-60 m stands at 0.26 twice, everything else green, 55 of 56. A red of it on the new side at 0.26 is old.
