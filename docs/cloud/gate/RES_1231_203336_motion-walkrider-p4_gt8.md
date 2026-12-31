# Result 1231_203336_motion-walkrider-p4_gt8 (part, 1 to come, 20:46 UTC, by GT8)
- branch: claude/prod-motion-p4@51ebd9dc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_walk_smooth_crowds60_first | **FAIL** | 1 | 132 | 0 | 0 |
| test_walk_smooth_crowds60_second | **FAIL** | 1 | 135 | 0 | 0 |

**test_walk_smooth_crowds60_first** (rc=1, 132 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

== test_walk_smooth ==
  [PASS] PLANTED smooth -- smooth                     walkers  1  walk    6.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.03
  [PASS] PLANTED clock stutter caught -- half-second clock          walkers  1  walk    6.0 s  lurch   11  stall  348 (longest 0.48 s)  back   0 (0.000 m)  pop 11  snap  0  foot_pop  22  worst jump 0.696 m  match 0.92  jitter 5.17  slide 0.03
  [PASS] PLANTED backward blip caught -- step back                  walkers  1  walk    6.0 s  lurch    8  stall    7 (longest 0.02 s)  back   7 (0.006 m)  pop  0  snap  0  foot_pop   0  worst jump 0.030 m  match 1.01  jitter 0.21  slide 0.03
  [PASS] PLANTED skating caught -- skating                    walkers  1  walk    6.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop  24  worst jump 0.000 m  match 1.00  jitter 0.00  slide 1.40
 -- crowds at 60 fps (82 s)
    NOTE settlement settlement_hamlet_1, 36 residents, most on the street at 10.33 h (6 walking)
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
    settlement at a gallop 0-6 m walkers  3  walk    2.6 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.18
  [PASS] crowds@60 settlement at a gallop 0-6 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement at a gallop 0-6 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement at a gallop 0-6 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement at a gallop 0-6 m feet -- the standing foot moves at 0.18 of the body's speed, 0 frames a foot jumps
    settlement at a gallop 6-18 m walkers  7  walk   13.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   4  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.15
  [PASS] crowds@60 settlement at a gallop 6-18 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement at a gallop 6-18 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement at a gallop 6-18 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement at a gallop 6-18 m feet -- the standing foot moves at 0.15 of the body's speed, 4 frames a foot jumps
    settlement at a gallop 18-33 m walkers  7  walk   23.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.02
  [PASS] crowds@60 settlement at a gallop 18-33 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement at a gallop 18-33 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement at a gallop 18-33 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement at a gallop 18-33 m feet -- the standing foot moves at 0.02 of the body's speed, 0 frames a foot jumps
    settlement at a gallop 33-60 m walkers  7  walk   29.1 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.06
  [PASS] crowds@60 settlement at a gallop 33-60 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement at a gallop 33-60 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement at a gallop 33-60 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement at a gallop 33-60 m feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
    settlement at a gallop 60-125 m walkers  7  walk   10.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.06
  [PASS] crowds@60 settlement at a gallop 60-125 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement at a gallop 60-125 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement at a gallop 60-125 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement at a gallop 60-125 m feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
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
    NOTE crowds at 60 fps done, engine physics 60/s, the tree's own interpolation off
== test_walk_smooth: 55 passed, 1 failed ==
```

**test_walk_smooth_crowds60_second** (rc=1, 135 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

== test_walk_smooth ==
  [PASS] PLANTED smooth -- smooth                     walkers  1  walk    6.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.03
  [PASS] PLANTED clock stutter caught -- half-second clock          walkers  1  walk    6.0 s  lurch   11  stall  348 (longest 0.48 s)  back   0 (0.000 m)  pop 11  snap  0  foot_pop  22  worst jump 0.696 m  match 0.92  jitter 5.17  slide 0.03
  [PASS] PLANTED backward blip caught -- step back                  walkers  1  walk    6.0 s  lurch    8  stall    7 (longest 0.02 s)  back   7 (0.006 m)  pop  0  snap  0  foot_pop   0  worst jump 0.030 m  match 1.01  jitter 0.21  slide 0.03
  [PASS] PLANTED skating caught -- skating                    walkers  1  walk    6.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop  24  worst jump 0.000 m  match 1.00  jitter 0.00  slide 1.40
 -- crowds at 60 fps (92 s)
    NOTE settlement settlement_hamlet_1, 36 residents, most on the street at 10.33 h (6 walking)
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
    settlement at a gallop 0-6 m walkers  3  walk    2.6 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.18
  [PASS] crowds@60 settlement at a gallop 0-6 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement at a gallop 0-6 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement at a gallop 0-6 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement at a gallop 0-6 m feet -- the standing foot moves at 0.18 of the body's speed, 0 frames a foot jumps
    settlement at a gallop 6-18 m walkers  7  walk   13.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   4  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.15
  [PASS] crowds@60 settlement at a gallop 6-18 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement at a gallop 6-18 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement at a gallop 6-18 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement at a gallop 6-18 m feet -- the standing foot moves at 0.15 of the body's speed, 4 frames a foot jumps
    settlement at a gallop 18-33 m walkers  7  walk   23.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.02
  [PASS] crowds@60 settlement at a gallop 18-33 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement at a gallop 18-33 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement at a gallop 18-33 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement at a gallop 18-33 m feet -- the standing foot moves at 0.02 of the body's speed, 0 frames a foot jumps
    settlement at a gallop 33-60 m walkers  7  walk   29.1 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.06
  [PASS] crowds@60 settlement at a gallop 33-60 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement at a gallop 33-60 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement at a gallop 33-60 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement at a gallop 33-60 m feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
    settlement at a gallop 60-125 m walkers  7  walk   10.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.06
  [PASS] crowds@60 settlement at a gallop 60-125 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement at a gallop 60-125 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement at a gallop 60-125 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement at a gallop 60-125 m feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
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
    NOTE crowds at 60 fps done, engine physics 60/s, the tree's own interpolation off
== test_walk_smooth: 55 passed, 1 failed ==
```

**Taken by GT8, 20:35 UTC: test_walk_smooth.** What is not named here is free.

**Belorgard on foot, feet, 33 to 60 m at 60 fps: 0.26 on 51ebd9dc and 0.26 on the earlier 37c17bf1 (1231_191922), the same row each time.** 0 to 6 m 0.00, 6 to 18 m 0.00, 18 to 33 m 0.13. On older branches of 30 December and before the row was green with 0.13 to 0.15 (other RES pages); the old side fab4e31a stands with GT5 (motion-walkold-p4).

