# Result 1231_195516_weapons-places_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-p8 @ 6906f475; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_room_lens_places, test_whole_or_gone, 19:56 UTC. **What is not named here is free.**

**test_room_lens_places on 6906f475: 8 of 12 green, 4 red** (headless, --fixed-fps 60):
- cottage RP1: cut above the hips in 91 of 1311 ticks (6.9 %, 0.5 % is allowed); RP3: a wall nearer than 0.8 m before the lens in 17 % of the ticks (10 % allowed).
- the Flagon RP1: cut above the hips in 69 of 2266 ticks (3.0 %).
- home RP2: 6 changes between him and his own eyes, 5 are allowed.

**The three green rows of the delve prove nothing:** "Actor1001 fell under the level at (8206.28, -4.06, 525.53)", then "delve: 1 places to stand, far <null>, tight <null>, up <null>, down <null>", and 20 ticks in all. He never walked there; the test wants a floor under his first step and a least number of ticks.

The LENS lines, whole:
```
LENS cottage: 475 ticks, ROOM 100 %, OUT 0 %, between 0.0 %, cut above the hips 10.5 %, 0 changes; nearest wall before the lens 0.00 m, nearer than 0.8 m 19.4 %
LENS cottage: 798 ticks, ROOM 86 %, OUT 12 %, between 1.6 %, cut above the hips 8.8 %, 1 changes; nearest wall before the lens 0.00 m, nearer than 0.8 m 23.9 %
LENS cottage: 1311 ticks, ROOM 91 %, OUT 8 %, between 1.0 %, cut above the hips 6.9 %, 2 changes; nearest wall before the lens 0.00 m, nearer than 0.8 m 17.3 %
LENS home: 627 ticks, ROOM 78 %, OUT 6 %, between 15.6 %, cut above the hips 2.1 %, 2 changes; nearest wall before the lens 0.05 m, nearer than 0.8 m 2.6 %
LENS home: 1247 ticks, ROOM 79 %, OUT 10 %, between 10.9 %, cut above the hips 1.1 %, 4 changes; nearest wall before the lens 0.05 m, nearer than 0.8 m 1.3 %
LENS home: 4447 ticks, ROOM 91 %, OUT 5 %, between 3.8 %, cut above the hips 0.3 %, 6 changes; nearest wall before the lens 0.05 m, nearer than 0.8 m 0.4 %
LENS flagon: 706 ticks, ROOM 91 %, OUT 3 %, between 5.9 %, cut above the hips 0.6 %, 2 changes; nearest wall before the lens 0.05 m, nearer than 0.8 m 0.6 %
LENS flagon: 1160 ticks, ROOM 94 %, OUT 2 %, between 3.6 %, cut above the hips 5.9 %, 2 changes; nearest wall before the lens 0.01 m, nearer than 0.8 m 8.2 %
LENS flagon: 2266 ticks, ROOM 97 %, OUT 1 %, between 1.9 %, cut above the hips 3.0 %, 2 changes; nearest wall before the lens 0.01 m, nearer than 0.8 m 5.9 %
delve: 1 places to stand, far <null>, tight <null> (inf), up <null>, down <null>
LENS delve: 20 ticks, ROOM 100 %, OUT 0 %, between 0.0 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens inf m, nearer than 0.8 m 0.0 %
```

**test_whole_or_gone on 6906f475: 23 of 29, 6 red** (three kinds, two of each; GT5 had 8 red on 1973f33f). Gone since then: the leaps (WG4) and the corner of 2.3 s with his hips cut (WG7).
- **WG5 asks for the opposite of the new lens:** "in a corner that leaves no room the view is his own", while test_room_lens RL4 asks that he stays in the picture with his back to the wall, and is green (arm 0.77). As long as both stand, one of the two is red. Which holds is yours to say.
- WG7, the Flagon's upper floor: 18 and 23 ticks with his hips cut, looking round in the passage in the first instant; the same row, to the tick, as on 1973f33f.
- WG8 (a wall beside the lens): 2.33 s on end with 38 % of the picture a near wall, going down and back; 25 % is allowed.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_room_lens_places [--fixed-fps 60] | 6906f475 | **FAIL** rc=4 | 327 | 5.3 | 0 |
| test_whole_or_gone | 6906f475 | **FAIL** rc=6 | 185 | 3.5 | 0 |

**test_room_lens_places [--fixed-fps 60]** @ 6906f475 (rc=4, 327 s)
```
  [FAIL] RP1 :: cottage: cut above the hips in 91 of 1311 ticks
  [FAIL] RP3 :: cottage: a wall nearer than 0.8 m in 17 %
  [FAIL] RP2 :: home: 6 changes, his own eyes 5 %
  [FAIL] RP1 :: flagon: cut above the hips in 69 of 2266 ticks
```

**test_whole_or_gone** @ 6906f475 (rc=6, 185 s)
```
  [FAIL] WG8 :: a host without one: 193 ticks, the worst: 2.33 s on end, 38 % of it, down and back after 2.87 s, own view 0.00, faded 0.00, arm 1.31
  [FAIL] WG5 :: a host without one: in the corner the view is his own 0.00, his hands false
  [FAIL] WG7 :: the Flagon's upper floor, a host without one: 18 ticks, the worst: 0.42 s on end, looks round in the passage after 0.00 s, own view 0.00, faded 0.00, arm 4.00
  [FAIL] WG8 :: a host with its own view: 193 ticks, the worst: 2.33 s on end, 38 % of it, down and back after 2.87 s, own view 0.00, faded 0.00, arm 1.31
  [FAIL] WG5 :: a host with its own view: in the corner the view is his own 0.00, his hands false
  [FAIL] WG7 :: the Flagon's upper floor, a host with its own view: 23 ticks, the worst: 0.50 s on end, looks round in the passage after 0.02 s, own view 0.00, faded 0.00, arm 3.25
WHOLE OR GONE: 29 checks, 6 failed
```
