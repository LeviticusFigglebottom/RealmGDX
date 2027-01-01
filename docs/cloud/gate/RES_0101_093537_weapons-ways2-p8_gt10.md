# Result 0101_093537_weapons-ways2-p8_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-weapons-p8 @ b4de8798; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 suites green, 3 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 4

probe_ and table_ rows are measurements: their lines are the answer, rc is no verdict.
**Taken by GT10, 09:39 UTC: probe_lens_way0, probe_lens_way2, probe_lens_way8, probe_lens_way63.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| probe_lens_way0 | b4de8798 | pass | 337 | 5.3 | 0 |
| probe_lens_way2 | b4de8798 | **FAIL** rc=2 | 341 | 5.3 | 0 |
| probe_lens_way8 | b4de8798 | **FAIL** rc=2 | 291 | 5.2 | 0 |
| probe_lens_way63 | b4de8798 | **FAIL** rc=2 | 297 | 5.2 | 0 |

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

**probe_lens_way2** @ b4de8798 (rc=2, 341 s)
```
  [FAIL] WAY 2 cottage :: of 474 ticks: own eyes 0, blind 0, bare 1, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 cottage :: of 797 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 cottage :: of 1314 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 cottage :: of 1314 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 home :: of 291 ticks: own eyes 0, blind 0, bare 11, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 cottage :: of 1314 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 home :: of 509 ticks: own eyes 45, blind 0, bare 19, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 2 cottage :: of 1314 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 home :: of 908 ticks: own eyes 45, blind 0, bare 19, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 2 cottage :: of 1314 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 home :: of 908 ticks: own eyes 45, blind 0, bare 19, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 2 home by hand :: of 3075 ticks: own eyes 154, blind 7, bare 4, wall 0, cut 1, changes 3, forward 0.0 off
  [FAIL] WAY 2 cottage :: of 1314 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 home :: of 908 ticks: own eyes 45, blind 0, bare 19, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 2 home by hand :: of 3075 ticks: own eyes 154, blind 7, bare 4, wall 0, cut 1, changes 3, forward 0.0 off
  [FAIL] WAY 2 cottage :: of 1314 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 home :: of 908 ticks: own eyes 45, blind 0, bare 19, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 2 home by hand :: of 3075 ticks: own eyes 154, blind 7, bare 4, wall 0, cut 1, changes 3, forward 0.0 off
  [FAIL] WAY 2 flagon :: of 555 ticks: own eyes 0, blind 0, bare 0, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 cottage :: of 1314 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 home :: of 908 ticks: own eyes 45, blind 0, bare 19, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 2 home by hand :: of 3075 ticks: own eyes 154, blind 7, bare 4, wall 0, cut 1, changes 3, forward 0.0 off
  [FAIL] WAY 2 flagon :: of 983 ticks: own eyes 0, blind 0, bare 2, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 cottage :: of 1314 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 home :: of 908 ticks: own eyes 45, blind 0, bare 19, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 2 home by hand :: of 3075 ticks: own eyes 154, blind 7, bare 4, wall 0, cut 1, changes 3, forward 0.0 off
  [FAIL] WAY 2 flagon :: of 1880 ticks: own eyes 0, blind 0, bare 2, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 cottage :: of 1314 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 home :: of 908 ticks: own eyes 45, blind 0, bare 19, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 2 home by hand :: of 3075 ticks: own eyes 154, blind 7, bare 4, wall 0, cut 1, changes 3, forward 0.0 off
  [FAIL] WAY 2 flagon :: of 1880 ticks: own eyes 0, blind 0, bare 2, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 delve :: of 1286 ticks: own eyes 0, blind 0, bare 0, wall 0, cut 3, changes 0, forward 0.1 off
  [FAIL] WAY 2 cottage :: of 1314 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 home :: of 908 ticks: own eyes 45, blind 0, bare 19, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 2 home by hand :: of 3075 ticks: own eyes 154, blind 7, bare 4, wall 0, cut 1, changes 3, forward 0.0 off
  [FAIL] WAY 2 flagon :: of 1880 ticks: own eyes 0, blind 0, bare 2, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 delve :: of 3821 ticks: own eyes 141, blind 0, bare 0, wall 0, cut 13, changes 8, forward 0.5 off
  [FAIL] WAY 2 cottage :: of 1314 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 home :: of 908 ticks: own eyes 45, blind 0, bare 19, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 2 home by hand :: of 3075 ticks: own eyes 154, blind 7, bare 4, wall 0, cut 1, changes 3, forward 0.0 off
```

probe_lens_way2 @ b4de8798, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
cottage: 401 places to stand, far (15, 0, -2), tight (-6, 0, -12) (1.65), up (-4, 2, -8), down <null>
LENS cottage: 474 ticks, ROOM 98 %, OUT 0 %, between 1.7 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 0.2 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 2 cottage :: of 474 ticks: own eyes 0, blind 0, bare 1, wall 0, cut 0, changes 0, forward 0.0 off
LENS cottage: 797 ticks, ROOM 88 %, OUT 0 %, between 11.9 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.01 m, nearer than 0.8 m 2.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 2 cottage :: of 797 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
LENS cottage: 1314 ticks, ROOM 93 %, OUT 0 %, between 7.2 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.01 m, nearer than 0.8 m 1.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 2 cottage :: of 1314 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
region settlement hamlet_1 "Gwynostead" at (-300, -580): timber, street round timber_yard, 9 buildings, fjordfolk, birch_hills
region settlement hamlet_2 "Evunric" at (120, 460): stone, green round shrine_close, 28 buildings, hearthfolk, temperate_meadow
region settlement hamlet_3 "Feniwyn" at (220, -640): cloth, scatter round fold, 7 buildings, fenfolk, highland_moor
home: 130 places to stand, far (-9, 0, 4), tight (-6, 0, 0) (1.43), up (-3, 2, 8), down <null>
LENS cottage: 1314 ticks, ROOM 93 %, OUT 0 %, between 7.2 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.01 m, nearer than 0.8 m 1.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 291 ticks, ROOM 79 %, OUT 0 %, between 20.6 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.05 m, nearer than 0.8 m 3.8 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 2 cottage :: of 1314 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 home :: of 291 ticks: own eyes 0, blind 0, bare 11, wall 0, cut 0, changes 0, forward 0.0 off
LENS cottage: 1314 ticks, ROOM 93 %, OUT 0 %, between 7.2 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.01 m, nearer than 0.8 m 1.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 509 ticks, ROOM 72 %, OUT 9 %, between 19.1 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.05 m, nearer than 0.8 m 3.7 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 2 cottage :: of 1314 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 home :: of 509 ticks: own eyes 45, blind 0, bare 19, wall 0, cut 0, changes 2, forward 0.0 off
LENS cottage: 1314 ticks, ROOM 93 %, OUT 0 %, between 7.2 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.01 m, nearer than 0.8 m 1.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 908 ticks, ROOM 84 %, OUT 5 %, between 10.8 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.05 m, nearer than 0.8 m 2.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 2 cottage :: of 1314 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 home :: of 908 ticks: own eyes 45, blind 0, bare 19, wall 0, cut 0, changes 2, forward 0.0 off
home by hand: at the hearth
home by hand: at the herbs
home by hand: at the table
home by hand: at the tools
home by hand: at the shrine
home by hand: at the dresser
home by hand: at the shelf
home by hand: at the barrel
home by hand: at the toys
LENS cottage: 1314 ticks, ROOM 93 %, OUT 0 %, between 7.2 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.01 m, nearer than 0.8 m 1.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 908 ticks, ROOM 84 %, OUT 5 %, between 10.8 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.05 m, nearer than 0.8 m 2.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3075 ticks, ROOM 88 %, OUT 5 %, between 6.6 %, cut above the hips 0.0 %, 3 changes; nearest wall before the lens 0.36 m, nearer than 0.8 m 0.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 7 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 2 cottage :: of 1314 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 home :: of 908 ticks: own eyes 45, blind 0, bare 19, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 2 home by hand :: of 3075 ticks: own eyes 154, blind 7, bare 4, wall 0, cut 1, changes 3, forward 0.0 off
LENS cottage: 1314 ticks, ROOM 93 %, OUT 0 %, between 7.2 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.01 m, nearer than 0.8 m 1.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 908 ticks, ROOM 84 %, OUT 5 %, between 10.8 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.05 m, nearer than 0.8 m 2.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3075 ticks, ROOM 88 %, OUT 5 %, between 6.6 %, cut above the hips 0.0 %, 3 changes; nearest wall before the lens 0.36 m, nearer than 0.8 m 0.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 7 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 2 cottage :: of 1314 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 home :: of 908 ticks: own eyes 45, blind 0, bare 19, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 2 home by hand :: of 3075 ticks: own eyes 154, blind 7, bare 4, wall 0, cut 1, changes 3, forward 0.0 off
flagon: 1286 places to stand, far (15, 0, -7), tight (-15, 0, -10) (1.49), up (10, 2, 1), down <null>
LENS cottage: 1314 ticks, ROOM 93 %, OUT 0 %, between 7.2 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.01 m, nearer than 0.8 m 1.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 908 ticks, ROOM 84 %, OUT 5 %, between 10.8 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.05 m, nearer than 0.8 m 2.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3075 ticks, ROOM 88 %, OUT 5 %, between 6.6 %, cut above the hips 0.0 %, 3 changes; nearest wall before the lens 0.36 m, nearer than 0.8 m 0.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 7 ticks; "forward" at most 0.0 degrees beside the middle
LENS flagon: 555 ticks, ROOM 100 %, OUT 0 %, between 0.0 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 2.14 m, nearer than 0.8 m 0.0 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 2 cottage :: of 1314 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 home :: of 908 ticks: own eyes 45, blind 0, bare 19, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 2 home by hand :: of 3075 ticks: own eyes 154, blind 7, bare 4, wall 0, cut 1, changes 3, forward 0.0 off
  [FAIL] WAY 2 flagon :: of 555 ticks: own eyes 0, blind 0, bare 0, wall 0, cut 0, changes 0, forward 0.0 off
LENS cottage: 1314 ticks, ROOM 93 %, OUT 0 %, between 7.2 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.01 m, nearer than 0.8 m 1.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 908 ticks, ROOM 84 %, OUT 5 %, between 10.8 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.05 m, nearer than 0.8 m 2.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3075 ticks, ROOM 88 %, OUT 5 %, between 6.6 %, cut above the hips 0.0 %, 3 changes; nearest wall before the lens 0.36 m, nearer than 0.8 m 0.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 7 ticks; "forward" at most 0.0 degrees beside the middle
LENS flagon: 983 ticks, ROOM 98 %, OUT 0 %, between 1.8 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.10 m, nearer than 0.8 m 0.2 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 2 cottage :: of 1314 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 home :: of 908 ticks: own eyes 45, blind 0, bare 19, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 2 home by hand :: of 3075 ticks: own eyes 154, blind 7, bare 4, wall 0, cut 1, changes 3, forward 0.0 off
  [FAIL] WAY 2 flagon :: of 983 ticks: own eyes 0, blind 0, bare 2, wall 0, cut 0, changes 0, forward 0.0 off
LENS cottage: 1314 ticks, ROOM 93 %, OUT 0 %, between 7.2 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.01 m, nearer than 0.8 m 1.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 908 ticks, ROOM 84 %, OUT 5 %, between 10.8 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.05 m, nearer than 0.8 m 2.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3075 ticks, ROOM 88 %, OUT 5 %, between 6.6 %, cut above the hips 0.0 %, 3 changes; nearest wall before the lens 0.36 m, nearer than 0.8 m 0.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 7 ticks; "forward" at most 0.0 degrees beside the middle
LENS flagon: 1880 ticks, ROOM 99 %, OUT 0 %, between 1.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.10 m, nearer than 0.8 m 0.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 2 cottage :: of 1314 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 home :: of 908 ticks: own eyes 45, blind 0, bare 19, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 2 home by hand :: of 3075 ticks: own eyes 154, blind 7, bare 4, wall 0, cut 1, changes 3, forward 0.0 off
  [FAIL] WAY 2 flagon :: of 1880 ticks: own eyes 0, blind 0, bare 2, wall 0, cut 0, changes 0, forward 0.0 off
delve: 5000 places to stand, far (-114, 0, -10), tight (-114, 0, -10) (1.32), up <null>, down <null>
LENS cottage: 1314 ticks, ROOM 93 %, OUT 0 %, between 7.2 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.01 m, nearer than 0.8 m 1.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 908 ticks, ROOM 84 %, OUT 5 %, between 10.8 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.05 m, nearer than 0.8 m 2.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3075 ticks, ROOM 88 %, OUT 5 %, between 6.6 %, cut above the hips 0.0 %, 3 changes; nearest wall before the lens 0.36 m, nearer than 0.8 m 0.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 7 ticks; "forward" at most 0.0 degrees beside the middle
LENS flagon: 1880 ticks, ROOM 99 %, OUT 0 %, between 1.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.10 m, nearer than 0.8 m 0.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS delve: 1286 ticks, ROOM 94 %, OUT 0 %, between 5.7 %, cut above the hips 0.2 %, 0 changes; nearest wall before the lens 0.82 m, nearer than 0.8 m 0.0 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.1 degrees beside the middle
  [FAIL] WAY 2 cottage :: of 1314 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 home :: of 908 ticks: own eyes 45, blind 0, bare 19, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 2 home by hand :: of 3075 ticks: own eyes 154, blind 7, bare 4, wall 0, cut 1, changes 3, forward 0.0 off
  [FAIL] WAY 2 flagon :: of 1880 ticks: own eyes 0, blind 0, bare 2, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 delve :: of 1286 ticks: own eyes 0, blind 0, bare 0, wall 0, cut 3, changes 0, forward 0.1 off
LENS cottage: 1314 ticks, ROOM 93 %, OUT 0 %, between 7.2 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.01 m, nearer than 0.8 m 1.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 908 ticks, ROOM 84 %, OUT 5 %, between 10.8 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.05 m, nearer than 0.8 m 2.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3075 ticks, ROOM 88 %, OUT 5 %, between 6.6 %, cut above the hips 0.0 %, 3 changes; nearest wall before the lens 0.36 m, nearer than 0.8 m 0.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 7 ticks; "forward" at most 0.0 degrees beside the middle
LENS flagon: 1880 ticks, ROOM 99 %, OUT 0 %, between 1.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.10 m, nearer than 0.8 m 0.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS delve: 3821 ticks, ROOM 91 %, OUT 4 %, between 5.4 %, cut above the hips 0.3 %, 8 changes; nearest wall before the lens 0.82 m, nearer than 0.8 m 0.0 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.5 degrees beside the middle
  [FAIL] WAY 2 cottage :: of 1314 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 home :: of 908 ticks: own eyes 45, blind 0, bare 19, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 2 home by hand :: of 3075 ticks: own eyes 154, blind 7, bare 4, wall 0, cut 1, changes 3, forward 0.0 off
  [FAIL] WAY 2 flagon :: of 1880 ticks: own eyes 0, blind 0, bare 2, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 delve :: of 3821 ticks: own eyes 141, blind 0, bare 0, wall 0, cut 13, changes 8, forward 0.5 off
LENS cottage: 1314 ticks, ROOM 93 %, OUT 0 %, between 7.2 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.01 m, nearer than 0.8 m 1.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 908 ticks, ROOM 84 %, OUT 5 %, between 10.8 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.05 m, nearer than 0.8 m 2.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3075 ticks, ROOM 88 %, OUT 5 %, between 6.6 %, cut above the hips 0.0 %, 3 changes; nearest wall before the lens 0.36 m, nearer than 0.8 m 0.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 7 ticks; "forward" at most 0.0 degrees beside the middle
LENS flagon: 1880 ticks, ROOM 99 %, OUT 0 %, between 1.3 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.10 m, nearer than 0.8 m 0.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS delve: 3821 ticks, ROOM 91 %, OUT 4 %, between 5.4 %, cut above the hips 0.3 %, 8 changes; nearest wall before the lens 0.82 m, nearer than 0.8 m 0.0 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.5 degrees beside the middle
  [FAIL] WAY 2 cottage :: of 1314 ticks: own eyes 0, blind 0, bare 17, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 home :: of 908 ticks: own eyes 45, blind 0, bare 19, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 2 home by hand :: of 3075 ticks: own eyes 154, blind 7, bare 4, wall 0, cut 1, changes 3, forward 0.0 off
  [FAIL] WAY 2 flagon :: of 1880 ticks: own eyes 0, blind 0, bare 2, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 2 delve :: of 3821 ticks: own eyes 141, blind 0, bare 0, wall 0, cut 13, changes 8, forward 0.5 off
  [PASS] RP0 :: the Flagon is the hall a new player gets
  [PASS] RP1 :: cottage: cut above the hips in 0 of 1314 ticks 
  [PASS] RP2 :: cottage: 0 changes, his own eyes 0 % 
  [PASS] RP3 :: cottage: a wall nearer than 0.8 m in 1 % 
  [PASS] RP6 :: cottage: his own eyes 0 %, and a wall all the picture in 0 ticks 
  [PASS] RP7 :: cottage: forward goes 0.0 degrees beside the middle of the picture 
  [PASS] RP4 :: cottage: in or behind a wall in 0 ticks  
  [PASS] RP5 :: cottage: somebody half gone in 0 ticks, more than one gone in 0 (people by: 0) 
  [PASS] RP1 :: home: cut above the hips in 0 of 908 ticks 
  [PASS] RP2 :: home: 2 changes, his own eyes 5 % 
  [PASS] RP3 :: home: a wall nearer than 0.8 m in 2 % 
  [PASS] RP6 :: home: his own eyes 5 %, and a wall all the picture in 0 ticks 
  [PASS] RP7 :: home: forward goes 0.0 degrees beside the middle of the picture 
  [PASS] RP4 :: home: in or behind a wall in 0 ticks  
  [PASS] RP5 :: home: somebody half gone in 0 ticks, more than one gone in 0 (people by: 0) 
  [PASS] RP1 :: home by hand: cut above the hips in 1 of 3075 ticks 
  [PASS] RP2 :: home by hand: 3 changes, his own eyes 5 % 
  [PASS] RP3 :: home by hand: a wall nearer than 0.8 m in 0 % 
  [FAIL] RP6 :: home by hand: his own eyes 5 %, and a wall all the picture in 7 ticks 1247 out at 0.4/0.0/-0.8 yaw 109 R arm 0.36 of 1.15 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +18, belt 0.95 of 0.96 up, lens 1.50 up, 0.16 off | 2986 out at -1.1/0.0/-0.0 yaw -164 R arm 0.60 of 0.66 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +18, belt 0.97 of 0.97 up, lens 1.52 up, 0.18 off
  [PASS] RP7 :: home by hand: forward goes 0.0 degrees beside the middle of the picture 
  [PASS] RP4 :: home by hand: in or behind a wall in 0 ticks  
  [PASS] RP5 :: home by hand: somebody half gone in 0 ticks, more than one gone in 0 (people by: 0) 
  [PASS] RP1 :: flagon: cut above the hips in 0 of 1880 ticks 
  [PASS] RP2 :: flagon: 0 changes, his own eyes 0 % 
  [PASS] RP3 :: flagon: a wall nearer than 0.8 m in 0 % 
  [PASS] RP6 :: flagon: his own eyes 0 %, and a wall all the picture in 0 ticks 
  [PASS] RP7 :: flagon: forward goes 0.0 degrees beside the middle of the picture 
  [PASS] RP4 :: flagon: in or behind a wall in 0 ticks  
  [PASS] RP5 :: flagon: somebody half gone in 0 ticks, more than one gone in 0 (people by: 1) 
  [PASS] RP1 :: delve: cut above the hips in 13 of 3821 ticks 
  [FAIL] RP2 :: delve: 8 changes, his own eyes 4 % 1341 out at -33.0/0.0/-3.3 yaw 277 O arm 0.94 of 1.17 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.16 of -0.15, fov 62 of +18, belt 0.88 of 0.90 up, lens 1.43 up, 0.08 off | 1406 out at -32.4/0.0/-2.1 yaw 189 O arm 1.84 of 1.17 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +18, belt 0.88 of 0.90 up, lens 1.40 up, 0.16 off | 1519 out at -31.5/0.0/-0.1 yaw 258 O arm 1.03 of 1.17 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +18, belt 0.90 of 0.90 up, lens 1.45 up, 0.14 off | 3709 out at -34.2/0.0/-3.1 yaw 274 O arm 0.13 of 1.03 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +17, belt 0.93 of 0.93 up, lens 1.48 up, 0.17 off
  [PASS] RP3 :: delve: a wall nearer than 0.8 m in 0 % 
  [PASS] RP6 :: delve: his own eyes 4 %, and a wall all the picture in 0 ticks 
  [PASS] RP7 :: delve: forward goes 0.5 degrees beside the middle of the picture 
  [PASS] RP4 :: delve: in or behind a wall in 0 ticks  
  [PASS] RP5 :: delve: somebody half gone in 0 ticks, more than one gone in 0 (people by: 0) 
ROOM LENS PLACES: 2 failed
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**probe_lens_way8** @ b4de8798 (rc=2, 291 s)
```
  [FAIL] WAY 8 cottage :: of 475 ticks: own eyes 0, blind 0, bare 1, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 8 cottage :: of 798 ticks: own eyes 50, blind 0, bare 7, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 cottage :: of 1328 ticks: own eyes 50, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 cottage :: of 1328 ticks: own eyes 50, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home :: of 280 ticks: own eyes 0, blind 0, bare 8, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 8 cottage :: of 1328 ticks: own eyes 50, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home :: of 507 ticks: own eyes 130, blind 5, bare 13, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 cottage :: of 1328 ticks: own eyes 50, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home :: of 918 ticks: own eyes 130, blind 5, bare 15, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 cottage :: of 1328 ticks: own eyes 50, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home :: of 918 ticks: own eyes 130, blind 5, bare 15, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home by hand :: of 3027 ticks: own eyes 69, blind 0, bare 26, wall 0, cut 0, changes 6, forward 0.0 off
  [FAIL] WAY 8 cottage :: of 1328 ticks: own eyes 50, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home :: of 918 ticks: own eyes 130, blind 5, bare 15, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home by hand :: of 3027 ticks: own eyes 69, blind 0, bare 26, wall 0, cut 0, changes 6, forward 0.0 off
  [FAIL] WAY 8 cottage :: of 1328 ticks: own eyes 50, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home :: of 918 ticks: own eyes 130, blind 5, bare 15, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home by hand :: of 3027 ticks: own eyes 69, blind 0, bare 26, wall 0, cut 0, changes 6, forward 0.0 off
  [FAIL] WAY 8 flagon :: of 561 ticks: own eyes 0, blind 0, bare 3, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 8 cottage :: of 1328 ticks: own eyes 50, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home :: of 918 ticks: own eyes 130, blind 5, bare 15, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home by hand :: of 3027 ticks: own eyes 69, blind 0, bare 26, wall 0, cut 0, changes 6, forward 0.0 off
  [FAIL] WAY 8 flagon :: of 1035 ticks: own eyes 0, blind 0, bare 6, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 8 cottage :: of 1328 ticks: own eyes 50, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home :: of 918 ticks: own eyes 130, blind 5, bare 15, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home by hand :: of 3027 ticks: own eyes 69, blind 0, bare 26, wall 0, cut 0, changes 6, forward 0.0 off
  [FAIL] WAY 8 flagon :: of 1956 ticks: own eyes 0, blind 0, bare 6, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 8 cottage :: of 1328 ticks: own eyes 50, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home :: of 918 ticks: own eyes 130, blind 5, bare 15, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home by hand :: of 3027 ticks: own eyes 69, blind 0, bare 26, wall 0, cut 0, changes 6, forward 0.0 off
  [FAIL] WAY 8 flagon :: of 1956 ticks: own eyes 0, blind 0, bare 6, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 8 delve :: of 388 ticks: own eyes 0, blind 0, bare 0, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 8 cottage :: of 1328 ticks: own eyes 50, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home :: of 918 ticks: own eyes 130, blind 5, bare 15, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home by hand :: of 3027 ticks: own eyes 69, blind 0, bare 26, wall 0, cut 0, changes 6, forward 0.0 off
  [FAIL] WAY 8 flagon :: of 1956 ticks: own eyes 0, blind 0, bare 6, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 8 delve :: of 723 ticks: own eyes 0, blind 0, bare 1, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 8 cottage :: of 1328 ticks: own eyes 50, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home :: of 918 ticks: own eyes 130, blind 5, bare 15, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home by hand :: of 3027 ticks: own eyes 69, blind 0, bare 26, wall 0, cut 0, changes 6, forward 0.0 off
```

probe_lens_way8 @ b4de8798, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
cottage: 401 places to stand, far (15, 0, -2), tight (-6, 0, -12) (1.65), up (-4, 2, -8), down <null>
LENS cottage: 475 ticks, ROOM 99 %, OUT 0 %, between 1.5 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 0.2 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 8 cottage :: of 475 ticks: own eyes 0, blind 0, bare 1, wall 0, cut 0, changes 0, forward 0.0 off
LENS cottage: 798 ticks, ROOM 86 %, OUT 6 %, between 8.0 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 0.9 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 8 cottage :: of 798 ticks: own eyes 50, blind 0, bare 7, wall 0, cut 0, changes 2, forward 0.0 off
LENS cottage: 1328 ticks, ROOM 91 %, OUT 4 %, between 4.8 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 0.7 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 8 cottage :: of 1328 ticks: own eyes 50, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
region settlement hamlet_1 "Gwynostead" at (-300, -580): timber, street round timber_yard, 9 buildings, fjordfolk, birch_hills
region settlement hamlet_2 "Evunric" at (120, 460): stone, green round shrine_close, 28 buildings, hearthfolk, temperate_meadow
region settlement hamlet_3 "Feniwyn" at (220, -640): cloth, scatter round fold, 7 buildings, fenfolk, highland_moor
home: 130 places to stand, far (-9, 0, 4), tight (-6, 0, 0) (1.43), up (-3, 2, 8), down <null>
LENS cottage: 1328 ticks, ROOM 91 %, OUT 4 %, between 4.8 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 0.7 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 280 ticks, ROOM 74 %, OUT 0 %, between 25.7 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 2.9 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 8 cottage :: of 1328 ticks: own eyes 50, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home :: of 280 ticks: own eyes 0, blind 0, bare 8, wall 0, cut 0, changes 0, forward 0.0 off
LENS cottage: 1328 ticks, ROOM 91 %, OUT 4 %, between 4.8 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 0.7 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 507 ticks, ROOM 54 %, OUT 26 %, between 20.7 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 2.6 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 5 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 8 cottage :: of 1328 ticks: own eyes 50, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home :: of 507 ticks: own eyes 130, blind 5, bare 13, wall 0, cut 0, changes 2, forward 0.0 off
LENS cottage: 1328 ticks, ROOM 91 %, OUT 4 %, between 4.8 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 0.7 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 918 ticks, ROOM 74 %, OUT 14 %, between 11.4 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 1.6 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 5 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 8 cottage :: of 1328 ticks: own eyes 50, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home :: of 918 ticks: own eyes 130, blind 5, bare 15, wall 0, cut 0, changes 2, forward 0.0 off
home by hand: at the hearth
home by hand: at the herbs
home by hand: at the table
home by hand: at the tools
home by hand: at the shrine
home by hand: at the dresser
home by hand: at the shelf
home by hand: at the barrel
home by hand: at the toys
LENS cottage: 1328 ticks, ROOM 91 %, OUT 4 %, between 4.8 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 0.7 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 918 ticks, ROOM 74 %, OUT 14 %, between 11.4 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 1.6 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 5 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3027 ticks, ROOM 87 %, OUT 2 %, between 10.3 %, cut above the hips 0.0 %, 6 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 0.9 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 8 cottage :: of 1328 ticks: own eyes 50, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home :: of 918 ticks: own eyes 130, blind 5, bare 15, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home by hand :: of 3027 ticks: own eyes 69, blind 0, bare 26, wall 0, cut 0, changes 6, forward 0.0 off
LENS cottage: 1328 ticks, ROOM 91 %, OUT 4 %, between 4.8 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 0.7 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 918 ticks, ROOM 74 %, OUT 14 %, between 11.4 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 1.6 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 5 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3027 ticks, ROOM 87 %, OUT 2 %, between 10.3 %, cut above the hips 0.0 %, 6 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 0.9 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 8 cottage :: of 1328 ticks: own eyes 50, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home :: of 918 ticks: own eyes 130, blind 5, bare 15, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home by hand :: of 3027 ticks: own eyes 69, blind 0, bare 26, wall 0, cut 0, changes 6, forward 0.0 off
flagon: 1286 places to stand, far (15, 0, -7), tight (-15, 0, -10) (1.49), up (10, 2, 1), down <null>
LENS cottage: 1328 ticks, ROOM 91 %, OUT 4 %, between 4.8 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 0.7 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 918 ticks, ROOM 74 %, OUT 14 %, between 11.4 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 1.6 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 5 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3027 ticks, ROOM 87 %, OUT 2 %, between 10.3 %, cut above the hips 0.0 %, 6 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 0.9 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS flagon: 561 ticks, ROOM 100 %, OUT 0 %, between 0.0 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.42 m, nearer than 0.8 m 0.5 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 8 cottage :: of 1328 ticks: own eyes 50, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home :: of 918 ticks: own eyes 130, blind 5, bare 15, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home by hand :: of 3027 ticks: own eyes 69, blind 0, bare 26, wall 0, cut 0, changes 6, forward 0.0 off
  [FAIL] WAY 8 flagon :: of 561 ticks: own eyes 0, blind 0, bare 3, wall 0, cut 0, changes 0, forward 0.0 off
LENS cottage: 1328 ticks, ROOM 91 %, OUT 4 %, between 4.8 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 0.7 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 918 ticks, ROOM 74 %, OUT 14 %, between 11.4 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 1.6 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 5 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3027 ticks, ROOM 87 %, OUT 2 %, between 10.3 %, cut above the hips 0.0 %, 6 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 0.9 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS flagon: 1035 ticks, ROOM 98 %, OUT 0 %, between 2.1 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 0.6 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 8 cottage :: of 1328 ticks: own eyes 50, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home :: of 918 ticks: own eyes 130, blind 5, bare 15, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home by hand :: of 3027 ticks: own eyes 69, blind 0, bare 26, wall 0, cut 0, changes 6, forward 0.0 off
  [FAIL] WAY 8 flagon :: of 1035 ticks: own eyes 0, blind 0, bare 6, wall 0, cut 0, changes 0, forward 0.0 off
LENS cottage: 1328 ticks, ROOM 91 %, OUT 4 %, between 4.8 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 0.7 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 918 ticks, ROOM 74 %, OUT 14 %, between 11.4 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 1.6 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 5 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3027 ticks, ROOM 87 %, OUT 2 %, between 10.3 %, cut above the hips 0.0 %, 6 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 0.9 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS flagon: 1956 ticks, ROOM 99 %, OUT 0 %, between 1.2 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 0.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 8 cottage :: of 1328 ticks: own eyes 50, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home :: of 918 ticks: own eyes 130, blind 5, bare 15, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home by hand :: of 3027 ticks: own eyes 69, blind 0, bare 26, wall 0, cut 0, changes 6, forward 0.0 off
  [FAIL] WAY 8 flagon :: of 1956 ticks: own eyes 0, blind 0, bare 6, wall 0, cut 0, changes 0, forward 0.0 off
delve: 5000 places to stand, far (13, 0, 13), tight (-5, 0, 14) (1.49), up <null>, down <null>
LENS cottage: 1328 ticks, ROOM 91 %, OUT 4 %, between 4.8 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 0.7 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 918 ticks, ROOM 74 %, OUT 14 %, between 11.4 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 1.6 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 5 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3027 ticks, ROOM 87 %, OUT 2 %, between 10.3 %, cut above the hips 0.0 %, 6 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 0.9 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS flagon: 1956 ticks, ROOM 99 %, OUT 0 %, between 1.2 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 0.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS delve: 388 ticks, ROOM 96 %, OUT 0 %, between 4.1 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 1.51 m, nearer than 0.8 m 0.0 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 8 cottage :: of 1328 ticks: own eyes 50, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home :: of 918 ticks: own eyes 130, blind 5, bare 15, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home by hand :: of 3027 ticks: own eyes 69, blind 0, bare 26, wall 0, cut 0, changes 6, forward 0.0 off
  [FAIL] WAY 8 flagon :: of 1956 ticks: own eyes 0, blind 0, bare 6, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 8 delve :: of 388 ticks: own eyes 0, blind 0, bare 0, wall 0, cut 0, changes 0, forward 0.0 off
LENS cottage: 1328 ticks, ROOM 91 %, OUT 4 %, between 4.8 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 0.7 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 918 ticks, ROOM 74 %, OUT 14 %, between 11.4 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 1.6 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 5 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3027 ticks, ROOM 87 %, OUT 2 %, between 10.3 %, cut above the hips 0.0 %, 6 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 0.9 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS flagon: 1956 ticks, ROOM 99 %, OUT 0 %, between 1.2 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 0.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS delve: 723 ticks, ROOM 90 %, OUT 0 %, between 9.8 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 0.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 8 cottage :: of 1328 ticks: own eyes 50, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home :: of 918 ticks: own eyes 130, blind 5, bare 15, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home by hand :: of 3027 ticks: own eyes 69, blind 0, bare 26, wall 0, cut 0, changes 6, forward 0.0 off
  [FAIL] WAY 8 flagon :: of 1956 ticks: own eyes 0, blind 0, bare 6, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 8 delve :: of 723 ticks: own eyes 0, blind 0, bare 1, wall 0, cut 0, changes 0, forward 0.0 off
LENS cottage: 1328 ticks, ROOM 91 %, OUT 4 %, between 4.8 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 0.7 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 918 ticks, ROOM 74 %, OUT 14 %, between 11.4 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 1.6 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 5 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3027 ticks, ROOM 87 %, OUT 2 %, between 10.3 %, cut above the hips 0.0 %, 6 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 0.9 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS flagon: 1956 ticks, ROOM 99 %, OUT 0 %, between 1.2 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 0.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS delve: 723 ticks, ROOM 90 %, OUT 0 %, between 9.8 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 0.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 8 cottage :: of 1328 ticks: own eyes 50, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home :: of 918 ticks: own eyes 130, blind 5, bare 15, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 8 home by hand :: of 3027 ticks: own eyes 69, blind 0, bare 26, wall 0, cut 0, changes 6, forward 0.0 off
  [FAIL] WAY 8 flagon :: of 1956 ticks: own eyes 0, blind 0, bare 6, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 8 delve :: of 723 ticks: own eyes 0, blind 0, bare 1, wall 0, cut 0, changes 0, forward 0.0 off
  [PASS] RP0 :: the Flagon is the hall a new player gets
  [PASS] RP1 :: cottage: cut above the hips in 0 of 1328 ticks 
  [PASS] RP2 :: cottage: 2 changes, his own eyes 4 % 
  [PASS] RP3 :: cottage: a wall nearer than 0.8 m in 1 % 
  [PASS] RP6 :: cottage: his own eyes 4 %, and a wall all the picture in 0 ticks 
  [PASS] RP7 :: cottage: forward goes 0.0 degrees beside the middle of the picture 
  [PASS] RP4 :: cottage: in or behind a wall in 0 ticks  
  [PASS] RP5 :: cottage: somebody half gone in 0 ticks, more than one gone in 0 (people by: 0) 
  [PASS] RP1 :: home: cut above the hips in 0 of 918 ticks 
  [PASS] RP2 :: home: 2 changes, his own eyes 14 % 
  [PASS] RP3 :: home: a wall nearer than 0.8 m in 2 % 
  [FAIL] RP6 :: home: his own eyes 14 %, and a wall all the picture in 5 ticks 347 out at -1.8/0.1/-0.1 yaw 869 R arm 0.30 of 0.63 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +18, belt 0.95 of 0.96 up, lens 1.50 up, 0.19 off
  [PASS] RP7 :: home: forward goes 0.0 degrees beside the middle of the picture 
  [PASS] RP4 :: home: in or behind a wall in 0 ticks  
  [PASS] RP5 :: home: somebody half gone in 0 ticks, more than one gone in 0 (people by: 0) 
  [PASS] RP1 :: home by hand: cut above the hips in 0 of 3027 ticks 
  [FAIL] RP2 :: home by hand: 6 changes, his own eyes 2 % 1545 out at -2.5/0.0/2.9 yaw -112 R arm 0.59 of 1.25 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +18, belt 0.94 of 0.95 up, lens 1.48 up, 0.17 off | 2551 out at -0.2/0.0/0.8 yaw -198 R arm 0.63 of 1.93 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +18, belt 0.97 of 0.97 up, lens 1.51 up, 0.19 off | 2933 out at -1.1/0.0/0.0 yaw -167 R arm 0.46 of 0.67 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +18, belt 0.96 of 0.96 up, lens 1.50 up, 0.16 off
  [PASS] RP3 :: home by hand: a wall nearer than 0.8 m in 1 % 
  [PASS] RP6 :: home by hand: his own eyes 2 %, and a wall all the picture in 0 ticks 
  [PASS] RP7 :: home by hand: forward goes 0.0 degrees beside the middle of the picture 
  [PASS] RP4 :: home by hand: in or behind a wall in 0 ticks  
  [PASS] RP5 :: home by hand: somebody half gone in 0 ticks, more than one gone in 0 (people by: 0) 
  [PASS] RP1 :: flagon: cut above the hips in 0 of 1956 ticks 
  [PASS] RP2 :: flagon: 0 changes, his own eyes 0 % 
  [PASS] RP3 :: flagon: a wall nearer than 0.8 m in 0 % 
  [PASS] RP6 :: flagon: his own eyes 0 %, and a wall all the picture in 0 ticks 
  [PASS] RP7 :: flagon: forward goes 0.0 degrees beside the middle of the picture 
  [PASS] RP4 :: flagon: in or behind a wall in 0 ticks  
  [PASS] RP5 :: flagon: somebody half gone in 0 ticks, more than one gone in 0 (people by: 1) 
  [PASS] RP1 :: delve: cut above the hips in 0 of 723 ticks 
  [PASS] RP2 :: delve: 0 changes, his own eyes 0 % 
  [PASS] RP3 :: delve: a wall nearer than 0.8 m in 0 % 
  [PASS] RP6 :: delve: his own eyes 0 %, and a wall all the picture in 0 ticks 
  [PASS] RP7 :: delve: forward goes 0.0 degrees beside the middle of the picture 
  [PASS] RP4 :: delve: in or behind a wall in 0 ticks  
  [PASS] RP5 :: delve: somebody half gone in 0 ticks, more than one gone in 0 (people by: 0) 
ROOM LENS PLACES: 2 failed
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**probe_lens_way63** @ b4de8798 (rc=2, 297 s)
```
  [FAIL] WAY 63 cottage :: of 474 ticks: own eyes 0, blind 0, bare 5, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 63 cottage :: of 797 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 1, forward 0.0 off
  [FAIL] WAY 63 cottage :: of 1311 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 cottage :: of 1311 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 home :: of 281 ticks: own eyes 14, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 cottage :: of 1311 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 home :: of 505 ticks: own eyes 71, blind 0, bare 27, wall 0, cut 0, changes 4, forward 0.0 off
  [FAIL] WAY 63 cottage :: of 1311 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 home :: of 873 ticks: own eyes 71, blind 0, bare 29, wall 0, cut 0, changes 4, forward 0.0 off
  [FAIL] WAY 63 cottage :: of 1311 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 home :: of 873 ticks: own eyes 71, blind 0, bare 29, wall 0, cut 0, changes 4, forward 0.0 off
  [FAIL] WAY 63 home by hand :: of 3092 ticks: own eyes 35, blind 0, bare 38, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 cottage :: of 1311 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 home :: of 873 ticks: own eyes 71, blind 0, bare 29, wall 0, cut 0, changes 4, forward 0.0 off
  [FAIL] WAY 63 home by hand :: of 3092 ticks: own eyes 35, blind 0, bare 38, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 cottage :: of 1311 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 home :: of 873 ticks: own eyes 71, blind 0, bare 29, wall 0, cut 0, changes 4, forward 0.0 off
  [FAIL] WAY 63 home by hand :: of 3092 ticks: own eyes 35, blind 0, bare 38, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 flagon :: of 522 ticks: own eyes 0, blind 0, bare 5, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 63 cottage :: of 1311 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 home :: of 873 ticks: own eyes 71, blind 0, bare 29, wall 0, cut 0, changes 4, forward 0.0 off
  [FAIL] WAY 63 home by hand :: of 3092 ticks: own eyes 35, blind 0, bare 38, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 flagon :: of 992 ticks: own eyes 19, blind 0, bare 16, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 cottage :: of 1311 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 home :: of 873 ticks: own eyes 71, blind 0, bare 29, wall 0, cut 0, changes 4, forward 0.0 off
  [FAIL] WAY 63 home by hand :: of 3092 ticks: own eyes 35, blind 0, bare 38, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 flagon :: of 1920 ticks: own eyes 19, blind 0, bare 18, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 cottage :: of 1311 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 home :: of 873 ticks: own eyes 71, blind 0, bare 29, wall 0, cut 0, changes 4, forward 0.0 off
  [FAIL] WAY 63 home by hand :: of 3092 ticks: own eyes 35, blind 0, bare 38, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 flagon :: of 1920 ticks: own eyes 19, blind 0, bare 18, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 delve :: of 411 ticks: own eyes 0, blind 0, bare 0, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 63 cottage :: of 1311 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 home :: of 873 ticks: own eyes 71, blind 0, bare 29, wall 0, cut 0, changes 4, forward 0.0 off
  [FAIL] WAY 63 home by hand :: of 3092 ticks: own eyes 35, blind 0, bare 38, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 flagon :: of 1920 ticks: own eyes 19, blind 0, bare 18, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 delve :: of 775 ticks: own eyes 0, blind 0, bare 8, wall 0, cut 0, changes 0, forward 0.0 off
  [FAIL] WAY 63 cottage :: of 1311 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 home :: of 873 ticks: own eyes 71, blind 0, bare 29, wall 0, cut 0, changes 4, forward 0.0 off
  [FAIL] WAY 63 home by hand :: of 3092 ticks: own eyes 35, blind 0, bare 38, wall 0, cut 0, changes 2, forward 0.0 off
```

probe_lens_way63 @ b4de8798, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
cottage: 401 places to stand, far (15, 0, -2), tight (-6, 0, -12) (1.65), up (-4, 2, -8), down <null>
LENS cottage: 474 ticks, ROOM 96 %, OUT 0 %, between 3.6 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 1.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 63 cottage :: of 474 ticks: own eyes 0, blind 0, bare 5, wall 0, cut 0, changes 0, forward 0.0 off
LENS cottage: 797 ticks, ROOM 80 %, OUT 12 %, between 8.4 %, cut above the hips 0.0 %, 1 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 1.4 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 5 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 63 cottage :: of 797 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 1, forward 0.0 off
LENS cottage: 1311 ticks, ROOM 88 %, OUT 7 %, between 5.1 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 0.8 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 5 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 63 cottage :: of 1311 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 2, forward 0.0 off
region settlement hamlet_1 "Gwynostead" at (-300, -580): timber, street round timber_yard, 9 buildings, fjordfolk, birch_hills
region settlement hamlet_2 "Evunric" at (120, 460): stone, green round shrine_close, 28 buildings, hearthfolk, temperate_meadow
region settlement hamlet_3 "Feniwyn" at (220, -640): cloth, scatter round fold, 7 buildings, fenfolk, highland_moor
home: 130 places to stand, far (-9, 0, 4), tight (-6, 0, 0) (1.43), up (-3, 2, 8), down <null>
LENS cottage: 1311 ticks, ROOM 88 %, OUT 7 %, between 5.1 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 0.8 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 5 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 281 ticks, ROOM 72 %, OUT 5 %, between 23.1 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.14 m, nearer than 0.8 m 3.2 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 63 cottage :: of 1311 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 home :: of 281 ticks: own eyes 14, blind 0, bare 9, wall 0, cut 0, changes 2, forward 0.0 off
LENS cottage: 1311 ticks, ROOM 88 %, OUT 7 %, between 5.1 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 0.8 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 5 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 505 ticks, ROOM 66 %, OUT 14 %, between 19.6 %, cut above the hips 0.0 %, 4 changes; nearest wall before the lens 0.14 m, nearer than 0.8 m 5.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 63 cottage :: of 1311 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 home :: of 505 ticks: own eyes 71, blind 0, bare 27, wall 0, cut 0, changes 4, forward 0.0 off
LENS cottage: 1311 ticks, ROOM 88 %, OUT 7 %, between 5.1 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 0.8 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 5 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 873 ticks, ROOM 80 %, OUT 8 %, between 12.1 %, cut above the hips 0.0 %, 4 changes; nearest wall before the lens 0.13 m, nearer than 0.8 m 3.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 63 cottage :: of 1311 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 home :: of 873 ticks: own eyes 71, blind 0, bare 29, wall 0, cut 0, changes 4, forward 0.0 off
home by hand: at the hearth
home by hand: at the herbs
home by hand: at the table
home by hand: at the tools
home by hand: at the shrine
home by hand: at the dresser
home by hand: at the shelf
home by hand: at the barrel
home by hand: at the toys
LENS cottage: 1311 ticks, ROOM 88 %, OUT 7 %, between 5.1 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 0.8 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 5 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 873 ticks, ROOM 80 %, OUT 8 %, between 12.1 %, cut above the hips 0.0 %, 4 changes; nearest wall before the lens 0.13 m, nearer than 0.8 m 3.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3092 ticks, ROOM 94 %, OUT 1 %, between 5.2 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.12 m, nearer than 0.8 m 1.2 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 63 cottage :: of 1311 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 home :: of 873 ticks: own eyes 71, blind 0, bare 29, wall 0, cut 0, changes 4, forward 0.0 off
  [FAIL] WAY 63 home by hand :: of 3092 ticks: own eyes 35, blind 0, bare 38, wall 0, cut 0, changes 2, forward 0.0 off
LENS cottage: 1311 ticks, ROOM 88 %, OUT 7 %, between 5.1 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 0.8 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 5 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 873 ticks, ROOM 80 %, OUT 8 %, between 12.1 %, cut above the hips 0.0 %, 4 changes; nearest wall before the lens 0.13 m, nearer than 0.8 m 3.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3092 ticks, ROOM 94 %, OUT 1 %, between 5.2 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.12 m, nearer than 0.8 m 1.2 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 63 cottage :: of 1311 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 home :: of 873 ticks: own eyes 71, blind 0, bare 29, wall 0, cut 0, changes 4, forward 0.0 off
  [FAIL] WAY 63 home by hand :: of 3092 ticks: own eyes 35, blind 0, bare 38, wall 0, cut 0, changes 2, forward 0.0 off
flagon: 1286 places to stand, far (15, 0, -7), tight (-15, 0, -10) (1.49), up (10, 2, 1), down <null>
LENS cottage: 1311 ticks, ROOM 88 %, OUT 7 %, between 5.1 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 0.8 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 5 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 873 ticks, ROOM 80 %, OUT 8 %, between 12.1 %, cut above the hips 0.0 %, 4 changes; nearest wall before the lens 0.13 m, nearer than 0.8 m 3.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3092 ticks, ROOM 94 %, OUT 1 %, between 5.2 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.12 m, nearer than 0.8 m 1.2 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS flagon: 522 ticks, ROOM 100 %, OUT 0 %, between 0.0 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.39 m, nearer than 0.8 m 1.0 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 63 cottage :: of 1311 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 home :: of 873 ticks: own eyes 71, blind 0, bare 29, wall 0, cut 0, changes 4, forward 0.0 off
  [FAIL] WAY 63 home by hand :: of 3092 ticks: own eyes 35, blind 0, bare 38, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 flagon :: of 522 ticks: own eyes 0, blind 0, bare 5, wall 0, cut 0, changes 0, forward 0.0 off
LENS cottage: 1311 ticks, ROOM 88 %, OUT 7 %, between 5.1 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 0.8 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 5 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 873 ticks, ROOM 80 %, OUT 8 %, between 12.1 %, cut above the hips 0.0 %, 4 changes; nearest wall before the lens 0.13 m, nearer than 0.8 m 3.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3092 ticks, ROOM 94 %, OUT 1 %, between 5.2 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.12 m, nearer than 0.8 m 1.2 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS flagon: 992 ticks, ROOM 94 %, OUT 2 %, between 4.5 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.18 m, nearer than 0.8 m 1.6 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 63 cottage :: of 1311 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 home :: of 873 ticks: own eyes 71, blind 0, bare 29, wall 0, cut 0, changes 4, forward 0.0 off
  [FAIL] WAY 63 home by hand :: of 3092 ticks: own eyes 35, blind 0, bare 38, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 flagon :: of 992 ticks: own eyes 19, blind 0, bare 16, wall 0, cut 0, changes 2, forward 0.0 off
LENS cottage: 1311 ticks, ROOM 88 %, OUT 7 %, between 5.1 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 0.8 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 5 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 873 ticks, ROOM 80 %, OUT 8 %, between 12.1 %, cut above the hips 0.0 %, 4 changes; nearest wall before the lens 0.13 m, nearer than 0.8 m 3.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3092 ticks, ROOM 94 %, OUT 1 %, between 5.2 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.12 m, nearer than 0.8 m 1.2 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS flagon: 1920 ticks, ROOM 97 %, OUT 1 %, between 2.4 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.18 m, nearer than 0.8 m 0.9 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 63 cottage :: of 1311 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 home :: of 873 ticks: own eyes 71, blind 0, bare 29, wall 0, cut 0, changes 4, forward 0.0 off
  [FAIL] WAY 63 home by hand :: of 3092 ticks: own eyes 35, blind 0, bare 38, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 flagon :: of 1920 ticks: own eyes 19, blind 0, bare 18, wall 0, cut 0, changes 2, forward 0.0 off
delve: 5000 places to stand, far (13, 0, 13), tight (11, 0, -14) (1.54), up <null>, down <null>
LENS cottage: 1311 ticks, ROOM 88 %, OUT 7 %, between 5.1 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 0.8 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 5 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 873 ticks, ROOM 80 %, OUT 8 %, between 12.1 %, cut above the hips 0.0 %, 4 changes; nearest wall before the lens 0.13 m, nearer than 0.8 m 3.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3092 ticks, ROOM 94 %, OUT 1 %, between 5.2 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.12 m, nearer than 0.8 m 1.2 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS flagon: 1920 ticks, ROOM 97 %, OUT 1 %, between 2.4 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.18 m, nearer than 0.8 m 0.9 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS delve: 411 ticks, ROOM 97 %, OUT 0 %, between 3.2 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 1.34 m, nearer than 0.8 m 0.0 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 63 cottage :: of 1311 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 home :: of 873 ticks: own eyes 71, blind 0, bare 29, wall 0, cut 0, changes 4, forward 0.0 off
  [FAIL] WAY 63 home by hand :: of 3092 ticks: own eyes 35, blind 0, bare 38, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 flagon :: of 1920 ticks: own eyes 19, blind 0, bare 18, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 delve :: of 411 ticks: own eyes 0, blind 0, bare 0, wall 0, cut 0, changes 0, forward 0.0 off
LENS cottage: 1311 ticks, ROOM 88 %, OUT 7 %, between 5.1 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 0.8 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 5 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 873 ticks, ROOM 80 %, OUT 8 %, between 12.1 %, cut above the hips 0.0 %, 4 changes; nearest wall before the lens 0.13 m, nearer than 0.8 m 3.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3092 ticks, ROOM 94 %, OUT 1 %, between 5.2 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.12 m, nearer than 0.8 m 1.2 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS flagon: 1920 ticks, ROOM 97 %, OUT 1 %, between 2.4 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.18 m, nearer than 0.8 m 0.9 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS delve: 775 ticks, ROOM 94 %, OUT 0 %, between 6.1 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.29 m, nearer than 0.8 m 1.0 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 63 cottage :: of 1311 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 home :: of 873 ticks: own eyes 71, blind 0, bare 29, wall 0, cut 0, changes 4, forward 0.0 off
  [FAIL] WAY 63 home by hand :: of 3092 ticks: own eyes 35, blind 0, bare 38, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 flagon :: of 1920 ticks: own eyes 19, blind 0, bare 18, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 delve :: of 775 ticks: own eyes 0, blind 0, bare 8, wall 0, cut 0, changes 0, forward 0.0 off
LENS cottage: 1311 ticks, ROOM 88 %, OUT 7 %, between 5.1 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.15 m, nearer than 0.8 m 0.8 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 5 ticks; "forward" at most 0.0 degrees beside the middle
LENS home: 873 ticks, ROOM 80 %, OUT 8 %, between 12.1 %, cut above the hips 0.0 %, 4 changes; nearest wall before the lens 0.13 m, nearer than 0.8 m 3.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS home by hand: 3092 ticks, ROOM 94 %, OUT 1 %, between 5.2 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.12 m, nearer than 0.8 m 1.2 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS flagon: 1920 ticks, ROOM 97 %, OUT 1 %, between 2.4 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.18 m, nearer than 0.8 m 0.9 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
LENS delve: 775 ticks, ROOM 94 %, OUT 0 %, between 6.1 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.29 m, nearer than 0.8 m 1.0 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
  [FAIL] WAY 63 cottage :: of 1311 ticks: own eyes 92, blind 5, bare 11, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 home :: of 873 ticks: own eyes 71, blind 0, bare 29, wall 0, cut 0, changes 4, forward 0.0 off
  [FAIL] WAY 63 home by hand :: of 3092 ticks: own eyes 35, blind 0, bare 38, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 flagon :: of 1920 ticks: own eyes 19, blind 0, bare 18, wall 0, cut 0, changes 2, forward 0.0 off
  [FAIL] WAY 63 delve :: of 775 ticks: own eyes 0, blind 0, bare 8, wall 0, cut 0, changes 0, forward 0.0 off
  [PASS] RP0 :: the Flagon is the hall a new player gets
  [PASS] RP1 :: cottage: cut above the hips in 0 of 1311 ticks 
  [PASS] RP2 :: cottage: 2 changes, his own eyes 7 % 
  [PASS] RP3 :: cottage: a wall nearer than 0.8 m in 1 % 
  [FAIL] RP6 :: cottage: his own eyes 7 %, and a wall all the picture in 5 ticks 693 out at -1.8/0.0/-3.6 yaw 539 R arm 0.25 of 0.26 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +18, belt 0.97 of 0.97 up, lens 1.51 up, 0.21 off
  [PASS] RP7 :: cottage: forward goes 0.0 degrees beside the middle of the picture 
  [PASS] RP4 :: cottage: in or behind a wall in 0 ticks  
  [PASS] RP5 :: cottage: somebody half gone in 0 ticks, more than one gone in 0 (people by: 0) 
  [PASS] RP1 :: home: cut above the hips in 0 of 873 ticks 
  [PASS] RP2 :: home: 4 changes, his own eyes 8 % 
  [PASS] RP3 :: home: a wall nearer than 0.8 m in 3 % 
  [FAIL] RP6 :: home: his own eyes 8 %, and a wall all the picture in 0 ticks 118 out at -2.7/0.5/1.3 yaw 119 R arm 0.45 of 0.46 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +18, belt 0.96 of 0.96 up, lens 1.51 up, 0.18 off | 344 out at -1.7/0.1/-0.1 yaw 858 R arm 0.25 of 0.26 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +17, belt 0.96 of 0.96 up, lens 1.50 up, 0.17 off
  [PASS] RP7 :: home: forward goes 0.0 degrees beside the middle of the picture 
  [PASS] RP4 :: home: in or behind a wall in 0 ticks  
  [PASS] RP5 :: home: somebody half gone in 0 ticks, more than one gone in 0 (people by: 0) 
  [PASS] RP1 :: home by hand: cut above the hips in 0 of 3092 ticks 
  [PASS] RP2 :: home by hand: 2 changes, his own eyes 1 % 
  [PASS] RP3 :: home by hand: a wall nearer than 0.8 m in 1 % 
  [PASS] RP6 :: home by hand: his own eyes 1 %, and a wall all the picture in 0 ticks 
  [PASS] RP7 :: home by hand: forward goes 0.0 degrees beside the middle of the picture 
  [PASS] RP4 :: home by hand: in or behind a wall in 0 ticks  
  [PASS] RP5 :: home by hand: somebody half gone in 0 ticks, more than one gone in 0 (people by: 0) 
  [PASS] RP1 :: flagon: cut above the hips in 0 of 1920 ticks 
  [PASS] RP2 :: flagon: 2 changes, his own eyes 1 % 
  [PASS] RP3 :: flagon: a wall nearer than 0.8 m in 1 % 
  [PASS] RP6 :: flagon: his own eyes 1 %, and a wall all the picture in 0 ticks 
  [PASS] RP7 :: flagon: forward goes 0.0 degrees beside the middle of the picture 
  [PASS] RP4 :: flagon: in or behind a wall in 0 ticks  
  [PASS] RP5 :: flagon: somebody half gone in 0 ticks, more than one gone in 0 (people by: 1) 
  [PASS] RP1 :: delve: cut above the hips in 0 of 775 ticks 
  [PASS] RP2 :: delve: 0 changes, his own eyes 0 % 
  [PASS] RP3 :: delve: a wall nearer than 0.8 m in 1 % 
  [PASS] RP6 :: delve: his own eyes 0 %, and a wall all the picture in 0 ticks 
  [PASS] RP7 :: delve: forward goes 0.0 degrees beside the middle of the picture 
  [PASS] RP4 :: delve: in or behind a wall in 0 ticks  
  [PASS] RP5 :: delve: somebody half gone in 0 ticks, more than one gone in 0 (people by: 0) 
ROOM LENS PLACES: 2 failed
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```
