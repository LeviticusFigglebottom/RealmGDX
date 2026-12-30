# Result 1230_195139_slopes-steps12_gt6 (complete, by GT6)
- branch: claude/prod-slopes-steps-test @ c24dfa19; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_work_free_notch, test_step_slopes, 19:54 UTC. **What is not named here is free.**

`test_work_free_notch` on c24dfa19: 3 red, all WF1, against free10 (GT13, 1230_194750):
- the player: the same ways out as there, [1, 3, 5, 7] with a lip of 0.80 and [1, 2, 3, 5, 6, 7] with 0.95; nothing gained or lost.
- **a townsman gets out of 5 of 9, where free10 had 8 of 9:** the second of each three (notches 0, 1 and 2 with way 1) went from 8.49 m to 0.50, 0.45 and 0.32 m. Notch 0 way 2 stays held on both (0.78 m).
- WF4 and both rows "planted: without it he is held there", red on free10, are green here.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_work_free_notch [--fixed-fps 60] | c24dfa19 | **FAIL** rc=1 | 84 | 3.3 | 0 |
| test_step_slopes [--fixed-fps 60] | c24dfa19 | pass | 610 | 3.4 | 0 |

**test_work_free_notch [--fixed-fps 60]** @ c24dfa19 (rc=1, 84 s)
```
FAIL-LIST a townsman, wait 0.50, again 0.00: out of 5 of 9, not out: ["0/1 (0.31, -0.06, -0.23) floor 12 wall 1 hangs 0.25 way 0 v (0.6, 1.3, 0.0)", "0/2 (-0.3, -0.33, -0.71) floor 10 wall 1 hangs 0.25 way 0 v (0.0, -2.8, -0.1)", "1/1 (0.16, -0.4, -0.32) floor 7 wall 1 hangs 0.38 way 0 v (0.0, -2.8, 0.0)", "2/1 (0.07, -0.2, -0.16) floor 12 wall 0 hangs 0.00 way 1 v (0.0, 0.0, 0.0)"]
FAIL-LIST a townsman, wait 0.90, again 0.00: out of 4 of 9, not out: ["0/1 (0.26, -0.16, 0.0) floor 14 wall 0 hangs 0.43 way 0 v (1.6, 1.3, 0.0)", "0/2 (-0.3, 0.01, -0.71) floor 12 wall 1 hangs 1.08 way 0 v (0.0, 1.3, -0.1)", "1/1 (0.26, -0.16, 0.0) floor 14 wall 0 hangs 0.43 way 0 v (1.6, 1.3, 0.0)", "2/1 (0.26, -0.16, 0.0) floor 14 wall 0 hangs 0.43 way 0 v (1.6, 1.3, 0.0)", "2/2 (0.0, -0.78, -0.71) floor 2 wall 1 hangs 0.62 way 0 v (0.0, -15.0, -2.5)"]
FAIL-LIST a townsman, wait 0.50, again 0.15: out of 5 of 9, not out: ["0/1 (0.31, -0.06, -0.23) floor 12 wall 1 hangs 0.25 way 0 v (0.6, 1.3, 0.0)", "0/2 (-0.3, -0.33, -0.71) floor 10 wall 1 hangs 0.25 way 0 v (0.0, -2.8, -0.1)", "1/1 (0.33, -0.04, -0.11) floor 20 wall 1 hangs 0.32 way 0 v (0.0, -2.8, 0.0)", "2/1 (0.26, -0.16, 0.0) floor 14 wall 0 hangs 0.45 way 0 v (1.6, 1.3, 0.0)"]
FAIL-LIST a townsman, wait 0.90, again 0.15: out of 4 of 9, not out: ["0/1 (0.25, -0.16, 0.0) floor 14 wall 0 hangs 0.68 way 0 v (1.5, 1.3, 0.0)", "0/2 (-0.3, 0.01, -0.71) floor 12 wall 1 hangs 0.55 way 0 v (0.0, 1.3, -0.1)", "1/1 (0.19, -0.23, 0.0) floor 16 wall 0 hangs 0.77 way 0 v (1.4, 1.8, 0.0)", "2/1 (0.13, -0.3, 0.0) floor 16 wall 0 hangs 0.65 way 0 v (1.2, 2.1, 0.0)", "2/2 (0.0, -0.78, -0.71) floor 2 wall 1 hangs 0.77 way 0 v (0.0, -15.0, -2.5)"]
FAIL WF1 a townsman gets out of 5 of 9 notches on his own way [8.89585113525391, 0.49512609839439, 0.77601927518845, 8.50235939025879, 0.45261943340302, 0.93356871604919, 8.49465560913086, 0.31782531738281, 0.93546849489212]; up the steep face he ran, which is no way out, at []
FAIL-LIST a townsman notch 0 way 1: (0.31, -0.06, -0.23) floor 12 wall 1 hangs 0.25 way 0 v (0.6, 1.3, 0.0)
FAIL-LIST a townsman notch 0 way 2: (-0.3, -0.33, -0.71) floor 10 wall 1 hangs 0.25 way 0 v (0.0, -2.8, -0.1)
FAIL-LIST a townsman notch 1 way 1: (0.16, -0.4, -0.32) floor 7 wall 1 hangs 0.38 way 0 v (0.0, -2.8, 0.0)
FAIL-LIST a townsman notch 2 way 1: (0.26, -0.16, 0.0) floor 14 wall 0 hangs 0.30 way 0 v (1.6, 1.3, 0.0)
FAIL WF1 a player in the notch with a lip of 0.80: ways that bring him out (0 the open side) [1, 3, 5, 7], he rested at (14.00107, 40.42146, 0.0)
FAIL WF1 a player in the notch with a lip of 0.95: ways that bring him out (0 the open side) [1, 2, 3, 5, 6, 7], he rested at (27.99891, 40.4212, 0.0)
test_work_free_notch: 3 FAILED
```
