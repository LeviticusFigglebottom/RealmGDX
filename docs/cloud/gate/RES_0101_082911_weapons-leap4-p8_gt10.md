# Result 0101_082911_weapons-leap4-p8_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-weapons-leap4 @ 00277e53; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 suites green, 1 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 08:42 UTC: probe_leap.** What is not named here is free.
A measurement: the LEAP and SUM lines are the answer, rc is no verdict.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| probe_leap | 00277e53 | **FAIL** rc=5 | 381 | 3.5 | 0 |

**probe_leap** @ 00277e53 (rc=5, 381 s)
```
  [FAIL] LEAP 0.56 looks round at the end wall after 0.63 s at (-2.71, 0.01, -1.74) yaw 390 :: room got 2.95 then 1.91 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 4.07 was 3.27, eye 3.17, raise 0.00 side 1.00 || room got 1.83 then 1.88 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 4.08 was 3.17, eye 2.87, raise 0.00 side 1.00 >> room got 1.78 then 1.85 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 4.10 was 2.87, eye 2.31, raise 0.00 side 1.00
  [FAIL] END 123 yaw 491 :: room got 1.13 then 0.54 there 0.43 (false) tight false want -1 raise>0.00 wide>0 bad 0.00 much 0.00 was 1.19, eye 1.14, raise 0.00 side -1.00
  [FAIL] END 126 yaw 495 :: room got 0.98 then 0.51 there 0.41 (false) tight false want -1 raise>0.00 wide>0 bad 0.00 much 0.00 was 1.05, eye 1.01, raise 0.00 side -1.00
  [FAIL] END 129 yaw 498 :: room got 0.86 then 0.49 there 0.40 (false) tight false want -1 raise>0.00 wide>0 bad 0.00 much 0.00 was 0.94, eye 0.91, raise 0.00 side -1.00
  [FAIL] END 132 yaw 502 :: room got 0.78 then 0.47 there 0.39 (false) tight false want -1 raise>0.00 wide>0 bad 0.00 much 0.00 was 0.86, eye 0.83, raise 0.00 side -1.00
  [FAIL] END 135 yaw 505 :: room got 0.71 then 0.45 there 0.39 (false) tight false want -1 raise>0.00 wide>0 bad 0.00 much 0.00 was 0.78, eye 0.76, raise 0.00 side -1.00
  [FAIL] END 138 yaw 509 :: room got 0.65 then 0.43 there 0.38 (false) tight false want -1 raise>0.00 wide>0 bad 0.00 much 0.00 was 0.71, eye 0.69, raise 0.00 side -1.00
  [FAIL] END 141 yaw 513 :: room got 0.60 then 0.42 there 0.38 (false) tight false want -1 raise>0.00 wide>0 bad 0.00 much 0.00 was 0.66, eye 0.64, raise 0.00 side -1.00
  [FAIL] END 144 yaw 516 :: room got 0.60 then 0.42 there 0.38 (false) tight false want -1 raise>0.35 wide>1 bad 0.00 much 0.00 was 0.61, eye 0.61, raise 0.20 side -1.00
  [FAIL] END 147 yaw 520 :: room got 0.70 then 0.43 there 0.39 (false) tight false want -1 raise>0.35 wide>1 bad 0.03 much 0.00 was 0.61, eye 0.62, raise 0.35 side -1.00
  [FAIL] END 150 yaw 523 :: room got 0.68 then 0.42 there 0.40 (false) tight false want -1 raise>0.35 wide>1 bad 0.08 much 0.00 was 0.63, eye 0.64, raise 0.35 side -1.00
  [FAIL] END 153 yaw 527 :: room got 0.66 then 0.42 there 0.42 (false) tight false want -1 raise>0.35 wide>1 bad 0.13 much 0.00 was 0.64, eye 0.65, raise 0.35 side -1.00
  [FAIL] END 156 yaw 531 :: room got 0.64 then 0.41 there 0.44 (false) tight false want -1 raise>0.35 wide>1 bad 0.00 much 0.00 was 0.65, eye 0.64, raise 0.35 side -1.00
  [FAIL] END 159 yaw 534 :: room got 0.62 then 0.41 there 0.47 (false) tight false want -1 raise>0.35 wide>1 bad 0.00 much 0.00 was 0.63, eye 0.63, raise 0.35 side -1.00
  [FAIL] END 162 yaw 538 :: room got 0.60 then 0.40 there 0.51 (false) tight false want -1 raise>0.35 wide>1 bad 0.00 much 0.00 was 0.62, eye 0.61, raise 0.35 side -1.00
  [FAIL] END 165 yaw 541 :: room got 0.60 then 0.40 there 0.57 (false) tight false want -1 raise>1.00 wide>1 bad 0.02 much 0.00 was 0.59, eye 0.60, raise 0.55 side -1.00
  [FAIL] END 168 yaw 545 :: room got 0.74 then 0.41 there 0.72 (true) tight false want -1 raise>1.00 wide>0 bad 0.07 much 0.00 was 0.61, eye 0.62, raise 0.85 side -1.00
  [FAIL] END 171 yaw 549 :: room got 1.00 then 0.41 there 0.98 (true) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.68, eye 0.68, raise 1.00 side -1.00
  [FAIL] END 174 yaw 552 :: room got 0.94 then 1.11 there 0.00 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.03 was 0.68, eye 0.68, raise 1.00 side -0.65
  [FAIL] END 177 yaw 556 :: room got 1.18 then 1.11 there 0.00 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.08 was 0.68, eye 0.68, raise 1.00 side -0.30
  [FAIL] END 180 yaw 559 :: room got 1.15 then 1.12 there 0.00 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.13 was 0.68, eye 0.68, raise 1.00 side 0.05
  [FAIL] END 183 yaw 563 :: room got 1.16 then 1.12 there 0.00 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.18 was 0.68, eye 0.70, raise 1.00 side 0.40
  [FAIL] END 186 yaw 567 :: room got 1.18 then 1.12 there 0.40 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.23 was 0.73, eye 0.75, raise 1.00 side 0.75
  [FAIL] END 189 yaw 570 :: room got 1.22 then 1.13 there 0.39 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.28 was 0.78, eye 0.79, raise 1.00 side 1.00
  [FAIL] END 192 yaw 574 :: room got 1.22 then 1.15 there 0.38 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.33 was 0.83, eye 0.84, raise 1.00 side 1.00
  [FAIL] END 195 yaw 577 :: room got 1.22 then 1.17 there 0.38 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.38 was 0.87, eye 0.88, raise 1.00 side 1.00
  [FAIL] END 198 yaw 581 :: room got 1.22 then 1.20 there 0.38 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.43 was 0.90, eye 0.91, raise 1.00 side 1.00
  [FAIL] END 201 yaw 585 :: room got 1.29 then 1.20 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 0.48 was 0.94, eye 0.95, raise 0.80 side 1.00
  [FAIL] END 204 yaw 588 :: room got 1.63 then 1.17 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 0.53 was 0.98, eye 1.01, raise 0.50 side 1.00
  [FAIL] END 207 yaw 592 :: room got 1.52 then 1.16 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 0.58 was 1.06, eye 1.07, raise 0.20 side 1.00
  [FAIL] END 210 yaw 595 :: room got 1.00 then 1.16 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 0.63 was 1.10, eye 1.07, raise 0.00 side 1.00
  [FAIL] END 213 yaw 599 :: room got 1.00 then 1.18 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 0.68 was 1.03, eye 1.02, raise 0.00 side 1.00
  [FAIL] END 216 yaw 603 :: room got 1.00 then 1.21 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 0.73 was 1.01, eye 1.01, raise 0.00 side 1.00
  [FAIL] END 219 yaw 606 :: room got 1.00 then 1.24 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 0.78 was 1.00, eye 1.00, raise 0.00 side 1.00
  [FAIL] END 222 yaw 610 :: room got 1.00 then 1.86 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 0.83 was 1.00, eye 1.00, raise 0.00 side 1.00
  [FAIL] END 225 yaw 613 :: room got 1.13 then 1.93 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 0.88 was 1.00, eye 1.00, raise 0.00 side 1.00
  [FAIL] END 228 yaw 617 :: room got 1.14 then 2.01 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 0.93 was 1.00, eye 1.00, raise 0.00 side 1.00
  [FAIL] SUM a small house, a host without one before 0: eyes 95 of 1528, changes 3 (2 turning), middle 84, wall 0, cut 0, leap 0.56; to the corner by the post after 0.32 s: in the picture; looks round at the other corner after 2.40 s: his eyes; looks round at the other corner after 3.92 s: in the picture; 
  [FAIL] RL1 :: a small house, a host without one: 1528 ticks, his own eyes 6 %, 3 changes (2 while he looks round) to the corner by the post after 0.32 s: in the picture; looks round at the other corner after 2.40 s: his eyes; looks round at the other corner after 3.92 s: in the picture; 
  [FAIL] RL3 :: a small house, a host without one: at most 0.56 m in a tick (looks round at the end wall after 0.63 s, arm 2.31 of 1.78, raised 0.00, side 1.00, by (-0.32, -0.11, -0.45))
```

probe_leap @ 00277e53, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [FAIL] LEAP 0.56 looks round at the end wall after 0.63 s at (-2.71, 0.01, -1.74) yaw 390 :: room got 2.95 then 1.91 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 4.07 was 3.27, eye 3.17, raise 0.00 side 1.00 || room got 1.83 then 1.88 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 4.08 was 3.17, eye 2.87, raise 0.00 side 1.00 >> room got 1.78 then 1.85 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 4.10 was 2.87, eye 2.31, raise 0.00 side 1.00
  [FAIL] END 123 yaw 491 :: room got 1.13 then 0.54 there 0.43 (false) tight false want -1 raise>0.00 wide>0 bad 0.00 much 0.00 was 1.19, eye 1.14, raise 0.00 side -1.00
  [FAIL] END 126 yaw 495 :: room got 0.98 then 0.51 there 0.41 (false) tight false want -1 raise>0.00 wide>0 bad 0.00 much 0.00 was 1.05, eye 1.01, raise 0.00 side -1.00
  [FAIL] END 129 yaw 498 :: room got 0.86 then 0.49 there 0.40 (false) tight false want -1 raise>0.00 wide>0 bad 0.00 much 0.00 was 0.94, eye 0.91, raise 0.00 side -1.00
  [FAIL] END 132 yaw 502 :: room got 0.78 then 0.47 there 0.39 (false) tight false want -1 raise>0.00 wide>0 bad 0.00 much 0.00 was 0.86, eye 0.83, raise 0.00 side -1.00
  [FAIL] END 135 yaw 505 :: room got 0.71 then 0.45 there 0.39 (false) tight false want -1 raise>0.00 wide>0 bad 0.00 much 0.00 was 0.78, eye 0.76, raise 0.00 side -1.00
  [FAIL] END 138 yaw 509 :: room got 0.65 then 0.43 there 0.38 (false) tight false want -1 raise>0.00 wide>0 bad 0.00 much 0.00 was 0.71, eye 0.69, raise 0.00 side -1.00
  [FAIL] END 141 yaw 513 :: room got 0.60 then 0.42 there 0.38 (false) tight false want -1 raise>0.00 wide>0 bad 0.00 much 0.00 was 0.66, eye 0.64, raise 0.00 side -1.00
  [FAIL] END 144 yaw 516 :: room got 0.60 then 0.42 there 0.38 (false) tight false want -1 raise>0.35 wide>1 bad 0.00 much 0.00 was 0.61, eye 0.61, raise 0.20 side -1.00
  [FAIL] END 147 yaw 520 :: room got 0.70 then 0.43 there 0.39 (false) tight false want -1 raise>0.35 wide>1 bad 0.03 much 0.00 was 0.61, eye 0.62, raise 0.35 side -1.00
  [FAIL] END 150 yaw 523 :: room got 0.68 then 0.42 there 0.40 (false) tight false want -1 raise>0.35 wide>1 bad 0.08 much 0.00 was 0.63, eye 0.64, raise 0.35 side -1.00
  [FAIL] END 153 yaw 527 :: room got 0.66 then 0.42 there 0.42 (false) tight false want -1 raise>0.35 wide>1 bad 0.13 much 0.00 was 0.64, eye 0.65, raise 0.35 side -1.00
  [FAIL] END 156 yaw 531 :: room got 0.64 then 0.41 there 0.44 (false) tight false want -1 raise>0.35 wide>1 bad 0.00 much 0.00 was 0.65, eye 0.64, raise 0.35 side -1.00
  [FAIL] END 159 yaw 534 :: room got 0.62 then 0.41 there 0.47 (false) tight false want -1 raise>0.35 wide>1 bad 0.00 much 0.00 was 0.63, eye 0.63, raise 0.35 side -1.00
  [FAIL] END 162 yaw 538 :: room got 0.60 then 0.40 there 0.51 (false) tight false want -1 raise>0.35 wide>1 bad 0.00 much 0.00 was 0.62, eye 0.61, raise 0.35 side -1.00
  [FAIL] END 165 yaw 541 :: room got 0.60 then 0.40 there 0.57 (false) tight false want -1 raise>1.00 wide>1 bad 0.02 much 0.00 was 0.59, eye 0.60, raise 0.55 side -1.00
  [FAIL] END 168 yaw 545 :: room got 0.74 then 0.41 there 0.72 (true) tight false want -1 raise>1.00 wide>0 bad 0.07 much 0.00 was 0.61, eye 0.62, raise 0.85 side -1.00
  [FAIL] END 171 yaw 549 :: room got 1.00 then 0.41 there 0.98 (true) tight false want -1 raise>1.00 wide>0 bad 0.00 much 0.00 was 0.68, eye 0.68, raise 1.00 side -1.00
  [FAIL] END 174 yaw 552 :: room got 0.94 then 1.11 there 0.00 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.03 was 0.68, eye 0.68, raise 1.00 side -0.65
  [FAIL] END 177 yaw 556 :: room got 1.18 then 1.11 there 0.00 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.08 was 0.68, eye 0.68, raise 1.00 side -0.30
  [FAIL] END 180 yaw 559 :: room got 1.15 then 1.12 there 0.00 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.13 was 0.68, eye 0.68, raise 1.00 side 0.05
  [FAIL] END 183 yaw 563 :: room got 1.16 then 1.12 there 0.00 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.18 was 0.68, eye 0.70, raise 1.00 side 0.40
  [FAIL] END 186 yaw 567 :: room got 1.18 then 1.12 there 0.40 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.23 was 0.73, eye 0.75, raise 1.00 side 0.75
  [FAIL] END 189 yaw 570 :: room got 1.22 then 1.13 there 0.39 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.28 was 0.78, eye 0.79, raise 1.00 side 1.00
  [FAIL] END 192 yaw 574 :: room got 1.22 then 1.15 there 0.38 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.33 was 0.83, eye 0.84, raise 1.00 side 1.00
  [FAIL] END 195 yaw 577 :: room got 1.22 then 1.17 there 0.38 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.38 was 0.87, eye 0.88, raise 1.00 side 1.00
  [FAIL] END 198 yaw 581 :: room got 1.22 then 1.20 there 0.38 (false) tight false want 1 raise>1.00 wide>0 bad 0.00 much 0.43 was 0.90, eye 0.91, raise 1.00 side 1.00
  [FAIL] END 201 yaw 585 :: room got 1.29 then 1.20 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 0.48 was 0.94, eye 0.95, raise 0.80 side 1.00
  [FAIL] END 204 yaw 588 :: room got 1.63 then 1.17 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 0.53 was 0.98, eye 1.01, raise 0.50 side 1.00
  [FAIL] END 207 yaw 592 :: room got 1.52 then 1.16 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 0.58 was 1.06, eye 1.07, raise 0.20 side 1.00
  [FAIL] END 210 yaw 595 :: room got 1.00 then 1.16 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 0.63 was 1.10, eye 1.07, raise 0.00 side 1.00
  [FAIL] END 213 yaw 599 :: room got 1.00 then 1.18 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 0.68 was 1.03, eye 1.02, raise 0.00 side 1.00
  [FAIL] END 216 yaw 603 :: room got 1.00 then 1.21 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 0.73 was 1.01, eye 1.01, raise 0.00 side 1.00
  [FAIL] END 219 yaw 606 :: room got 1.00 then 1.24 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 0.78 was 1.00, eye 1.00, raise 0.00 side 1.00
  [FAIL] END 222 yaw 610 :: room got 1.00 then 1.86 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 0.83 was 1.00, eye 1.00, raise 0.00 side 1.00
  [FAIL] END 225 yaw 613 :: room got 1.13 then 1.93 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 0.88 was 1.00, eye 1.00, raise 0.00 side 1.00
  [FAIL] END 228 yaw 617 :: room got 1.14 then 2.01 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 0.93 was 1.00, eye 1.00, raise 0.00 side 1.00
  [FAIL] SUM a small house, a host without one before 0: eyes 95 of 1528, changes 3 (2 turning), middle 84, wall 0, cut 0, leap 0.56; to the corner by the post after 0.32 s: in the picture; looks round at the other corner after 2.40 s: his eyes; looks round at the other corner after 3.92 s: in the picture; 
  [FAIL] RL1 :: a small house, a host without one: 1528 ticks, his own eyes 6 %, 3 changes (2 while he looks round) to the corner by the post after 0.32 s: in the picture; looks round at the other corner after 2.40 s: his eyes; looks round at the other corner after 3.92 s: in the picture; 
  [PASS] RL2 :: a small house, a host without one: cut in 0 ticks 
  [PASS] RL2 :: a small house, a host without one: in the middle of the picture in 84 of 1528 ticks looks round at the corner by the post after 0.55 s arm 2.22 raised 0.00 side 0.68 narrow 0.5; looks round at the end wall after 1.43 s arm 1.38 raised 0.00 side 0.56 narrow 0.0; looks round at the door again after 4.37 s arm 0.86 raised 0.00 side 0.25 narrow 0.0; 
  [PASS] RL8 :: a small house, a host without one: in or behind a wall in 0 of 1528 ticks 
  [PASS] RL10 :: a small house, a host without one: the picture looks at most 0.0 degrees beside where he looks
  [FAIL] RL3 :: a small house, a host without one: at most 0.56 m in a tick (looks round at the end wall after 0.63 s, arm 2.31 of 1.78, raised 0.00, side 1.00, by (-0.32, -0.11, -0.45))
  [FAIL] LEAP 0.47 looks round at the end wall after 0.67 s at (-2.71, 0.01, -1.74) yaw 393 :: room got 2.93 then 1.89 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 4.10 was 3.11, eye 3.05, raise 0.00 side 1.00 || room got 1.81 then 1.87 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 4.12 was 3.05, eye 2.75, raise 0.00 side 1.00 >> room got 1.76 then 1.84 there 0.00 (false) tight false want 1 raise>0.00 wide>0 bad 0.00 much 4.13 was 2.75, eye 2.29, raise 0.00 side 1.00
  [FAIL] SUM a small house, a host with its own view before 0: eyes 95 of 1528, changes 3 (2 turning), middle 92, wall 0, cut 0, leap 0.47; to the corner by the post after 0.32 s: in the picture; looks round at the other corner after 2.40 s: his eyes; looks round at the other corner after 3.92 s: in the picture; 
  [FAIL] RL1 :: a small house, a host with its own view: 1528 ticks, his own eyes 6 %, 3 changes (2 while he looks round) to the corner by the post after 0.32 s: in the picture; looks round at the other corner after 2.40 s: his eyes; looks round at the other corner after 3.92 s: in the picture; 
  [PASS] RL2 :: a small house, a host with its own view: cut in 0 ticks 
  [PASS] RL2 :: a small house, a host with its own view: in the middle of the picture in 92 of 1528 ticks looks round at the corner by the post after 0.52 s arm 1.88 raised 0.00 side 0.78 narrow 0.3; looks round at the corner by the post after 3.77 s arm 1.07 raised 1.00 side -0.45 narrow 0.0; looks round at the door again after 2.98 s arm 0.97 raised 0.00 side -0.48 narrow 0.0; 
  [PASS] RL8 :: a small house, a host with its own view: in or behind a wall in 0 of 1528 ticks 
  [PASS] RL10 :: a small house, a host with its own view: the picture looks at most 0.0 degrees beside where he looks
  [FAIL] RL3 :: a small house, a host with its own view: at most 0.47 m in a tick (looks round at the end wall after 0.67 s, arm 2.29 of 1.76, raised 0.00, side 1.00, by (-0.26, -0.09, -0.38))
  [PASS] RL4 :: his back to the wall: arm 0.92, his own view 0.0, cut 0 
  [PASS] RL4 :: his back to the wall: the lens in or behind it in 0 ticks
  [PASS] RL9 :: the leaf of a door stays where the open is behind it
  [PASS] RL9 :: the leaf of a door on its wall gives way, with a room behind it
  [PASS] RL9 :: a wall as thin does not
  [PASS] RL9 :: nor does it beside its end, as at a doorway
  [PASS] RL5 :: a post 1.1 m behind him: arm 2.67
       in the niche: his own view 1.0, arm 0.36, changes 0
  [PASS] RL6 :: into the niche and out: 1 changes, now 0.0
  [FAIL] SUM the Flagon's upper floor before 0: eyes 0 of 2427, changes 0 (0 turning), middle 131, wall 0, cut 0, leap 0.45; 
  [PASS] RL1 :: the Flagon's upper floor: 2427 ticks, his own eyes 0 %, 0 changes (0 while he looks round) 
  [PASS] RL2 :: the Flagon's upper floor: cut in 0 ticks 
  [PASS] RL2 :: the Flagon's upper floor: in the middle of the picture in 131 of 2427 ticks to the passage after 0.60 s arm 2.02 raised 0.00 side 0.62 narrow 0.6; looks round in the passage after 2.57 s arm 0.70 raised 0.00 side -0.05 narrow 0.0; to Marta's room after 0.43 s arm 0.99 raised 0.00 side 0.35 narrow 1.0; to the merchant's room after 0.65 s arm 1.55 raised 0.00 side -0.35 narrow 1.0; 
  [PASS] RL8 :: the Flagon's upper floor: in or behind a wall in 0 of 2427 ticks 
  [PASS] RL10 :: the Flagon's upper floor: the picture looks at most 0.0 degrees beside where he looks
  [PASS] RL3 :: the Flagon's upper floor: at most 0.45 m in a tick (looks round in the passage's end after 1.38 s, arm 1.10 of 1.01, raised 0.00, side -1.00, by (-0.09, -0.09, -0.43))
  [FAIL] SUM plant 2: eyes 0 of 2427, changes 0 (0 turning), middle 131, leap 0.45; 
  [FAIL] RL7 :: planted: room that counts while he turns is seen, 0 changes upstairs
  [FAIL] SUM plant 1: eyes 95 of 1528, changes 3 (2 turning), middle 84, leap 0.56; to the corner by the post after 0.32 s: in the picture; looks round at the other corner after 2.40 s: his eyes; looks round at the other corner after 3.92 s: in the picture; 
  [PASS] RL7 :: planted: a lens that hears late of the post is seen to leap, 0.56 m (looks round at the end wall after 0.63 s, arm 2.31 of 1.78, raised 0.00, side 1.00, by (-0.32, -0.11, -0.45))
  [FAIL] SUM plant 4: eyes 17 of 1528, changes 1 (0 turning), middle 198, leap 0.56; to the corner by the post after 0.32 s: in the picture; 
  [PASS] RL7 :: planted: slow from shoulder to shoulder he is seen in the middle, 198 of 1528 ticks
       CORNER way 0: his eyes 0 of 900, 0 changes 
  [FAIL] SUM plant 0: eyes 0 of 900, changes 0 (0 turning), middle 77, leap 0.30; 
       CORNER way 2: his eyes 0 of 900, 0 changes 
  [FAIL] SUM plant 2: eyes 0 of 900, changes 0 (0 turning), middle 77, leap 0.30; 
       CORNER way 8: his eyes 0 of 900, 0 changes 
  [FAIL] SUM plant 8: eyes 0 of 900, changes 0 (0 turning), middle 106, leap 0.30; 
       CORNER way 16: his eyes 0 of 900, 0 changes 
  [FAIL] SUM plant 16: eyes 0 of 900, changes 0 (0 turning), middle 82, leap 1.26; 
  [FAIL] SUM a small house before 0: eyes 878 of 1506, changes 9 (8 turning), middle 134, wall 0, cut 9, leap 0.33; looks round at the corner by the post after 0.72 s: in the picture; looks round at the corner by the post after 1.48 s: his eyes; to the end wall after 0.37 s: in the picture; looks round at the end wall after 1.63 s: his eyes; looks round at the end wall after 4.32 s: in the picture; looks round at the other corner after 1.13 s: his eyes; looks round at the other corner after 4.52 s: in the picture; looks round at the door again after 1.62 s: his eyes; looks round at the door again after 4.33 s: in the picture; 
       planted: a small house: 1506 ticks, his own eyes 58 %, 9 changes (8 while he looks round) looks round at the corner by the post after 0.72 s: in the picture; looks round at the corner by the post after 1.48 s: his eyes; to the end wall after 0.37 s: in the picture; looks round at the end wall after 1.63 s: his eyes; looks round at the end wall after 4.32 s: in the picture; looks round at the other corner after 1.13 s: his eyes; looks round at the other corner after 4.52 s: in the picture; looks round at the door again after 1.62 s: his eyes; looks round at the door again after 4.33 s: in the picture;  cut 9
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: planted: a picture turned 34 degrees is seen (34.4)
  [PASS] RL8 :: planted: a lens that goes into the wall behind him is seen in 443 ticks
  [PASS] RL7 :: planted: the lens of before is seen to change or to cut him
ROOM LENS: 62 checks, 5 failed
```
