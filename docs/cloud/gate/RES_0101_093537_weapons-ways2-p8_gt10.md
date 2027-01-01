# Result 0101_093537_weapons-ways2-p8_gt10 (part, 3 to come, by GT10)
- branch: claude/prod-weapons-p8 @ b4de8798; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 suites green, 0 red at the first run, 3 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 1

probe_ and table_ rows are measurements: their lines are the answer, rc is no verdict.
**Taken by GT10, 09:39 UTC: probe_lens_way0, probe_lens_way2, probe_lens_way8, probe_lens_way63.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| probe_lens_way0 | b4de8798 | pass | 337 | 5.3 | 0 |

probe_lens_way0 @ b4de8798, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
cottage: 401 places to stand, far (15, 0, -2), tight (-6, 0, -12) (1.65), up (-4, 2, -8), down <null>
LENS cottage: 475 ticks, ROOM 99 %, OUT 0 %, between 1.5 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 0.4 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 0 cottage :: of 475 ticks: own eyes 0, blind 0, bare 2, wall 0, cut 0, changes 0, forward 0.0 off
LENS cottage: 798 ticks, ROOM 88 %, OUT 0 %, between 12.0 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 2.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 0 cottage :: of 798 ticks: own eyes 0, blind 0, bare 18, wall 0, cut 0, changes 0, forward 0.0 off
LENS cottage: 1315 ticks, ROOM 93 %, OUT 0 %, between 7.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 1.4 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 0 cottage :: of 1315 ticks: own eyes 0, blind 0, bare 18, wall 0, cut 0, changes 0, forward 0.0 off
region settlement hamlet_1 "Gwynostead" at (-300, -580): timber, street round timber_yard, 9 buildings, fjordfolk, birch_hills
region settlement hamlet_2 "Evunric" at (120, 460): stone, green round shrine_close, 28 buildings, hearthfolk, temperate_meadow
region settlement hamlet_3 "Feniwyn" at (220, -640): cloth, scatter round fold, 7 buildings, fenfolk, highland_moor
home: 130 places to stand, far (-9, 0, 4), tight (-6, 0, 0) (1.43), up (-3, 2, 8), down <null>
LENS cottage: 1315 ticks, ROOM 93 %, OUT 0 %, between 7.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 1.4 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 313 ticks, ROOM 73 %, OUT 0 %, between 26.8 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.14 m, nearer than 0.8 m 2.9 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 0 cottage :: of 1315 ticks: own eyes 0, blind 0, bare 18, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 0 home :: of 313 ticks: own eyes 0, blind 0, bare 9, wall 0, cut 0, changes 0, forward 0.0 off
LENS cottage: 1315 ticks, ROOM 93 %, OUT 0 %, between 7.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 1.4 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 536 ticks, ROOM 76 %, OUT 0 %, between 23.5 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 5.6 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 0 cottage :: of 1315 ticks: own eyes 0, blind 0, bare 18, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 0 home :: of 536 ticks: own eyes 0, blind 0, bare 30, wall 0, cut 0, changes 0, forward 0.0 off
LENS cottage: 1315 ticks, ROOM 93 %, OUT 0 %, between 7.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 1.4 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 943 ticks, ROOM 86 %, OUT 0 %, between 13.8 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 4.7 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 0 cottage :: of 1315 ticks: own eyes 0, blind 0, bare 18, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 0 home :: of 943 ticks: own eyes 0, blind 0, bare 44, wall 0, cut 0, changes 0, forward 0.0 off
home by hand: at the hearth
home by hand: at the herbs
home by hand: at the table
home by hand: at the tools
home by hand: at the shrine
home by hand: at the dresser
home by hand: at the shelf
home by hand: at the barrel
home by hand: at the toys
LENS cottage: 1315 ticks, ROOM 93 %, OUT 0 %, between 7.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 1.4 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 943 ticks, ROOM 86 %, OUT 0 %, between 13.8 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 4.7 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3086 ticks, ROOM 93 %, OUT 0 %, between 7.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.08 m, nearer than 0.8 m 1.6 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 0 cottage :: of 1315 ticks: own eyes 0, blind 0, bare 18, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 0 home :: of 943 ticks: own eyes 0, blind 0, bare 44, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 0 home by hand :: of 3086 ticks: own eyes 0, blind 0, bare 49, wall 0, cut 1, changes 0, forward 0.0 off
LENS cottage: 1315 ticks, ROOM 93 %, OUT 0 %, between 7.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 1.4 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 943 ticks, ROOM 86 %, OUT 0 %, between 13.8 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 4.7 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3086 ticks, ROOM 93 %, OUT 0 %, between 7.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.08 m, nearer than 0.8 m 1.6 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 0 cottage :: of 1315 ticks: own eyes 0, blind 0, bare 18, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 0 home :: of 943 ticks: own eyes 0, blind 0, bare 44, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 0 home by hand :: of 3086 ticks: own eyes 0, blind 0, bare 49, wall 0, cut 1, changes 0, forward 0.0 off
flagon: 1286 places to stand, far (15, 0, -7), tight (-15, 0, -10) (1.49), up (10, 2, 1), down <null>
LENS cottage: 1315 ticks, ROOM 93 %, OUT 0 %, between 7.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 1.4 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 943 ticks, ROOM 86 %, OUT 0 %, between 13.8 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 4.7 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3086 ticks, ROOM 93 %, OUT 0 %, between 7.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.08 m, nearer than 0.8 m 1.6 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS flagon: 552 ticks, ROOM 100 %, OUT 0 %, between 0.0 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 2.16 m, nearer than 0.8 m 0.0 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 0 cottage :: of 1315 ticks: own eyes 0, blind 0, bare 18, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 0 home :: of 943 ticks: own eyes 0, blind 0, bare 44, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 0 home by hand :: of 3086 ticks: own eyes 0, blind 0, bare 49, wall 0, cut 1, changes 0, forward 0.0 off
  [FAIL] WAY 0 flagon :: of 552 ticks: own eyes 0, blind 0, bare 0, wall 0, cut 0, changes 0, forward 0.0 off
LENS cottage: 1315 ticks, ROOM 93 %, OUT 0 %, between 7.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 1.4 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 943 ticks, ROOM 86 %, OUT 0 %, between 13.8 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 4.7 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3086 ticks, ROOM 93 %, OUT 0 %, between 7.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.08 m, nearer than 0.8 m 1.6 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS flagon: 988 ticks, ROOM 97 %, OUT 0 %, between 3.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 1.56 m, nearer than 0.8 m 0.0 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 0 cottage :: of 1315 ticks: own eyes 0, blind 0, bare 18, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 0 home :: of 943 ticks: own eyes 0, blind 0, bare 44, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 0 home by hand :: of 3086 ticks: own eyes 0, blind 0, bare 49, wall 0, cut 1, changes 0, forward 0.0 off
  [FAIL] WAY 0 flagon :: of 988 ticks: own eyes 0, blind 0, bare 0, wall 0, cut 0, changes 0, forward 0.0 off
LENS cottage: 1315 ticks, ROOM 93 %, OUT 0 %, between 7.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 1.4 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 943 ticks, ROOM 86 %, OUT 0 %, between 13.8 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 4.7 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3086 ticks, ROOM 93 %, OUT 0 %, between 7.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.08 m, nearer than 0.8 m 1.6 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS flagon: 1887 ticks, ROOM 98 %, OUT 0 %, between 2.2 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 1.56 m, nearer than 0.8 m 0.0 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 0 cottage :: of 1315 ticks: own eyes 0, blind 0, bare 18, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 0 home :: of 943 ticks: own eyes 0, blind 0, bare 44, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 0 home by hand :: of 3086 ticks: own eyes 0, blind 0, bare 49, wall 0, cut 1, changes 0, forward 0.0 off
  [FAIL] WAY 0 flagon :: of 1887 ticks: own eyes 0, blind 0, bare 0, wall 0, cut 0, changes 0, forward 0.0 off
delve: 5000 places to stand, far (-114, 0, -10), tight (-114, 0, -10) (1.32), up <null>, down <null>
LENS cottage: 1315 ticks, ROOM 93 %, OUT 0 %, between 7.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 1.4 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 943 ticks, ROOM 86 %, OUT 0 %, between 13.8 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 4.7 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3086 ticks, ROOM 93 %, OUT 0 %, between 7.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.08 m, nearer than 0.8 m 1.6 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS flagon: 1887 ticks, ROOM 98 %, OUT 0 %, between 2.2 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 1.56 m, nearer than 0.8 m 0.0 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS delve: 1272 ticks, ROOM 88 %, OUT 5 %, between 7.2 %, cut above the hips 0.2 %, 2 changes; nearest wall before the lens 1.12 m, nearer than 0.8 m 0.0 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.2 degrees beside the middle
  [FAIL] WAY 0 cottage :: of 1315 ticks: own eyes 0, blind 0, bare 18, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 0 home :: of 943 ticks: own eyes 0, blind 0, bare 44, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 0 home by hand :: of 3086 ticks: own eyes 0, blind 0, bare 49, wall 0, cut 1, changes 0, forward 0.0 off
  [FAIL] WAY 0 flagon :: of 1887 ticks: own eyes 0, blind 0, bare 0, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 0 delve :: of 1272 ticks: own eyes 58, blind 0, bare 0, wall 0, cut 2, changes 2, forward 0.2 off
LENS cottage: 1315 ticks, ROOM 93 %, OUT 0 %, between 7.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 1.4 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 943 ticks, ROOM 86 %, OUT 0 %, between 13.8 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 4.7 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3086 ticks, ROOM 93 %, OUT 0 %, between 7.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.08 m, nearer than 0.8 m 1.6 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS flagon: 1887 ticks, ROOM 98 %, OUT 0 %, between 2.2 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 1.56 m, nearer than 0.8 m 0.0 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS delve: 3446 ticks, ROOM 92 %, OUT 4 %, between 4.5 %, cut above the hips 0.1 %, 4 changes; nearest wall before the lens 1.12 m, nearer than 0.8 m 0.0 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.2 degrees beside the middle
  [FAIL] WAY 0 cottage :: of 1315 ticks: own eyes 0, blind 0, bare 18, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 0 home :: of 943 ticks: own eyes 0, blind 0, bare 44, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 0 home by hand :: of 3086 ticks: own eyes 0, blind 0, bare 49, wall 0, cut 1, changes 0, forward 0.0 off
  [FAIL] WAY 0 flagon :: of 1887 ticks: own eyes 0, blind 0, bare 0, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 0 delve :: of 3446 ticks: own eyes 125, blind 0, bare 0, wall 0, cut 2, changes 4, forward 0.2 off
LENS cottage: 1315 ticks, ROOM 93 %, OUT 0 %, between 7.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 1.4 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 943 ticks, ROOM 86 %, OUT 0 %, between 13.8 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 4.7 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3086 ticks, ROOM 93 %, OUT 0 %, between 7.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.08 m, nearer than 0.8 m 1.6 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS flagon: 1887 ticks, ROOM 98 %, OUT 0 %, between 2.2 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 1.56 m, nearer than 0.8 m 0.0 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS delve: 3446 ticks, ROOM 92 %, OUT 4 %, between 4.5 %, cut above the hips 0.1 %, 4 changes; nearest wall before the lens 1.12 m, nearer than 0.8 m 0.0 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.2 degrees beside the middle
  [FAIL] WAY 0 cottage :: of 1315 ticks: own eyes 0, blind 0, bare 18, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 0 home :: of 943 ticks: own eyes 0, blind 0, bare 44, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 0 home by hand :: of 3086 ticks: own eyes 0, blind 0, bare 49, wall 0, cut 1, changes 0, forward 0.0 off
  [FAIL] WAY 0 flagon :: of 1887 ticks: own eyes 0, blind 0, bare 0, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 0 delve :: of 3446 ticks: own eyes 125, blind 0, bare 0, wall 0, cut 2, changes 4, forward 0.2 off
  [PASS] RP0 :: the Flagon is the hall a new player gets
  [PASS] RP1 :: cottage: cut above the hips in 0 of 1315 ticks 
  [PASS] RP2 :: cottage: 0 changes, his own eyes 0 % 
  [PASS] RP3 :: cottage: a wall nearer than 0.8 m in 1 % 
  [PASS] RP6 :: cottage: his own eyes 0 %, and a wall all the picture in 0 ticks 
  [PASS] RP7 :: cottage: forward goes 0.0 degrees beside the middle of the picture 
  [PASS] RP4 :: cottage: in or behind a wall in 0 ticks  
  [PASS] RP5 :: cottage: somebody half gone in 0 ticks, more than one gone in 0 (people by: 0) 
  [PASS] RP1 :: home: cut above the hips in 0 of 943 ticks 
  [PASS] RP2 :: home: 0 changes, his own eyes 0 % 
  [PASS] RP3 :: home: a wall nearer than 0.8 m in 5 % 
  [PASS] RP6 :: home: his own eyes 0 %, and a wall all the picture in 0 ticks 
  [PASS] RP7 :: home: forward goes 0.0 degrees beside the middle of the picture 
  [PASS] RP4 :: home: in or behind a wall in 0 ticks  
  [PASS] RP5 :: home: somebody half gone in 0 ticks, more than one gone in 0 (people by: 0) 
  [PASS] RP1 :: home by hand: cut above the hips in 1 of 3086 ticks 
  [PASS] RP2 :: home by hand: 0 changes, his own eyes 0 % 
  [PASS] RP3 :: home by hand: a wall nearer than 0.8 m in 2 % 
  [PASS] RP6 :: home by hand: his own eyes 0 %, and a wall all the picture in 0 ticks 
  [PASS] RP7 :: home by hand: forward goes 0.0 degrees beside the middle of the picture 
  [PASS] RP4 :: home by hand: in or behind a wall in 0 ticks  
  [PASS] RP5 :: home by hand: somebody half gone in 0 ticks, more than one gone in 0 (people by: 0) 
  [PASS] RP1 :: flagon: cut above the hips in 0 of 1887 ticks 
  [PASS] RP2 :: flagon: 0 changes, his own eyes 0 % 
  [PASS] RP3 :: flagon: a wall nearer than 0.8 m in 0 % 
  [PASS] RP6 :: flagon: his own eyes 0 %, and a wall all the picture in 0 ticks 
  [PASS] RP7 :: flagon: forward goes 0.0 degrees beside the middle of the picture 
  [PASS] RP4 :: flagon: in or behind a wall in 0 ticks  
  [PASS] RP5 :: flagon: somebody half gone in 0 ticks, more than one gone in 0 (people by: 1) 
  [PASS] RP1 :: delve: cut above the hips in 2 of 3446 ticks 
  [PASS] RP2 :: delve: 4 changes, his own eyes 4 % 
  [PASS] RP3 :: delve: a wall nearer than 0.8 m in 0 % 
  [PASS] RP6 :: delve: his own eyes 4 %, and a wall all the picture in 0 ticks 
  [PASS] RP7 :: delve: forward goes 0.2 degrees beside the middle of the picture 
  [PASS] RP4 :: delve: in or behind a wall in 0 ticks  
  [PASS] RP5 :: delve: somebody half gone in 0 ticks, more than one gone in 0 (people by: 0) 
ROOM LENS PLACES: 0 failed
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```
