# Result 1225_064638_motion-water_gt6 (complete, by GT6)
- branch: claude/prod-motion-water @ 932b1774; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_swim_pose, test_ledge, test_climb_out, test_leap_out, test_hero_way, test_line_climb, test_slip_out, 06:48 UTC. **What is not named here is free.**

**test_line_climb, 16 of 17: LC5, known on this branch and unchanged.** "He hangs there with the stick let go": 2.23 m when it is let go, 2.43 m 0.6 s later; less than 0.20 is allowed. GT3 had the same row with the same two numbers (RES_1225_002850_motion-water_gt3.md). By the numbers he ends the reach he had begun; that is a guess, not looked up. test_climb_out, red there, is green here.

**test_slip_out: nobody gets through anything (SO1 and SO3 green); red is only the plant, as on ed302068.** The same line as GT4's, with its cause (RES_1225_002850_motion-water_gt4.md): since d910abd4 the step itself refuses ground too steep to stand on, so without asking the way 19 come through, but none at the slope. The plant needs the slope taken out of its list, or that refusal switched off with it.
**So both red rows of this part are old and in the tests; swim_pose, ledge, climb_out, leap_out and hero_way are green.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_swim_pose | 932b1774 | pass | 108 | 3.1 | 0 |
| test_ledge | 932b1774 | pass | 76 | 3.1 | 0 |
| test_climb_out | 932b1774 | pass | 247 | 3.1 | 0 |
| test_leap_out | 932b1774 | pass | 126 | 3.1 | 0 |
| test_hero_way | 932b1774 | pass | 104 | 3.1 | 0 |
| test_line_climb | 932b1774 | **FAIL** rc=1 | 74 | 3.1 | 0 |
| test_slip_out [--fixed-fps 60] | 932b1774 | **FAIL** rc=1 | 210 | 3.1 | 0 |

**test_line_climb** @ 932b1774 (rc=1, 74 s)
```
  [FAIL] LC5 :: he hangs there with the stick let go (2.23, 2.43)
LINE CLIMB: FAIL (16 of 17)
```

**test_slip_out [--fixed-fps 60]** @ 932b1774 (rc=1, 210 s)
```
FAIL SO2 planted: with the way not asked for 19 are through, some at every kind of thing; not at: ["slope"]
SLIP OUT FAIL, 1 fails
```
