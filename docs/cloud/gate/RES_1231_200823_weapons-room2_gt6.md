# Result 1231_200823_weapons-room2_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-p8 @ e33b01d5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_room_lens, test_room_lens_places, 20:09 UTC. **What is not named here is free.**

**test_room_lens on e33b01d5, whole output (3 red; 6 on 6906f475):**
```
  [PASS] RL1 :: a small house, a host without one: 1525 ticks, his own eyes 0 %, 0 changes (0 while he looks round) 
  [PASS] RL2 :: a small house, a host without one: cut in 0 ticks 
  [PASS] RL2 :: a small house, a host without one: in the middle of the picture in 0 of 1525 ticks
  [PASS] RL3 :: a small house, a host without one: at most 0.33 m in a tick (looks round at the door again after 1.37 s)
  [PASS] RL1 :: a small house, a host with its own view: 1525 ticks, his own eyes 0 %, 0 changes (0 while he looks round) 
  [PASS] RL2 :: a small house, a host with its own view: cut in 0 ticks 
  [PASS] RL2 :: a small house, a host with its own view: in the middle of the picture in 0 of 1525 ticks
  [PASS] RL3 :: a small house, a host with its own view: at most 0.33 m in a tick (looks round at the door again after 1.37 s)
  [PASS] RL4 :: his back to the wall: arm 0.77, his own view 0.0, cut 0 
  [PASS] RL4 :: the lens 0.76 m from his breast
  [PASS] RL5 :: a post 1.1 m behind him: arm 2.69
       in the niche: his own view 0.0, arm 4.00, changes 0
  [PASS] RL6 :: into the niche and out: 0 changes, now 0.0
  [PASS] RL1 :: the Flagon's upper floor: 2605 ticks, his own eyes 0 %, 0 changes (0 while he looks round) 
  [FAIL] RL2 :: the Flagon's upper floor: cut in 32 ticks looks round in the passage after 0.00 s (hips -1.01, crown -0.78, arm 4.00)
  [FAIL] RL2 :: the Flagon's upper floor: in the middle of the picture in 2575 of 2605 ticks
  [FAIL] RL3 :: the Flagon's upper floor: at most 1.89 m in a tick (looks round in the landing after 2.92 s)
       planted: a small house: 1506 ticks, his own eyes 58 %, 9 changes (8 while he looks round) looks round at the corner by the post after 0.72 s: in the picture; looks round at the corner by the post after 1.48 s: his eyes; to the end wall after 0.37 s: in the picture; looks round at the end wall after 1.63 s: his eyes; looks round at the end wall after 4.32 s: in the picture; looks round at the other corner after
  [PASS] RL7 :: planted: the lens of before is seen to change or to cut him
ROOM LENS: 17 checks, 3 failed
```

Against 6906f475: the small house is wholly green (never in the middle, 0.33 m a tick at most). **All three reds are the Flagon's upper floor:** in the middle in 2575 of 2605 ticks as before, although the same rule holds in the house (0 of 1525), so the shift to the shoulder seems not to act there at all; cut in 32 ticks (23 before); and **new: the lens leaps 1.89 m in a tick on the landing** (0.31 m at most before).

**test_room_lens_places on e33b01d5: 7 of 12 green, 5 red.** The delve is a real walk now (16610 ticks, 5000 places to stand), so its rows count for the first time: 0 changes, a near wall in 1 %, and RP1 just over the line, cut above the hips in 98 of 16610 ticks (0.59 %, 0.5 % is allowed). The three other places are as on 6906f475: cottage 95 of 1311 cut and a near wall in 18 %; the Flagon 71 of 2266 cut; home 6 changes for 5.
```
LENS cottage: 475 ticks, ROOM 100 %, OUT 0 %, between 0.0 %, cut above the hips 11.2 %, 0 changes; nearest wall before the lens 0.01 m, nearer than 0.8 m 19.8 %
LENS cottage: 798 ticks, ROOM 86 %, OUT 12 %, between 1.6 %, cut above the hips 9.1 %, 1 changes; nearest wall before the lens 0.01 m, nearer than 0.8 m 23.6 %
LENS cottage: 1311 ticks, ROOM 91 %, OUT 8 %, between 1.0 %, cut above the hips 7.2 %, 2 changes; nearest wall before the lens 0.00 m, nearer than 0.8 m 17.9 %
LENS home: 627 ticks, ROOM 78 %, OUT 6 %, between 15.6 %, cut above the hips 2.1 %, 2 changes; nearest wall before the lens 0.05 m, nearer than 0.8 m 2.1 %
LENS home: 1247 ticks, ROOM 79 %, OUT 10 %, between 10.9 %, cut above the hips 1.1 %, 4 changes; nearest wall before the lens 0.05 m, nearer than 0.8 m 1.0 %
LENS home: 4447 ticks, ROOM 91 %, OUT 5 %, between 3.8 %, cut above the hips 0.3 %, 6 changes; nearest wall before the lens 0.05 m, nearer than 0.8 m 0.3 %
LENS flagon: 706 ticks, ROOM 91 %, OUT 3 %, between 5.9 %, cut above the hips 0.6 %, 2 changes; nearest wall before the lens 0.05 m, nearer than 0.8 m 0.6 %
LENS flagon: 1160 ticks, ROOM 94 %, OUT 2 %, between 3.6 %, cut above the hips 6.1 %, 2 changes; nearest wall before the lens 0.01 m, nearer than 0.8 m 8.2 %
LENS flagon: 2266 ticks, ROOM 97 %, OUT 1 %, between 1.9 %, cut above the hips 3.1 %, 2 changes; nearest wall before the lens 0.00 m, nearer than 0.8 m 6.3 %
delve: 5000 places to stand, far (-114, 0, -10), tight (-114, 0, -10) (1.32), up <null>, down <null>
LENS delve: 1299 ticks, ROOM 95 %, OUT 0 %, between 5.5 %, cut above the hips 3.8 %, 0 changes; nearest wall before the lens 0.02 m, nearer than 0.8 m 6.7 %
LENS delve: 16610 ticks, ROOM 99 %, OUT 0 %, between 1.0 %, cut above the hips 0.6 %, 0 changes; nearest wall before the lens 0.02 m, nearer than 0.8 m 1.0 %
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_room_lens | e33b01d5 | **FAIL** rc=3 | 189 | 3.6 | 0 |
| test_room_lens_places [--fixed-fps 60] | e33b01d5 | **FAIL** rc=5 | 648 | 5.2 | 0 |

**test_room_lens** @ e33b01d5 (rc=3, 189 s)
```
  [FAIL] RL2 :: the Flagon's upper floor: cut in 32 ticks looks round in the passage after 0.00 s (hips -1.01, crown -0.78, arm 4.00)
  [FAIL] RL2 :: the Flagon's upper floor: in the middle of the picture in 2575 of 2605 ticks
  [FAIL] RL3 :: the Flagon's upper floor: at most 1.89 m in a tick (looks round in the landing after 2.92 s)
ROOM LENS: 17 checks, 3 failed
```

**test_room_lens_places [--fixed-fps 60]** @ e33b01d5 (rc=5, 648 s)
```
  [FAIL] RP1 :: cottage: cut above the hips in 95 of 1311 ticks
  [FAIL] RP3 :: cottage: a wall nearer than 0.8 m in 18 %
  [FAIL] RP2 :: home: 6 changes, his own eyes 5 %
  [FAIL] RP1 :: flagon: cut above the hips in 71 of 2266 ticks
  [FAIL] RP1 :: delve: cut above the hips in 98 of 16610 ticks
```
