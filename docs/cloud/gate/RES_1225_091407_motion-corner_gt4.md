# Result 1225_091407_motion-corner_gt4 (part, 09:26 UTC, 1 to come)
- branch: claude/prod-motion-ride; run on 484f2d65; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**test_horse_ride: 96 of 96,** the three walls round a corner (14, 17 and 20 m) among them; all WALL lines are below.

**test_valley_mounts: 111 of 112, only the tick's cost.** 171.0 us ridden was measured beside two other journeys and is not to be set against anything; it runs once more alone, on the same box that gave 124.0 us for batch 9 alone (e6a20152c) and 150.7 us for bd5ab63c0 this morning.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_horse_ride | - | PASS | 57 | 2.8 | 0 | - | 484f2d65 |
| test_valley_mounts | - | RED (exit 1) | 252 | 4.3 | 0 | 2829 | 484f2d65 |

test_horse_ride, the lines asked for:
```
  [PASS] WALL :: a post in her way at the trot: she goes past it by herself, and does not stop for it — 70.0 m on, 0.50 m from it at the nearest, slowest 6.4 m/s
  [PASS] WALL :: a post in her way at the gallop: she goes past it by herself, and does not stop for it — 106.2 m on, 0.48 m from it at the nearest, slowest 6.9 m/s
  [PASS] WALL :: a gap too narrow for her beside the post (first look to it): she takes the free side — -0.61 m to the side as she passes
  [PASS] WALL :: a gap too narrow for her beside the post (first look from it): she takes the free side — -0.61 m to the side as she passes
  [PASS] WALL :: with the lance down she never turns off his line — with it up she goes 46 degrees aside
  [PASS] WALL :: nor with a sword's blow in hand — hands busy true
  [PASS] WALL :: planted: the blow over, she goes past again
  [PASS] WALL :: at a house from the gallop she pulls up, no more than a walk's pace gone in a step — from 10.8 m/s, 1.74 m/s in the hardest step, stands 1.7 m from it
  [PASS] WALL :: planted: as she did it before, the whole gallop is gone in one — 10.80 m/s
  [PASS] WALL :: a wall 14 m round the corner, from the gallop: she meets it no later than looking at every tick — every tick: 1.68 m from it, 1.72 m/s in the hardest step, 10.8 at the most; every third: ["1.68 m, 1.72 m/s", "1.68 m, 1.72 m/s", "1.68 m, 1.72 m/s"]
  [PASS] WALL :: a wall 17 m round the corner, from the gallop: she meets it no later than looking at every tick — every tick: 1.69 m from it, 1.77 m/s in the hardest step, 10.8 at the most; every third: ["1.69 m, 1.77 m/s", "1.69 m, 1.77 m/s", "1.69 m, 1.77 m/s"]
  [PASS] WALL :: a wall 20 m round the corner, from the gallop: she meets it no later than looking at every tick — every tick: 1.69 m from it, 1.77 m/s in the hardest step, 10.8 at the most; every third: ["1.69 m, 1.77 m/s", "1.69 m, 1.77 m/s", "1.69 m, 1.77 m/s"]
  [PASS] WALL :: along a wall she gallops as in the open — 10.80 m/s
  [PASS] WALL :: up a hill of half-metre steps she gallops as up a smooth one, straight on — 38.6 m and 38.6 m, 0.00 m aside
  [PASS] WALL :: planted: looking level she takes the steps for walls — 16.9 m, 0.00 m aside
  [PASS] PERF :: a ridden tick costs under 100 us — 50.5 us
```

test_valley_mounts, the failing lines:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 171.0 us, idle 10.0 us, live average 219.1 us
SUMMARY 111/112
```

test_valley_mounts, the lines asked for:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 171.0 us, idle 10.0 us, live average 219.1 us
  [PASS] PERF :: posing her whole body (37 joints, four legs solved to the ground) costs under 0.4 ms a tick — 74 us
  [PASS] PERF :: the horse is one MeshInstance3D of one surface, with her tack or without (one draw call, plus its shadow)
```

To come: test_valley_mounts, alone
