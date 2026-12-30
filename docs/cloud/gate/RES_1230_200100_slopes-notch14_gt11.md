# Result 1230_200100_slopes-notch14_gt11 (final, 20:27 UTC, by GT11)
- branch: claude/prod-slopes-falls @ edb4bd56; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 20:06 UTC: test_work_free_notch.** What is not named here is free.

**Twice the same.** All FAIL lines, whole:
```
FAIL-LIST a townsman, wait 0.50, again 0.00: out of 8 of 9, not out: ["0/2 (-0.3, -0.32, -0.71) freed 1 stood 0 floor 10 wall 1 hangs 0.25 way 0 v (0.0, -2.8, -0.1)"]
FAIL-LIST a townsman, wait 0.90, again 0.00: out of 7 of 9, not out: ["0/2 (-0.3, 0.02, -0.71) freed 1 stood 0 floor 13 wall 1 hangs 1.08 way 0 v (0.0, 1.3, -0.1)", "2/2 (0.0, -0.78, -0.71) freed 0 stood 0 floor 2 wall 1 hangs 0.62 way 0 v (0.0, -1.0, -0.6)"]
FAIL-LIST a townsman, wait 0.50, again 0.15: out of 8 of 9, not out: ["0/2 (-0.3, -0.32, -0.71) freed 1 stood 0 floor 10 wall 1 hangs 0.25 way 0 v (0.0, -2.8, -0.1)"]
FAIL-LIST a townsman, wait 0.90, again 0.15: out of 7 of 9, not out: ["0/2 (-0.3, 0.02, -0.71) freed 1 stood 0 floor 13 wall 1 hangs 0.57 way 0 v (0.0, 1.3, -0.1)", "2/2 (0.0, -0.77, -0.71) freed 0 stood 0 floor 2 wall 1 hangs 0.77 way 0 v (0.0, -1.0, -0.4)"]
FAIL WF1 a townsman gets out of 5 of 9 notches on his own way [8.90155506134033, 8.48994827270508, 0.77667623758316, 8.94566249847412, 8.48995399475098, 0.93536424636841, 8.94235420227051, 8.48994445800781, 0.93422710895538]; up the steep face he ran, which is no way out, at [1, 4, 7]
FAIL-LIST a townsman notch 0 way 1: (8.49, -14.63, 0.0) freed 0 stood 3 floor 4 wall 0 hangs 0.00 way 0 v (2.3, -15.0, 0.0)
FAIL-LIST a townsman notch 0 way 2: (-0.3, -0.32, -0.71) freed 1 stood 5 floor 10 wall 1 hangs 0.25 way 0 v (0.0, -2.8, -0.1)
FAIL-LIST a townsman notch 1 way 1: (8.49, -14.63, 0.0) freed 0 stood 3 floor 4 wall 0 hangs 0.00 way 0 v (2.3, -15.0, 0.0)
FAIL-LIST a townsman notch 2 way 1: (8.49, -14.63, 0.0) freed 0 stood 3 floor 4 wall 0 hangs 0.00 way 0 v (2.3, -15.0, 0.0)
FAIL WF2 a townsman runs up the faces of the cleft on ways [9, 10] (with it off: highest [6.47423553466797, 7.43079376220703, 0.0])
FAIL WF6 a player who hung for three seconds and drops 0.15 m lands with -1.0 m/s
FAIL WF6 planted: without it he lands with -1.0 m/s
FAIL WF1 a player in the notch with a lip of 1.00: ways that bring him out [3], he rested at (-0.001039, 40.42176, 0.0)
test_work_free_notch: 5 FAILED
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_work_free_notch [--fixed-fps 60] | edb4bd56 | **FAIL** rc=1 | 94 | 3.1 | 0 | 0 | 1 |
| test_work_free_notch [--fixed-fps 60] (again) | edb4bd56 | **FAIL** rc=1 | 87 | 3.1 | 0 | 0 | 2 |

**test_work_free_notch [--fixed-fps 60]** @ edb4bd56 (rc=1, 94 s)
```
FAIL-LIST a townsman, wait 0.50, again 0.00: out of 8 of 9, not out: ["0/2 (-0.3, -0.32, -0.71) freed 1 stood 0 floor 10 wall 1 hangs 0.25 way 0 v (0.0, -2.8, -0.1)"]
FAIL-LIST a townsman, wait 0.90, again 0.00: out of 7 of 9, not out: ["0/2 (-0.3, 0.02, -0.71) freed 1 stood 0 floor 13 wall 1 hangs 1.08 way 0 v (0.0, 1.3, -0.1)", "2/2 (0.0, -0.78, -0.71) freed 0 stood 0 floor 2 wall 1 hangs 0.62 way 0 v (0.0, -1.0, -0.6)"]
FAIL-LIST a townsman, wait 0.50, again 0.15: out of 8 of 9, not out: ["0/2 (-0.3, -0.32, -0.71) freed 1 stood 0 floor 10 wall 1 hangs 0.25 way 0 v (0.0, -2.8, -0.1)"]
FAIL-LIST a townsman, wait 0.90, again 0.15: out of 7 of 9, not out: ["0/2 (-0.3, 0.02, -0.71) freed 1 stood 0 floor 13 wall 1 hangs 0.57 way 0 v (0.0, 1.3, -0.1)", "2/2 (0.0, -0.77, -0.71) freed 0 stood 0 floor 2 wall 1 hangs 0.77 way 0 v (0.0, -1.0, -0.4)"]
FAIL WF1 a townsman gets out of 5 of 9 notches on his own way [8.90155506134033, 8.48994827270508, 0.77667623758316, 8.94566249847412, 8.48995399475098, 0.93536424636841, 8.94235420227051, 8.48994445800781, 0.93422710895538]; up the steep face he ran, which is no way out, at [1, 4, 7]
FAIL-LIST a townsman notch 0 way 1: (8.49, -14.63, 0.0) freed 0 stood 3 floor 4 wall 0 hangs 0.00 way 0 v (2.3, -15.0, 0.0)
FAIL-LIST a townsman notch 0 way 2: (-0.3, -0.32, -0.71) freed 1 stood 5 floor 10 wall 1 hangs 0.25 way 0 v (0.0, -2.8, -0.1)
FAIL-LIST a townsman notch 1 way 1: (8.49, -14.63, 0.0) freed 0 stood 3 floor 4 wall 0 hangs 0.00 way 0 v (2.3, -15.0, 0.0)
FAIL-LIST a townsman notch 2 way 1: (8.49, -14.63, 0.0) freed 0 stood 3 floor 4 wall 0 hangs 0.00 way 0 v (2.3, -15.0, 0.0)
FAIL WF2 a townsman runs up the faces of the cleft on ways [9, 10] (with it off: highest [6.47423553466797, 7.43079376220703, 0.0])
FAIL WF6 a player who hung for three seconds and drops 0.15 m lands with -1.0 m/s
FAIL WF6 planted: without it he lands with -1.0 m/s
FAIL WF1 a player in the notch with a lip of 1.00: ways that bring him out [3], he rested at (-0.001039, 40.42176, 0.0)
test_work_free_notch: 5 FAILED
```

**test_work_free_notch [--fixed-fps 60] (again)** @ edb4bd56 (rc=1, 87 s)
```
FAIL-LIST a townsman, wait 0.50, again 0.00: out of 8 of 9, not out: ["0/2 (-0.3, -0.32, -0.71) freed 1 stood 0 floor 10 wall 1 hangs 0.25 way 0 v (0.0, -2.8, -0.1)"]
FAIL-LIST a townsman, wait 0.90, again 0.00: out of 7 of 9, not out: ["0/2 (-0.3, 0.02, -0.71) freed 1 stood 0 floor 13 wall 1 hangs 1.08 way 0 v (0.0, 1.3, -0.1)", "2/2 (0.0, -0.78, -0.71) freed 0 stood 0 floor 2 wall 1 hangs 0.62 way 0 v (0.0, -1.0, -0.6)"]
FAIL-LIST a townsman, wait 0.50, again 0.15: out of 8 of 9, not out: ["0/2 (-0.3, -0.32, -0.71) freed 1 stood 0 floor 10 wall 1 hangs 0.25 way 0 v (0.0, -2.8, -0.1)"]
FAIL-LIST a townsman, wait 0.90, again 0.15: out of 7 of 9, not out: ["0/2 (-0.3, 0.02, -0.71) freed 1 stood 0 floor 13 wall 1 hangs 0.57 way 0 v (0.0, 1.3, -0.1)", "2/2 (0.0, -0.77, -0.71) freed 0 stood 0 floor 2 wall 1 hangs 0.77 way 0 v (0.0, -1.0, -0.4)"]
FAIL WF1 a townsman gets out of 5 of 9 notches on his own way [8.90155506134033, 8.48994827270508, 0.77667623758316, 8.94566249847412, 8.48995399475098, 0.93536424636841, 8.94235420227051, 8.48994445800781, 0.93422710895538]; up the steep face he ran, which is no way out, at [1, 4, 7]
FAIL-LIST a townsman notch 0 way 1: (8.49, -14.63, 0.0) freed 0 stood 3 floor 4 wall 0 hangs 0.00 way 0 v (2.3, -15.0, 0.0)
FAIL-LIST a townsman notch 0 way 2: (-0.3, -0.32, -0.71) freed 1 stood 5 floor 10 wall 1 hangs 0.25 way 0 v (0.0, -2.8, -0.1)
FAIL-LIST a townsman notch 1 way 1: (8.49, -14.63, 0.0) freed 0 stood 3 floor 4 wall 0 hangs 0.00 way 0 v (2.3, -15.0, 0.0)
FAIL-LIST a townsman notch 2 way 1: (8.49, -14.63, 0.0) freed 0 stood 3 floor 4 wall 0 hangs 0.00 way 0 v (2.3, -15.0, 0.0)
FAIL WF2 a townsman runs up the faces of the cleft on ways [9, 10] (with it off: highest [6.47423553466797, 7.43079376220703, 0.0])
FAIL WF6 a player who hung for three seconds and drops 0.15 m lands with -1.0 m/s
FAIL WF6 planted: without it he lands with -1.0 m/s
FAIL WF1 a player in the notch with a lip of 1.00: ways that bring him out [3], he rested at (-0.001039, 40.42176, 0.0)
test_work_free_notch: 5 FAILED
```
