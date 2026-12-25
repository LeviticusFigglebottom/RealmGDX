# Result 1225_114016_weapons_gt9 (complete, by GT9)
- branch: claude/prod-weapons-mark @ e736eda8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 11:55 UTC: test_shot_as_drawn, test_every_script_loads.** What is not named here is free.

**test_shot_as_drawn is red in 16 rows (rc 16), in four groups; limit 3 degrees:**
- AS1, standing (2 rows): looking down, 6.4 degrees off its way at the most in the draw; as low as the lens goes, 13.1.
- AS4, from the saddle (7 rows): 3.7 to 4.6 degrees, to her right at 0, 10 and 20 degrees looking 29 up, to her left at 72 and 139 degrees level and up.
- AS6, the crossbow (2 rows): 5.0 level, 6.4 at 30 degrees down.
- AS9, past three trunks (5 rows): the mark leaps by 13 degrees and the arrow turns by under 2 in a frame; at some of the looses it is still 1.3 to 3.3 off.

In AS1, AS4 and AS6 the arrow is right at the loose (0.0) every time: it lags in the first third of the draw (worst at tick 10 to 29 of 61). So the slower turning of the arrow that AS9 is about is seen in all the others too. test_every_script_loads is green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_shot_as_drawn [--fixed-fps 60] | e736eda8 | **FAIL** rc=16 | 376 | 4.6 | 0 |
| test_every_script_loads | e736eda8 | pass | 155 | 3.1 | 0 |

**test_shot_as_drawn [--fixed-fps 60]** @ e736eda8 (rc=16, 376 s)
```
  [FAIL] AS1 standing, down: the arrow is at most 6.4 degrees off its way in 61 ticks of the draw (0 after a leap of the mark let off), 0.0 at the loose
  [FAIL] AS1 why: worst at tick 15, draw 0.31, hand (-0.00, 1.32, -0.55) mark (0.01, 0.37, -3.40) (3.40 m off, on /root/LivingValley/@Node3D@2/ValleyCollision/ValleyTerrainCollision) lens (0.67, 2.84, 2.31) body false; leaps none
  [FAIL] AS1 standing, as low as the lens goes: the arrow is at most 13.1 degrees off its way in 61 ticks of the draw (8 after a leap of the mark let off), 0.0 at the loose
  [FAIL] AS1 why: worst at tick 17, draw 0.35, hand (-0.00, 1.32, -0.55) mark (0.00, -0.01, -1.50) (1.50 m off, on /root/LivingValley/@Node3D@2/ValleyCollision/ValleyTerrainCollision) lens (0.71, 3.77, 1.28) body false; leaps | tick 9 by 4.8: hand (-0.00, 1.32, -0.55) mark (0.00, -0.01, -1.50) (1.50 m off, on /root/LivingValley/@Node3D@2/ValleyCollision/ValleyTerrainCollision) lens (0.26, 4.43, 1.73) body false -> hand (-0.00, 1.32, -0.55) mark (0.00, -0.01, -1.50) (1.50 m off, on /root/LivingValley/@Node3D@2/ValleyCollision/ValleyTerrainCollision) lens (0.36, 4.27, 1.63) body false | tick 10 
  [FAIL] AS9 past three trunks, let go after 100 ticks: the mark leaps by 13.0 degrees, the arrow turns by at most 1.7 in a frame, 3.3 off at the loose
  [FAIL] AS9 past three trunks, let go after 118 ticks: the mark leaps by 13.1 degrees, the arrow turns by at most 1.8 in a frame, 0.0 off at the loose
  [FAIL] AS9 past three trunks, let go after 136 ticks: the mark leaps by 13.1 degrees, the arrow turns by at most 1.8 in a frame, 1.3 off at the loose
  [FAIL] AS9 past three trunks, let go after 154 ticks: the mark leaps by 13.1 degrees, the arrow turns by at most 1.8 in a frame, 0.0 off at the loose
  [FAIL] AS9 past three trunks, let go after 172 ticks: the mark leaps by 13.1 degrees, the arrow turns by at most 1.8 in a frame, 2.8 off at the loose
  [FAIL] AS6 a crossbow, the lens 0 degrees up: the arrow is at most 5.0 degrees off its way in 62 ticks of the draw (6 after a leap of the mark let off), 0.0 at the loose
  [FAIL] AS6 why: worst at tick 18, draw 0.73, hand (0.07, 1.32, 0.55) mark (15.06, 13.38, 114.41) (115.40 m off, on nothing) lens (-1.05, 1.54, -2.43) body false; leaps | tick 12 by 3.6: hand (0.07, 1.32, 0.55) mark (15.06, 13.38, 114.41) (115.40 m off, on nothing) lens (-0.89, 1.46, -2.90) body false -> hand (0.07, 1.32, 0.55) mark (15.06, 13.38, 114.41) (115.40 m off, on nothing) lens (-0.93, 1.47, -2.78) body false
  [FAIL] AS6 a crossbow, the lens -30 degrees up: the arrow is at most 6.4 degrees off its way in 62 ticks of the draw (0 after a leap of the mark let off), 0.0 at the loose
  [FAIL] AS6 why: worst at tick 15, draw 0.62, hand (0.07, 1.32, 0.55) mark (0.51, -0.00, 3.85) (3.88 m off, on /root/LivingValley/@Node3D@2/ValleyCollision/ValleyTerrainCollision) lens (-0.96, 2.85, -2.21) body false; leaps none
  [FAIL] AS4 from the saddle, 0 degrees to her right, 29 up: the arrow is at most 3.8 degrees off its way in 61 ticks of the draw (6 after a leap of the mark let off), 0.0 at the loose
  [FAIL] AS4 why: worst at tick 19, draw 0.39, hand (-0.07, 1.32, -0.55) mark (-12.54, 67.47, -95.35) (96.17 m off, on nothing) lens (1.03, 0.41, 2.16) body false; leaps | tick 13 by 14.2: hand (-0.07, 1.32, -0.55) mark (-12.54, 67.47, -95.35) (96.17 m off, on nothing) lens (0.92, 0.05, 2.69) body false -> hand (-0.07, 1.32, -0.55) mark (-12.54, 67.47, -95.35) (96.17 m off, on nothing) lens (0.95, 0.13, 2.56) body false
  [FAIL] AS4 from the saddle, 20 degrees to her right, 29 up: the arrow is at most 3.8 degrees off its way in 61 ticks of the draw (6 after a leap of the mark let off), 0.0 at the loose
  [FAIL] AS4 why: worst at tick 19, draw 0.39, hand (0.12, 1.32, -0.54) mark (20.85, 67.31, -93.59) (95.88 m off, on nothing) lens (0.23, 0.41, 2.38) body false; leaps | tick 13 by 14.2: hand (0.12, 1.32, -0.54) mark (20.85, 67.31, -93.59) (95.88 m off, on nothing) lens (-0.06, 0.05, 2.85) body false -> hand (0.12, 1.32, -0.54) mark (20.85, 67.31, -93.59) (95.88 m off, on nothing) lens (0.01, 0.13, 2.73) body false
  [FAIL] AS4 from the saddle, 10 degrees to her right, 29 up: the arrow is at most 3.8 degrees off its way in 61 ticks of the draw (6 after a leap of the mark let off), 0.0 at the loose
  [FAIL] AS4 why: worst at tick 19, draw 0.39, hand (0.02, 1.32, -0.55) mark (4.25, 67.45, -96.04) (96.13 m off, on nothing) lens (0.64, 0.41, 2.31) body false; leaps | tick 13 by 14.2: hand (0.02, 1.32, -0.55) mark (4.25, 67.45, -96.04) (96.13 m off, on nothing) lens (0.44, 0.05, 2.81) body false -> hand (0.02, 1.32, -0.55) mark (4.25, 67.45, -96.04) (96.13 m off, on nothing) lens (0.49, 0.13, 2.69) body false
  [FAIL] AS4 from the saddle, 72 degrees to her left, 0 up: the arrow is at most 3.9 degrees off its way in 61 ticks of the draw (6 after a leap of the mark let off), 0.0 at the loose
  [FAIL] AS4 why: worst at tick 10, draw 0.22, hand (-0.54, 1.32, -0.10) mark (-3.53, 2.22, -0.69) (3.59 m off, on /root/LivingValley/PlaceBodies/Body_windmill/Walls) lens (3.58, 1.55, 0.24) body false; leaps | tick 11 by 5.9: hand (-0.54, 1.32, -0.10) mark (-3.53, 2.22, -0.69) (3.59 m off, on /root/LivingValley/PlaceBodies/Body_windmill/Walls) lens (3.58, 1.55, 0.24) body false -> hand (-0.54, 1.32, -0.10) mark (-3.53, 2.22, -0.69) (3.59 m off, on /root/LivingValley/PlaceBodies/Body_windmill/Walls) lens (3.39, 1.56, 0.13) body false
  [FAIL] AS4 from the saddle, 72 degrees to her left, 29 up: the arrow is at most 3.7 degrees off its way in 61 ticks of the draw (0 after a leap of the mark let off), 0.0 at the loose
  [FAIL] AS4 why: worst at tick 13, draw 0.27, hand (-0.54, 1.32, -0.10) mark (-3.53, 4.44, -0.68) (3.60 m off, on /root/LivingValley/PlaceBodies/Body_windmill/Walls) lens (2.73, 0.14, -0.09) body false; leaps none
  [FAIL] AS4 from the saddle, 139 degrees to her left, 0 up: the arrow is at most 4.6 degrees off its way in 61 ticks of the draw (6 after a leap of the mark let off), 0.0 at the loose
  [FAIL] AS4 why: worst at tick 29, draw 0.59, hand (-0.30, 1.32, 0.46) mark (-63.04, 13.28, 95.04) (114.05 m off, on /root/LivingValley/ValleyGroundedProps/PropBody_hunters_trailhead) lens (0.68, 1.74, -2.46) body false; leaps | tick 23 by 10.5: hand (-0.30, 1.32, 0.46) mark (-63.04, 13.28, 95.04) (114.05 m off, on /root/LivingValley/@Node3D@2/ValleyCollision/ValleyTerrainCollision) lens (0.75, 1.73, -2.51) body false -> hand (-0.30, 1.32, 0.46) mark (-63.04, 13.28, 95.04) (114.05 m off, on /root/LivingValley/ValleyGroundedProps/PropBody_hunters_trailhead) lens (0.73, 1.73, -2.50) body false
  [FAIL] AS4 from the saddle, 139 degrees to her left, 29 up: the arrow is at most 4.1 degrees off its way in 61 ticks of the draw (6 after a leap of the mark let off), 0.0 at the loose
  [FAIL] AS4 why: worst at tick 21, draw 0.43, hand (-0.30, 1.32, 0.46) mark (-53.59, 67.88, 80.76) (96.92 m off, on nothing) lens (0.59, 0.45, -2.27) body false; leaps | tick 15 by 13.7: hand (-0.30, 1.32, 0.46) mark (-53.59, 67.88, 80.76) (96.92 m off, on nothing) lens (0.72, 0.36, -2.24) body false -> hand (-0.30, 1.32, 0.46) mark (-53.59, 67.88, 80.76) (96.92 m off, on nothing) lens (0.70, 0.37, -2.26) body false
```
