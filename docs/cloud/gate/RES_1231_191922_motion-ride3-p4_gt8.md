# Result 1231_191922_motion-ride3-p4_gt8 (FINAL, 20:56 UTC, by GT8)
- branch: claude/prod-motion-p4@37c17bf1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_ride_pose | PASS | 0 | 51 | 0 | 1 |
| test_ride_smooth | PASS | 0 | 290 | 0 | 0 |
| test_walk_smooth | **FAIL** | 5 | 1180 | 0 | 0 |

**test_ride_pose** (rc=0, 51 s)
```
SUMMARY 63/63
```

**test_ride_smooth** (rc=0, 290 s)
```
== test_ride_smooth: 138 passed, 0 failed ==
```

**test_walk_smooth** (rc=5, 1180 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

== test_walk_smooth ==
  [PASS] PLANTED smooth -- smooth                     walkers  1  walk    6.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.03
  [PASS] PLANTED clock stutter caught -- half-second clock          walkers  1  walk    6.0 s  lurch   11  stall  348 (longest 0.48 s)  back   0 (0.000 m)  pop 11  snap  0  foot_pop  22  worst jump 0.696 m  match 0.92  jitter 5.17  slide 0.03
  [PASS] PLANTED backward blip caught -- step back                  walkers  1  walk    6.0 s  lurch    8  stall    7 (longest 0.02 s)  back   7 (0.006 m)  pop  0  snap  0  foot_pop   0  worst jump 0.030 m  match 1.01  jitter 0.21  slide 0.03
  [PASS] PLANTED skating caught -- skating                    walkers  1  walk    6.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop  24  worst jump 0.000 m  match 1.00  jitter 0.00  slide 1.40
 -- crowds at 30 fps (114 s)
    NOTE settlement settlement_hamlet_1, 36 residents, most on the street at 10.33 h (6 walking)
    settlement on foot 0-6 m   walkers  3  walk   12.4 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.12
  [PASS] crowds@30 settlement on foot 0-6 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 settlement on foot 0-6 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 settlement on foot 0-6 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@30 settlement on foot 0-6 m feet -- the standing foot moves at 0.12 of the body's speed, 0 frames a foot jumps
    settlement on foot 6-18 m  walkers  6  walk   36.1 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.04
  [PASS] crowds@30 settlement on foot 6-18 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 settlement on foot 6-18 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 settlement on foot 6-18 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@30 settlement on foot 6-18 m feet -- the standing foot moves at 0.04 of the body's speed, 0 frames a foot jumps
    settlement on foot 18-33 m walkers  2  walk    7.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.04
  [PASS] crowds@30 settlement on foot 18-33 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 settlement on foot 18-33 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 settlement on foot 18-33 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@30 settlement on foot 18-33 m feet -- the standing foot moves at 0.04 of the body's speed, 0 frames a foot jumps
    settlement on foot 33-60 m walkers  1  walk    2.9 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.05
  [PASS] crowds@30 settlement on foot 33-60 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 settlement on foot 33-60 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 settlement on foot 33-60 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@30 settlement on foot 33-60 m feet -- the standing foot moves at 0.05 of the body's speed, 0 frames a foot jumps
    settlement at a gallop 0-6 m walkers  2  walk    2.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 0.99  jitter 0.02  slide 0.08
  [PASS] crowds@30 settlement at a gallop 0-6 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 settlement at a gallop 0-6 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 settlement at a gallop 0-6 m stride -- covers 0.99 m for each metre the legs walk
  [PASS] crowds@30 settlement at a gallop 0-6 m feet -- the standing foot moves at 0.08 of the body's speed, 0 frames a foot jumps
    settlement at a gallop 6-18 m walkers  6  walk   15.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   1  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.08
  [PASS] crowds@30 settlement at a gallop 6-18 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 settlement at a gallop 6-18 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 settlement at a gallop 6-18 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@30 settlement at a gallop 6-18 m feet -- the standing foot moves at 0.08 of the body's speed, 1 frames a foot jumps
    settlement at a gallop 18-33 m walkers  7  walk   22.2 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.07
  [PASS] crowds@30 settlement at a gallop 18-33 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 settlement at a gallop 18-33 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 settlement at a gallop 18-33 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@30 settlement at a gallop 18-33 m feet -- the standing foot moves at 0.07 of the body's speed, 0 frames a foot jumps
    settlement at a gallop 33-60 m walkers  7  walk   27.1 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.07
  [PASS] crowds@30 settlement at a gallop 33-60 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 settlement at a gallop 33-60 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 settlement at a gallop 33-60 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@30 settlement at a gallop 33-60 m feet -- the standing foot moves at 0.07 of the body's speed, 0 frames a foot jumps
    settlement at a gallop 60-125 m walkers  6  walk    9.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.03
  [PASS] crowds@30 settlement at a gallop 60-125 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 settlement at a gallop 60-125 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 settlement at a gallop 60-125 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@30 settlement at a gallop 60-125 m feet -- the standing foot moves at 0.03 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 0-6 m    walkers  1  walk    6.9 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.01
  [PASS] crowds@30 Belorgard on foot 0-6 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 Belorgard on foot 0-6 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 Belorgard on foot 0-6 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@30 Belorgard on foot 0-6 m feet -- the standing foot moves at 0.01 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 6-18 m   walkers  2  walk   18.7 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.00
  [PASS] crowds@30 Belorgard on foot 6-18 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 Belorgard on foot 6-18 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 Belorgard on foot 6-18 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@30 Belorgard on foot 6-18 m feet -- the standing foot moves at 0.00 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 18-33 m  walkers  4  walk   18.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.11
  [PASS] crowds@30 Belorgard on foot 18-33 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 Belorgard on foot 18-33 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 Belorgard on foot 18-33 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@30 Belorgard on foot 18-33 m feet -- the standing foot moves at 0.11 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 33-60 m  walkers  2  walk   11.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.04  slide 0.22
  [PASS] crowds@30 Belorgard on foot 33-60 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 Belorgard on foot 33-60 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 Belorgard on foot 33-60 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@30 Belorgard on foot 33-60 m feet -- the standing foot moves at 0.22 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 60-125 m walkers  0  walk    0.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 0.00  jitter 0.00  slide 0.00
    NOTE crowds at 30 fps done, engine physics 60/s, the tree's own interpolation off
 -- crowds at 60 fps (66 s)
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
 -- crowds at 144 fps (59 s)
  [FAIL] crowds@144 rows -- no measurement came back: Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

Killed

 -- actor at 30 fps (49 s)
    RigActor walk              walkers  1  walk    6.5 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.04  slide 0.14
  [PASS] actor@30 RigActor walk blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] actor@30 RigActor walk pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] actor@30 RigActor walk stride -- covers 1.00 m for each metre the legs walk
  [PASS] actor@30 RigActor walk feet -- the standing foot moves at 0.14 of the body's speed, 0 frames a foot jumps
    NOTE actor at 30 fps done, engine physics 60/s, the tree's own interpolation off
 -- actor at 60 fps (48 s)
    RigActor walk              walkers  1  walk    6.5 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.16
  [PASS] actor@60 RigActor walk blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] actor@60 RigActor walk pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] actor@60 RigActor walk stride -- covers 1.00 m for each metre the legs walk
  [PASS] actor@60 RigActor walk feet -- the standing foot moves at 0.16 of the body's speed, 0 frames a foot jumps
    NOTE actor at 60 fps done, engine physics 60/s, the tree's own interpolation off
 -- actor at 144 fps (55 s)
    RigActor walk              walkers  1  walk    6.5 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.17
  [PASS] actor@144 RigActor walk blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] actor@144 RigActor walk pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] actor@144 RigActor walk stride -- covers 1.00 m for each metre the legs walk
  [PASS] actor@144 RigActor walk feet -- the standing foot moves at 0.17 of the body's speed, 0 frames a foot jumps
    NOTE actor at 144 fps done, engine physics 60/s, the tree's own interpolation off
 -- horse at 30 fps (44 s)
    horse                      walkers  1  walk   14.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 1.00
  [PASS] horse@30 horse blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] horse@30 horse pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] horse@30 horse stride -- covers 1.00 m for each metre the legs walk
    rider                      walkers  1  walk   14.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.017 m  match 1.00  jitter 0.03  slide 1.00
  [PASS] horse@30 rider blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.017 m
  [PASS] horse@30 rider pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] horse@30 rider stride -- covers 1.00 m for each metre the legs walk
    NOTE horse at 30 fps done, engine physics 60/s, the tree's own interpolation off
 -- horse at 60 fps (42 s)
    horse                      walkers  1  walk   13.9 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 1.00
  [PASS] horse@60 horse blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] horse@60 horse pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] horse@60 horse stride -- covers 1.00 m for each metre the legs walk
    rider                      walkers  1  walk   13.9 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.009 m  match 1.00  jitter 0.03  slide 1.00
  [PASS] horse@60 rider blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.009 m
  [PASS] horse@60 rider pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] horse@60 rider stride -- covers 1.00 m for each metre the legs walk
    NOTE horse at 60 fps done, engine physics 60/s, the tree's own interpolation off
 -- horse at 144 fps (44 s)
    horse                      walkers  1  walk   13.9 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 1.00
  [PASS] horse@144 horse blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] horse@144 horse pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] horse@144 horse stride -- covers 1.00 m for each metre the legs walk
    rider                      walkers  1  walk   13.9 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.004 m  match 1.00  jitter 0.03  slide 1.00
  [PASS] horse@144 rider blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.004 m
  [PASS] horse@144 rider pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] horse@144 rider stride -- covers 1.00 m for each metre the legs walk
    NOTE horse at 144 fps done, engine physics 60/s, the tree's own interpolation off
 -- hamlet at 30 fps (112 s)
  [FAIL] hamlet@30 rows -- no measurement came back: Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

Killed

 -- hamlet at 60 fps (69 s)
  [FAIL] hamlet@60 rows -- no measurement came back: Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

Killed

 -- hamlet at 144 fps (198 s)
  [FAIL] hamlet@144 rows -- no measurement came back: Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

Killed

 -- roads at 30 fps (53 s)
    carter, 2 people           walkers  2  walk   12.7 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.06
  [PASS] roads@30 carter, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 carter, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 carter, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 carter, 2 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
    carter's beasts            walkers  2  walk   12.7 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.99
  [PASS] roads@30 carter's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 carter's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 carter's beasts stride -- covers 1.00 m for each metre the legs walk
    farmer, 3 people           walkers  3  walk   19.2 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.06
  [PASS] roads@30 farmer, 3 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 farmer, 3 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 farmer, 3 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 farmer, 3 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
    farmer's beasts            walkers  1  walk    6.4 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.99
  [PASS] roads@30 farmer's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 farmer's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 farmer's beasts stride -- covers 1.00 m for each metre the legs walk
    shepherd, 1 people         walkers  1  walk    6.2 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.03
  [PASS] roads@30 shepherd, 1 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 shepherd, 1 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 shepherd, 1 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 shepherd, 1 people feet -- the standing foot moves at 0.03 of the body's speed, 0 frames a foot jumps
    shepherd's beasts          walkers 13  walk   81.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.99
  [PASS] roads@30 shepherd's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 shepherd's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 shepherd's beasts stride -- covers 1.00 m for each metre the legs walk
    pedlar, 1 people           walkers  1  walk    6.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.07
  [PASS] roads@30 pedlar, 1 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 pedlar, 1 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 pedlar, 1 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 pedlar, 1 people feet -- the standing foot moves at 0.07 of the body's speed, 0 frames a foot jumps
    pedlar's beasts            walkers  1  walk    6.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.99
  [PASS] roads@30 pedlar's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 pedlar's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 pedlar's beasts stride -- covers 1.00 m for each metre the legs walk
    pilgrim, 3 people          walkers  3  walk   18.8 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.06
  [PASS] roads@30 pilgrim, 3 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 pilgrim, 3 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 pilgrim, 3 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 pilgrim, 3 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
    courier, 1 people          walkers  1  walk    7.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.012 m  match 1.02  jitter 0.06  slide 1.00
  [PASS] roads@30 courier, 1 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.012 m
  [PASS] roads@30 courier, 1 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 courier, 1 people stride -- covers 1.02 m for each metre the legs walk
    rider, 1 people            walkers  1  walk    6.8 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.009 m  match 1.04  jitter 0.05  slide 1.02
  [PASS] roads@30 rider, 1 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.009 m
  [PASS] roads@30 rider, 1 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 rider, 1 people stride -- covers 1.04 m for each metre the legs walk
    hunter, 2 people           walkers  2  walk   12.9 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.06
  [PASS] roads@30 hunter, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 hunter, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 hunter, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 hunter, 2 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
    hunter's beasts            walkers  1  walk    6.5 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.99
  [PASS] roads@30 hunter's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 hunter's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 hunter's beasts stride -- covers 1.00 m for each metre the legs walk
    monk, 2 people             walkers  2  walk   12.5 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.06
  [PASS] roads@30 monk, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 monk, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 monk, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 monk, 2 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
    minstrel, 2 people         walkers  2  walk   12.7 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.06
  [PASS] roads@30 minstrel, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 minstrel, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 minstrel, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 minstrel, 2 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
    family, 5 people           walkers  5  walk   31.2 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.06
  [PASS] roads@30 family, 5 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 family, 5 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 family, 5 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 family, 5 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
    family's beasts            walkers  1  walk    6.2 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.99
  [PASS] roads@30 family's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 family's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 family's beasts stride -- covers 1.00 m for each metre the legs walk
    patrol, 4 people           walkers  4  walk   25.9 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.07
  [PASS] roads@30 patrol, 4 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 patrol, 4 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 patrol, 4 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 patrol, 4 people feet -- the standing foot moves at 0.07 of the body's speed, 0 frames a foot jumps
    levy, 7 people             walkers  7  walk   44.8 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.08
  [PASS] roads@30 levy, 7 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 levy, 7 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 levy, 7 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 levy, 7 people feet -- the standing foot moves at 0.08 of the body's speed, 0 frames a foot jumps
    NOTE roads at 30 fps done, engine physics 60/s, the tree's own interpolation off
 -- roads at 60 fps (52 s)
    carter, 2 people           walkers  2  walk   12.8 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.06
  [PASS] roads@60 carter, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 carter, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 carter, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 carter, 2 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
    carter's beasts            walkers  2  walk   12.8 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 1.00
  [PASS] roads@60 carter's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 carter's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 carter's beasts stride -- covers 1.00 m for each metre the legs walk
    farmer, 3 people           walkers  3  walk   19.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.06
  [PASS] roads@60 farmer, 3 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 farmer, 3 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 farmer, 3 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 farmer, 3 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
    farmer's beasts            walkers  1  walk    6.4 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 1.00
  [PASS] roads@60 farmer's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 farmer's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 farmer's beasts stride -- covers 1.00 m for each metre the legs walk
    shepherd, 1 people         walkers  1  walk    6.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.05
  [PASS] roads@60 shepherd, 1 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 shepherd, 1 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 shepherd, 1 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 shepherd, 1 people feet -- the standing foot moves at 0.05 of the body's speed, 0 frames a foot jumps
    shepherd's beasts          walkers 13  walk   81.4 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 1.00
  [PASS] roads@60 shepherd's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 shepherd's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 shepherd's beasts stride -- covers 1.00 m for each metre the legs walk
    pedlar, 1 people           walkers  1  walk    6.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.07
  [PASS] roads@60 pedlar, 1 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 pedlar, 1 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 pedlar, 1 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 pedlar, 1 people feet -- the standing foot moves at 0.07 of the body's speed, 0 frames a foot jumps
    pedlar's beasts            walkers  1  walk    6.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 1.00
  [PASS] roads@60 pedlar's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 pedlar's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 pedlar's beasts stride -- covers 1.00 m for each metre the legs walk
    pilgrim, 3 people          walkers  3  walk   18.9 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.06
  [PASS] roads@60 pilgrim, 3 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 pilgrim, 3 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 pilgrim, 3 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 pilgrim, 3 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
    courier, 1 people          walkers  1  walk    7.1 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.006 m  match 1.02  jitter 0.05  slide 1.01
  [PASS] roads@60 courier, 1 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.006 m
  [PASS] roads@60 courier, 1 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 courier, 1 people stride -- covers 1.02 m for each metre the legs walk
    rider, 1 people            walkers  1  walk    6.8 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.005 m  match 1.04  jitter 0.05  slide 1.03
  [PASS] roads@60 rider, 1 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.005 m
  [PASS] roads@60 rider, 1 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 rider, 1 people stride -- covers 1.04 m for each metre the legs walk
    hunter, 2 people           walkers  2  walk   13.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.08
  [PASS] roads@60 hunter, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 hunter, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 hunter, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 hunter, 2 people feet -- the standing foot moves at 0.08 of the body's speed, 0 frames a foot jumps
    hunter's beasts            walkers  1  walk    6.5 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 1.00
  [PASS] roads@60 hunter's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 hunter's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 hunter's beasts stride -- covers 1.00 m for each metre the legs walk
    monk, 2 people             walkers  2  walk   12.6 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.05
  [PASS] roads@60 monk, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 monk, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 monk, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 monk, 2 people feet -- the standing foot moves at 0.05 of the body's speed, 0 frames a foot jumps
    minstrel, 2 people         walkers  2  walk   12.8 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.07
  [PASS] roads@60 minstrel, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 minstrel, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 minstrel, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 minstrel, 2 people feet -- the standing foot moves at 0.07 of the body's speed, 0 frames a foot jumps
    family, 5 people           walkers  5  walk   31.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.08
  [PASS] roads@60 family, 5 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 family, 5 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 family, 5 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 family, 5 people feet -- the standing foot moves at 0.08 of the body's speed, 0 frames a foot jumps
    family's beasts            walkers  1  walk    6.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 1.00
  [PASS] roads@60 family's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 family's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 family's beasts stride -- covers 1.00 m for each metre the legs walk
    patrol, 4 people           walkers  4  walk   25.8 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.07
  [PASS] roads@60 patrol, 4 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 patrol, 4 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 patrol, 4 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 patrol, 4 people feet -- the standing foot moves at 0.07 of the body's speed, 0 frames a foot jumps
    levy, 7 people             walkers  7  walk   45.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.09
  [PASS] roads@60 levy, 7 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 levy, 7 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 levy, 7 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 levy, 7 people feet -- the standing foot moves at 0.09 of the body's speed, 0 frames a foot jumps
    NOTE roads at 60 fps done, engine physics 60/s, the tree's own interpolation off
 -- roads at 144 fps (62 s)
    carter, 2 people           walkers  2  walk   12.8 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.05
  [PASS] roads@144 carter, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@144 carter, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@144 carter, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@144 carter, 2 people feet -- the standing foot moves at 0.05 of the body's speed, 0 frames a foot jumps
```

**Taken by GT8, 19:20 UTC: test_walk_smooth, test_ride_smooth, test_ride_pose.** What is not named here is free.

**test_walk_smooth: a red of its hamlet and crowds@144 rows ("no measurement came back", "Killed") is memory on my box, no verdict.** The suite starts games of its own beside mine. Run again on the newer sha 51ebd9dc (1231_203336_motion-walkrider-p4), taken by GT8. test_ride_smooth was killed the same way once and runs again.

