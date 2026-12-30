# Result 1230_194750_slopes-free10_gt13 (finished, 20:24 UTC, by GT13)
- branch: claude/prod-slopes-falls @ e982fb7b4e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 19:50 UTC: test_work_free_notch, test_work_free_dungeons, test_work_free, test_work_free_notch_again.** What is not named here is free.
- **1 pass, 3 not, 0 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 1


- **test_work_free_notch against free7 (03637194fc, GT11's page):** 6 red. Better: the townsman is out of 8 of 9 notches (6), held only in notch 0 by way 2 (-0.3, -0.33, -0.71), hanging 0.25; the player's lip of 0.95 lets him out 6 of 8 ways (2), missing 0 (the open side) and 4; lip 0.80 4 of 8 (2), missing 0, 2, 4, 6; WF4 for a player is green (it came over him at a wall, in a corner and before a gap). The same: WF1's two planted rows, where he gets out without the help too (3 and 7 ways), so those two shapes do not hold him and prove nothing; and WF4's planted row for a townsman, 0 times. Between waits of 0.50 and 0.90 s the shorter does better for a townsman, 8 of 9 against 7.
- The repeat of test_work_free_notch gives every row the same.
- **test_work_free_dungeons: no verdict, stopped by my clock at 1800 s.** Not one row was out by then, not even the first dungeon's (crypt); the game was at work all the time on one core (1674 s of 1684), 3.4 GB. So all three dungeons at their full size want well over an hour and a half here. Shorter would be: fewer places from _walls in a dungeon (it takes up to 9 for every room, the village has 90 in all), or one dungeon to a suite. If you want it run through as it is, ask with the words "guard two hours" and I do it.
- test_work_free: green, 807 s.

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_work_free_notch | e982fb7b4e | **red** | 97 | 3.1 | 1 | 0 |
| test_work_free_notch_again | e982fb7b4e | **red** | 96 | 3.1 | 2 | 0 |
| test_work_free | e982fb7b4e | PASS | 807 | 5.0 | 1 | 0 |
| test_work_free_dungeons | e982fb7b4e | **cut by the guard** | 1800 | 3.3 | 1 | 0 |

### test_work_free_notch
```
FAIL-LIST a townsman, wait 0.50, again 0.00: out of 8 of 9, not out: ["0/2 (-0.3, -0.33, -0.71) floor 10 wall 1 hangs 0.25 way 0 v (0.0, -2.8, -0.1)"]
FAIL-LIST a townsman, wait 0.90, again 0.00: out of 7 of 9, not out: ["0/2 (-0.3, 0.01, -0.71) floor 12 wall 1 hangs 1.08 way 0 v (0.0, 1.3, -0.1)", "2/2 (0.0, -0.78, -0.71) floor 2 wall 1 hangs 0.62 way 0 v (0.0, -15.0, -2.5)"]
FAIL-LIST a townsman, wait 0.50, again 0.15: out of 8 of 9, not out: ["0/2 (-0.3, -0.33, -0.71) floor 10 wall 1 hangs 0.25 way 0 v (0.0, -2.8, -0.1)"]
FAIL-LIST a townsman, wait 0.90, again 0.15: out of 7 of 9, not out: ["0/2 (-0.3, 0.01, -0.71) floor 12 wall 1 hangs 0.55 way 0 v (0.0, 1.3, -0.1)", "2/2 (0.0, -0.78, -0.71) floor 2 wall 1 hangs 0.77 way 0 v (0.0, -15.0, -2.5)"]
FAIL WF1 a townsman gets out of 8 of 9 notches on his own way [8.89585113525391, 8.48994827270508, 0.77601927518845, 8.50235939025879, 8.48995399475098, 0.93356871604919, 8.49465560913086, 8.48994445800781, 0.93546849489212]
FAIL-LIST a townsman notch 0 way 2: (-0.3, -0.33, -0.71) floor 10 wall 1 hangs 0.25 way 0 v (0.0, -2.8, -0.1)
FAIL WF1 a player in the notch with a lip of 0.80: ways that bring him out (0 the open side) [1, 3, 5, 7], he rested at (14.00107, 40.42146, 0.0)
FAIL WF1 a player in the notch with a lip of 0.95: ways that bring him out (0 the open side) [1, 2, 3, 5, 6, 7], he rested at (27.99891, 40.4212, 0.0)
FAIL WF1 planted: without it he is held there, ways out [0, 1, 7]
FAIL WF1 planted: without it he is held there, ways out [0, 1, 2, 3, 5, 6, 7]
FAIL WF4 planted: in a notch it does, 0 times
test_work_free_notch: 6 FAILED
```

### test_work_free_notch_again
```
FAIL-LIST a townsman, wait 0.50, again 0.00: out of 8 of 9, not out: ["0/2 (-0.3, -0.33, -0.71) floor 10 wall 1 hangs 0.25 way 0 v (0.0, -2.8, -0.1)"]
FAIL-LIST a townsman, wait 0.90, again 0.00: out of 7 of 9, not out: ["0/2 (-0.3, 0.01, -0.71) floor 12 wall 1 hangs 1.08 way 0 v (0.0, 1.3, -0.1)", "2/2 (0.0, -0.78, -0.71) floor 2 wall 1 hangs 0.62 way 0 v (0.0, -15.0, -2.5)"]
FAIL-LIST a townsman, wait 0.50, again 0.15: out of 8 of 9, not out: ["0/2 (-0.3, -0.33, -0.71) floor 10 wall 1 hangs 0.25 way 0 v (0.0, -2.8, -0.1)"]
FAIL-LIST a townsman, wait 0.90, again 0.15: out of 7 of 9, not out: ["0/2 (-0.3, 0.01, -0.71) floor 12 wall 1 hangs 0.55 way 0 v (0.0, 1.3, -0.1)", "2/2 (0.0, -0.78, -0.71) floor 2 wall 1 hangs 0.77 way 0 v (0.0, -15.0, -2.5)"]
FAIL WF1 a townsman gets out of 8 of 9 notches on his own way [8.89585113525391, 8.48994827270508, 0.77601927518845, 8.50235939025879, 8.48995399475098, 0.93356871604919, 8.49465560913086, 8.48994445800781, 0.93546849489212]
FAIL-LIST a townsman notch 0 way 2: (-0.3, -0.33, -0.71) floor 10 wall 1 hangs 0.25 way 0 v (0.0, -2.8, -0.1)
FAIL WF1 a player in the notch with a lip of 0.80: ways that bring him out (0 the open side) [1, 3, 5, 7], he rested at (14.00107, 40.42146, 0.0)
FAIL WF1 a player in the notch with a lip of 0.95: ways that bring him out (0 the open side) [1, 2, 3, 5, 6, 7], he rested at (27.99891, 40.4212, 0.0)
FAIL WF1 planted: without it he is held there, ways out [0, 1, 7]
FAIL WF1 planted: without it he is held there, ways out [0, 1, 2, 3, 5, 6, 7]
FAIL WF4 planted: in a notch it does, 0 times
test_work_free_notch: 6 FAILED
```

### test_work_free_dungeons
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
```
