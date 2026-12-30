# Result 1230_183830_slopes-free7_gt11 (part, 1 to come, 18:43 UTC, by GT11)
- branch: claude/prod-slopes-falls @ 03637194; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 18:39 UTC: test_work_free_notch.** What is not named here is free.

Red rows and lists, whole:
```
FAIL-LIST a townsman, wait 0.50, again 0.00: out of 6 of 9, not out: ["0/2 (-0.11, -0.37, -0.71) floor 7 wall 1 hangs 0.27 way 0 v (0.0, -2.8, -0.1)", "1/2 (-0.2, 0.17, -0.71) floor 28 wall 1 hangs 0.68 way 0 v (0.0, 1.3, -0.1)", "2/2 (-0.27, 0.32, -0.71) floor 15 wall 1 hangs 0.68 way 0 v (0.0, 1.3, -0.1)"]
FAIL-LIST a townsman, wait 0.90, again 0.00: out of 6 of 9, not out: ["0/2 (-0.11, -0.04, -0.71) floor 9 wall 1 hangs 0.67 way 0 v (0.0, 1.3, -0.1)", "1/2 (-0.2, -0.17, -0.71) floor 24 wall 1 hangs 0.27 way 0 v (0.0, -2.8, -0.1)", "2/2 (0.0, -0.78, -0.71) floor 2 wall 1 hangs 0.62 way 0 v (0.0, -15.0, -2.5)"]
FAIL-LIST a townsman, wait 0.50, again 0.15: out of 6 of 9, not out: ["0/2 (-0.1, -0.38, -0.71) floor 18 wall 1 hangs 0.48 way 0 v (0.0, -2.8, -0.1)", "1/2 (-0.42, 0.01, -0.71) floor 17 wall 1 hangs 0.40 way 0 v (0.0, -2.3, 0.0)", "2/2 (-0.27, 0.32, -0.71) floor 15 wall 1 hangs 0.70 way 0 v (0.0, 1.3, -0.1)"]
FAIL-LIST a townsman, wait 0.90, again 0.15: out of 6 of 9, not out: ["0/2 (-0.09, -0.05, -0.71) floor 20 wall 1 hangs 0.23 way 0 v (0.0, 1.3, -0.1)", "1/2 (-0.21, -0.17, -0.71) floor 24 wall 1 hangs 0.87 way 0 v (0.0, -2.8, -0.1)", "2/2 (0.0, -0.78, -0.71) floor 2 wall 1 hangs 0.77 way 0 v (0.0, -15.0, -2.5)"]
ok   WF2 a player gets out of a cleft whose lip is 7 m up no better by it: aside [0.31483459472656, 0.31652069091797, 0.71871608495712], highest [0.0, 0.0, 0.0]; without it [0.31483459472656, 0.31652069091797, 0.71621042490005], [0.0, 0.0, 0.0]
FAIL WF1 a townsman gets out of 6 of 9 notches on his own way [8.89585113525391, 8.48994827270508, 0.72440147399902, 8.50235939025879, 8.48995399475098, 0.74391800165176, 8.49465560913086, 8.48994445800781, 0.76171791553497]
FAIL-LIST a townsman notch 0 way 2: (-0.11, -0.37, -0.71) floor 7 wall 1 hangs 0.27 way 0 v (0.0, -2.8, -0.1)
FAIL-LIST a townsman notch 1 way 2: (-0.2, 0.17, -0.71) floor 28 wall 1 hangs 0.68 way 0 v (0.0, 1.3, -0.1)
FAIL-LIST a townsman notch 2 way 2: (-0.27, 0.03, -0.71) floor 4 wall 1 hangs 0.25 way 0 v (0.0, -2.6, 0.0)
ok   WF2 a townsman gets out of a cleft whose lip is 7 m up no better by it: aside [11.0926647186279, 11.6760787963867, 0.71621042490005], highest [6.47423553466797, 7.43079376220703, 0.0]; without it [11.0926647186279, 11.6760787963867, 0.71621042490005], [6.47423553466797, 7.43079376220703, 0.0]
ok   WF1 a player in the notch with a lip of 0.60: ways that bring him out (0 the open side) [0, 1, 7], he rested at (-0.001043, 40.42172, 0.0)
FAIL WF1 a player in the notch with a lip of 0.80: ways that bring him out (0 the open side) [1, 7], he rested at (14.00107, 40.42146, 0.0)
FAIL WF1 a player in the notch with a lip of 0.95: ways that bring him out (0 the open side) [1, 7], he rested at (27.99891, 40.4212, 0.0)
ok   WF1 a player between ground of 58 degrees and rock of 90: ways that bring him out [0, 1, 7], he rested at (-0.287546, 40.58725, 0.0)
FAIL WF1 planted: without it he is held there, ways out [0, 1, 7]
ok   WF1 a player between ground of 61 degrees and rock of 94: ways that bring him out [0, 1, 2, 3, 5, 6, 7], he rested at (-0.461177, 40.60136, 0.0)
FAIL WF1 planted: without it he is held there, ways out [0, 1, 2, 3, 5, 6, 7]
FAIL WF4 a player: it comes over him so often at a wall, in a corner, before a gap, on a rim, on a beam, at a doorpost, on a ledge he climbs: [1, 1, 2, 0, 0, 0, 0] ["(-0.11, 0.43, 0.0) floor 46 wall 1 hangs 0.98 way 0 v (-0.1, 2.1, 0.0)", "(-0.11, 0.44, -0.11) floor 44 wall 1 hangs 0.38 way 0 v (-0.2, 2.1, 0.0)", "(0.4, 0.07, 0.16) floor 44 wall 1 hangs 0.00 way 1 v (0.0, 0.0, 0.0)", "(0.0, 0.43, 0.0) floor 50 wall 0 hangs 0.50 way 0 v (0.0, -2.0, 0.0)", "(0.0, 0.44, 0.0) floor 50 wall 0 hangs 0.50 way 0 v (0.0, -2.0, 0.0)", "(-10.25, 0.44, 4.82) floor 50 wall 0 hangs 0.00 way 0 v (-1.8, -2.0, 1.8)", "(0.0, 0.44, -11.42) floor 74 wall 0 hangs 0.00 way 0 v (0.0, 2.1, -2.5)", "(0.06, -0.45, -0.21) floor 16 wall 0 hangs 0.52 way 0 v (0.9, 2.8, 0.0)"]
ok   WF4 planted: in a notch it does, 1 times
ok   WF4 a townsman: it comes over him so often at a wall, in a corner, before a gap, on a rim, on a beam, at a doorpost, on a ledge he climbs: [0, 0, 0, 0, 0, 0, 0] 
FAIL WF4 planted: in a notch it does, 0 times
ok   WF5 a player does not come through a thin wall or a gate: aside [0.08583641052246, 0.23325824737549, 0.72206568717957, 0.1109790802002, 0.21584510803223, 0.72533392906189]
ok   WF5 planted: with nothing between he is on the ground behind: [13.8582248687744, 0.32365539669991, 0.74590909481049]
FAIL WF5 a townsman does not come through a thin wall or a gate: aside [0.08349514007568, 14.9768543243408, 0.71983242034912, 0.1109790802002, 14.9768657684326, 0.72533398866653]
ok   WF5 planted: with nothing between he is on the ground behind: [13.8582248687744, 14.9768476486206, 0.74601250886917]
test_work_free_notch: 8 FAILED
```

Still to come: test_work_free_notch (again)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_work_free_notch [--fixed-fps 60] | 03637194 | **FAIL** rc=1 | 86 | 3.1 | 0 | 0 | 2 |

**test_work_free_notch [--fixed-fps 60]** @ 03637194 (rc=1, 86 s)
```
FAIL-LIST a townsman, wait 0.50, again 0.00: out of 6 of 9, not out: ["0/2 (-0.11, -0.37, -0.71) floor 7 wall 1 hangs 0.27 way 0 v (0.0, -2.8, -0.1)", "1/2 (-0.2, 0.17, -0.71) floor 28 wall 1 hangs 0.68 way 0 v (0.0, 1.3, -0.1)", "2/2 (-0.27, 0.32, -0.71) floor 15 wall 1 hangs 0.68 way 0 v (0.0, 1.3, -0.1)"]
FAIL-LIST a townsman, wait 0.90, again 0.00: out of 6 of 9, not out: ["0/2 (-0.11, -0.04, -0.71) floor 9 wall 1 hangs 0.67 way 0 v (0.0, 1.3, -0.1)", "1/2 (-0.2, -0.17, -0.71) floor 24 wall 1 hangs 0.27 way 0 v (0.0, -2.8, -0.1)", "2/2 (0.0, -0.78, -0.71) floor 2 wall 1 hangs 0.62 way 0 v (0.0, -15.0, -2.5)"]
FAIL-LIST a townsman, wait 0.50, again 0.15: out of 6 of 9, not out: ["0/2 (-0.1, -0.38, -0.71) floor 18 wall 1 hangs 0.48 way 0 v (0.0, -2.8, -0.1)", "1/2 (-0.42, 0.01, -0.71) floor 17 wall 1 hangs 0.40 way 0 v (0.0, -2.3, 0.0)", "2/2 (-0.27, 0.32, -0.71) floor 15 wall 1 hangs 0.70 way 0 v (0.0, 1.3, -0.1)"]
FAIL-LIST a townsman, wait 0.90, again 0.15: out of 6 of 9, not out: ["0/2 (-0.09, -0.05, -0.71) floor 20 wall 1 hangs 0.23 way 0 v (0.0, 1.3, -0.1)", "1/2 (-0.21, -0.17, -0.71) floor 24 wall 1 hangs 0.87 way 0 v (0.0, -2.8, -0.1)", "2/2 (0.0, -0.78, -0.71) floor 2 wall 1 hangs 0.77 way 0 v (0.0, -15.0, -2.5)"]
FAIL WF1 a townsman gets out of 6 of 9 notches on his own way [8.89585113525391, 8.48994827270508, 0.72440147399902, 8.50235939025879, 8.48995399475098, 0.74391800165176, 8.49465560913086, 8.48994445800781, 0.76171791553497]
FAIL-LIST a townsman notch 0 way 2: (-0.11, -0.37, -0.71) floor 7 wall 1 hangs 0.27 way 0 v (0.0, -2.8, -0.1)
FAIL-LIST a townsman notch 1 way 2: (-0.2, 0.17, -0.71) floor 28 wall 1 hangs 0.68 way 0 v (0.0, 1.3, -0.1)
FAIL-LIST a townsman notch 2 way 2: (-0.27, 0.03, -0.71) floor 4 wall 1 hangs 0.25 way 0 v (0.0, -2.6, 0.0)
FAIL WF1 a player in the notch with a lip of 0.80: ways that bring him out (0 the open side) [1, 7], he rested at (14.00107, 40.42146, 0.0)
FAIL WF1 a player in the notch with a lip of 0.95: ways that bring him out (0 the open side) [1, 7], he rested at (27.99891, 40.4212, 0.0)
FAIL WF1 planted: without it he is held there, ways out [0, 1, 7]
FAIL WF1 planted: without it he is held there, ways out [0, 1, 2, 3, 5, 6, 7]
FAIL WF4 a player: it comes over him so often at a wall, in a corner, before a gap, on a rim, on a beam, at a doorpost, on a ledge he climbs: [1, 1, 2, 0, 0, 0, 0] ["(-0.11, 0.43, 0.0) floor 46 wall 1 hangs 0.98 way 0 v (-0.1, 2.1, 0.0)", "(-0.11, 0.44, -0.11) floor 44 wall 1 hangs 0.38 way 0 v (-0.2, 2.1, 0.0)", "(0.4, 0.07, 0.16) floor 44 wall 1 hangs 0.00 way 1 v (0.0, 0.0, 0.0)", "(0.0, 0.43, 0.0) floor 50 wall 0 hangs 0.50 way 0 v (0.0, -2.0, 0.0)", "(0.0, 0.44, 0.0) floor 50 wall 0 hangs 0.50 way 0 v (0.0, -2.0, 0.0)", "(-10.25, 0.44, 4.82) floor 50 wall 0 hangs 0.00 way 0 v (-1.8, -2.0, 1.8)", "(0.0, 0.44, -11.42) floor 74 wall 0 hangs 0.00 way 0 v (0.0, 2.1, -2.5)", "(0.06, -0.45, -0.21) floor 16 wall 0 hangs 0.52 way 0 v (0.9, 2.8, 0.0)"]
FAIL WF4 planted: in a notch it does, 0 times
FAIL WF5 a townsman does not come through a thin wall or a gate: aside [0.08349514007568, 14.9768543243408, 0.71983242034912, 0.1109790802002, 14.9768657684326, 0.72533398866653]
test_work_free_notch: 8 FAILED
```
