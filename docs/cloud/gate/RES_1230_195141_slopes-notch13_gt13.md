# Result 1230_195141_slopes-notch13_gt13 (finished, 20:12 UTC, by GT13)
- branch: claude/prod-slopes-falls @ c5dab43e3d; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 19:56 UTC: test_work_free_notch.** What is not named here is free.
- **0 pass, 1 not, 0 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 0


- **test_work_free_notch: the townsmen's numbers are those of e982fb7b4e to the digit (free10); what is new is the measure.** The row now counts running up the steep face as no way out: 8 of 9 becomes 5 of 9 (way 1 of every notch, 8.49 m out and 14.63 m up, at 15 m/s), and WF2 says the same of the cleft on ways 9 and 10, with the help off as well (6.47 and 7.43 m up): so it is his running up the face, not the help, that these name. Notch 0 way 2 holds him as before. The player's lips of 0.80 and 0.95 are unchanged (4 and 6 of 8 ways).

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_work_free_notch | c5dab43e3d | **red** | 86 | 3.1 | 1 | 0 |

### test_work_free_notch
```
FAIL-LIST a townsman, wait 0.50, again 0.00: out of 8 of 9, not out: ["0/2 (-0.3, -0.33, -0.71) floor 10 wall 1 hangs 0.25 way 0 v (0.0, -2.8, -0.1)"]
FAIL-LIST a townsman, wait 0.90, again 0.00: out of 7 of 9, not out: ["0/2 (-0.3, 0.01, -0.71) floor 12 wall 1 hangs 1.08 way 0 v (0.0, 1.3, -0.1)", "2/2 (0.0, -0.78, -0.71) floor 2 wall 1 hangs 0.62 way 0 v (0.0, -15.0, -2.5)"]
FAIL-LIST a townsman, wait 0.50, again 0.15: out of 8 of 9, not out: ["0/2 (-0.3, -0.33, -0.71) floor 10 wall 1 hangs 0.25 way 0 v (0.0, -2.8, -0.1)"]
FAIL-LIST a townsman, wait 0.90, again 0.15: out of 7 of 9, not out: ["0/2 (-0.3, 0.01, -0.71) floor 12 wall 1 hangs 0.55 way 0 v (0.0, 1.3, -0.1)", "2/2 (0.0, -0.78, -0.71) floor 2 wall 1 hangs 0.77 way 0 v (0.0, -15.0, -2.5)"]
FAIL WF1 a townsman gets out of 5 of 9 notches on his own way [8.89585113525391, 8.48994827270508, 0.77601927518845, 8.50235939025879, 8.48995399475098, 0.93356871604919, 8.49465560913086, 8.48994445800781, 0.93546849489212]; up the steep face he ran, which is no way out, at [1, 4, 7]
FAIL-LIST a townsman notch 0 way 1: (8.49, -14.63, 0.0) floor 4 wall 0 hangs 0.00 way 0 v (2.3, -15.0, 0.0)
FAIL-LIST a townsman notch 0 way 2: (-0.3, -0.33, -0.71) floor 10 wall 1 hangs 0.25 way 0 v (0.0, -2.8, -0.1)
FAIL-LIST a townsman notch 1 way 1: (8.49, -14.63, 0.0) floor 4 wall 0 hangs 0.00 way 0 v (2.3, -15.0, 0.0)
FAIL-LIST a townsman notch 2 way 1: (8.49, -14.63, 0.0) floor 4 wall 0 hangs 0.00 way 0 v (2.3, -15.0, 0.0)
FAIL WF2 a townsman runs up the faces of the cleft on ways [9, 10] (with it off: highest [6.47423553466797, 7.43079376220703, 0.0])
FAIL WF1 a player in the notch with a lip of 0.80: ways that bring him out (0 the open side) [1, 3, 5, 7], he rested at (14.00107, 40.42146, 0.0)
FAIL WF1 a player in the notch with a lip of 0.95: ways that bring him out (0 the open side) [1, 2, 3, 5, 6, 7], he rested at (27.99891, 40.4212, 0.0)
FAIL WF4 planted: in a notch it does, 0 times
test_work_free_notch: 5 FAILED
```
