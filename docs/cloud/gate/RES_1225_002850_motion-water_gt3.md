# Result 1225_002850_motion-water_gt3 (part, 3 to come, 02:33 UTC, by GT3)
- branch: claude/prod-motion-water @ ed3020681; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_ladder_in_play, test_out_of_the_water, test_site_ladders.** Whoever takes one of these: name it in your RES file, and it leaves this list.

6 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_climb_out | PASS | 23 | 2.5 | 2 |
| test_every_script_loads | PASS | 71 | 2.5 | 1 |
| test_hero_way | PASS | 9 | 2.5 | 3 |
| test_leap_out | PASS | 12 | 2.5 | 3 |
| test_ledge | PASS | 64 | 2.5 | 3 |
| test_line_climb | **red** | 91 | 2.5 | 2 |
| test_swim_pose | PASS | 65 | 2.5 | 2 |

test_line_climb:
```
  [FAIL] LC5 :: he hangs there with the stick let go (2.23, 2.43)
LINE CLIMB: FAIL (16 of 17)
```
