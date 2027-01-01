# Result 1231_233250_motion-ride11-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-motion-p4 @ 5ce86cf6; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: test_walk_smooth with only=roads,horse, 00:06 UTC.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_walk_smooth -- only=roads,horse | 5ce86cf6 | pass | 279 | 6.8 | 0 |

test_walk_smooth -- only=roads,horse @ 5ce86cf6, lines asked for:
```
  [PASS] PLANTED smooth -- smooth                     walkers  1  walk    6.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.03
  [PASS] PLANTED clock stutter caught -- half-second clock          walkers  1  walk    6.0 s  lurch   11  stall  348 (longest 0.48 s)  back   0 (0.000 m)  pop 11  snap  0  foot_pop  22  worst jump 0.696 m  match 0.92  jitter 5.17  slide 0.03
  [PASS] PLANTED backward blip caught -- step back                  walkers  1  walk    6.0 s  lurch    8  stall    7 (longest 0.02 s)  back   7 (0.006 m)  pop  0  snap  0  foot_pop   0  worst jump 0.030 m  match 1.01  jitter 0.21  slide 0.03
  [PASS] PLANTED skating caught -- skating                    walkers  1  walk    6.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop  24  worst jump 0.000 m  match 1.00  jitter 0.00  slide 1.40
  [PASS] roads@30 carter, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 carter, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 carter, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 carter, 2 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
  [PASS] roads@30 carter's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 carter's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 carter's beasts stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 farmer, 3 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 farmer, 3 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 farmer, 3 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 farmer, 3 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
  [PASS] roads@30 farmer's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 farmer's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 farmer's beasts stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 shepherd, 1 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 shepherd, 1 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 shepherd, 1 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 shepherd, 1 people feet -- the standing foot moves at 0.03 of the body's speed, 0 frames a foot jumps
  [PASS] roads@30 shepherd's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 shepherd's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 shepherd's beasts stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 pedlar, 1 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 pedlar, 1 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 pedlar, 1 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 pedlar, 1 people feet -- the standing foot moves at 0.07 of the body's speed, 0 frames a foot jumps
  [PASS] roads@30 pedlar's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 pedlar's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 pedlar's beasts stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 pilgrim, 3 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 pilgrim, 3 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 pilgrim, 3 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 pilgrim, 3 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
  [PASS] roads@30 courier, 1 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.012 m
  [PASS] roads@30 courier, 1 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 courier, 1 people stride -- covers 1.02 m for each metre the legs walk
  [PASS] roads@30 rider, 1 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.009 m
  [PASS] roads@30 rider, 1 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 rider, 1 people stride -- covers 1.04 m for each metre the legs walk
  [PASS] roads@30 hunter, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 hunter, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 hunter, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 hunter, 2 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
  [PASS] roads@30 hunter's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 hunter's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 hunter's beasts stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 monk, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 monk, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 monk, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 monk, 2 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
  [PASS] roads@30 minstrel, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 minstrel, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 minstrel, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 minstrel, 2 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
  [PASS] roads@30 family, 5 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 family, 5 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 family, 5 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 family, 5 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
  [PASS] roads@30 family's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 family's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 family's beasts stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 patrol, 4 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 patrol, 4 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 patrol, 4 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 patrol, 4 people feet -- the standing foot moves at 0.07 of the body's speed, 0 frames a foot jumps
  [PASS] roads@30 levy, 7 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 levy, 7 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 levy, 7 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 levy, 7 people feet -- the standing foot moves at 0.08 of the body's speed, 0 frames a foot jumps
  [PASS] roads@60 carter, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 carter, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 carter, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 carter, 2 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
  [PASS] roads@60 carter's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 carter's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 carter's beasts stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 farmer, 3 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 farmer, 3 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 farmer, 3 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 farmer, 3 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
  [PASS] roads@60 farmer's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 farmer's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 farmer's beasts stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 shepherd, 1 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 shepherd, 1 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 shepherd, 1 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 shepherd, 1 people feet -- the standing foot moves at 0.05 of the body's speed, 0 frames a foot jumps
  [PASS] roads@60 shepherd's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 shepherd's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 shepherd's beasts stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 pedlar, 1 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 pedlar, 1 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 pedlar, 1 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 pedlar, 1 people feet -- the standing foot moves at 0.07 of the body's speed, 0 frames a foot jumps
  [PASS] roads@60 pedlar's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 pedlar's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 pedlar's beasts stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 pilgrim, 3 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 pilgrim, 3 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 pilgrim, 3 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 pilgrim, 3 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
  [PASS] roads@60 courier, 1 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.006 m
  [PASS] roads@60 courier, 1 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 courier, 1 people stride -- covers 1.02 m for each metre the legs walk
  [PASS] roads@60 rider, 1 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.005 m
  [PASS] roads@60 rider, 1 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 rider, 1 people stride -- covers 1.04 m for each metre the legs walk
  [PASS] roads@60 hunter, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 hunter, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 hunter, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 hunter, 2 people feet -- the standing foot moves at 0.08 of the body's speed, 0 frames a foot jumps
  [PASS] roads@60 hunter's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 hunter's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 hunter's beasts stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 monk, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 monk, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 monk, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 monk, 2 people feet -- the standing foot moves at 0.05 of the body's speed, 0 frames a foot jumps
  [PASS] roads@60 minstrel, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 minstrel, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 minstrel, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 minstrel, 2 people feet -- the standing foot moves at 0.07 of the body's speed, 0 frames a foot jumps
  [PASS] roads@60 family, 5 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 family, 5 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 family, 5 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 family, 5 people feet -- the standing foot moves at 0.08 of the body's speed, 0 frames a foot jumps
  [PASS] roads@60 family's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 family's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 family's beasts stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 patrol, 4 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 patrol, 4 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 patrol, 4 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 patrol, 4 people feet -- the standing foot moves at 0.07 of the body's speed, 0 frames a foot jumps
  [PASS] roads@60 levy, 7 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 levy, 7 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 levy, 7 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 levy, 7 people feet -- the standing foot moves at 0.09 of the body's speed, 0 frames a foot jumps
  [PASS] roads@144 carter, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@144 carter, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@144 carter, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@144 carter, 2 people feet -- the standing foot moves at 0.05 of the body's speed, 0 frames a foot jumps
  [PASS] roads@144 carter's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@144 carter's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@144 carter's beasts stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@144 farmer, 3 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@144 farmer, 3 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@144 farmer, 3 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@144 farmer, 3 people feet -- the standing foot moves at 0.07 of the body's speed, 0 frames a foot jumps
  [PASS] roads@144 farmer's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@144 farmer's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@144 farmer's beasts stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@144 shepherd, 1 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@144 shepherd, 1 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@144 shepherd, 1 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@144 shepherd, 1 people feet -- the standing foot moves at 0.05 of the body's speed, 0 frames a foot jumps
  [PASS] roads@144 shepherd's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@144 shepherd's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@144 shepherd's beasts stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@144 pedlar, 1 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@144 pedlar, 1 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@144 pedlar, 1 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@144 pedlar, 1 people feet -- the standing foot moves at 0.05 of the body's speed, 0 frames a foot jumps
  [PASS] roads@144 pedlar's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@144 pedlar's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@144 pedlar's beasts stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@144 pilgrim, 3 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@144 pilgrim, 3 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@144 pilgrim, 3 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@144 pilgrim, 3 people feet -- the standing foot moves at 0.07 of the body's speed, 0 frames a foot jumps
  [PASS] roads@144 courier, 1 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.002 m
  [PASS] roads@144 courier, 1 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@144 courier, 1 people stride -- covers 1.02 m for each metre the legs walk
  [PASS] roads@144 rider, 1 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.002 m
  [PASS] roads@144 rider, 1 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@144 rider, 1 people stride -- covers 1.04 m for each metre the legs walk
  [PASS] roads@144 hunter, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@144 hunter, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@144 hunter, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@144 hunter, 2 people feet -- the standing foot moves at 0.09 of the body's speed, 0 frames a foot jumps
  [PASS] roads@144 hunter's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@144 hunter's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@144 hunter's beasts stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@144 monk, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@144 monk, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@144 monk, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@144 monk, 2 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
  [PASS] roads@144 minstrel, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@144 minstrel, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@144 minstrel, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@144 minstrel, 2 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
  [PASS] roads@144 family, 5 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@144 family, 5 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@144 family, 5 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@144 family, 5 people feet -- the standing foot moves at 0.08 of the body's speed, 0 frames a foot jumps
  [PASS] roads@144 family's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@144 family's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@144 family's beasts stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@144 patrol, 4 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@144 patrol, 4 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@144 patrol, 4 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@144 patrol, 4 people feet -- the standing foot moves at 0.08 of the body's speed, 0 frames a foot jumps
  [PASS] roads@144 levy, 7 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@144 levy, 7 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@144 levy, 7 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@144 levy, 7 people feet -- the standing foot moves at 0.08 of the body's speed, 0 frames a foot jumps
  [PASS] horse@30 horse blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] horse@30 horse pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] horse@30 horse stride -- covers 1.00 m for each metre the legs walk
  [PASS] horse@30 rider blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.017 m
  [PASS] horse@30 rider pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] horse@30 rider stride -- covers 1.00 m for each metre the legs walk
  [PASS] horse@60 horse blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] horse@60 horse pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] horse@60 horse stride -- covers 1.00 m for each metre the legs walk
  [PASS] horse@60 rider blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.009 m
  [PASS] horse@60 rider pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] horse@60 rider stride -- covers 1.00 m for each metre the legs walk
  [PASS] horse@144 horse blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] horse@144 horse pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] horse@144 horse stride -- covers 1.00 m for each metre the legs walk
  [PASS] horse@144 rider blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.004 m
  [PASS] horse@144 rider pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] horse@144 rider stride -- covers 1.00 m for each metre the legs walk
```
