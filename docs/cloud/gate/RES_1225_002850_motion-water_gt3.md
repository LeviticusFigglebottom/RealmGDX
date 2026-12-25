# Result 1225_002850_motion-water_gt3 (part, 2 to come, 02:35 UTC, by GT3)
- branch: claude/prod-motion-water @ ed3020681; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_ladder_in_play, test_out_of_the_water.** Whoever takes one of these: name it in your RES file, and it leaves this list.

Taken here: the first ten; the other eight (dodge_feet, n_water_rules, n_water_e2e, slip_out, shoulder_closed, at_ease, ride_pose, anim_events) are free.

**test_line_climb: 16 of 17, one row, LC5, at its very limit and older than this branch.** "He hangs there with the stick let go": 2.23 m, then 2.43, a rise of 0.20 where less than 0.20 is allowed: he ends the pull he has begun. The hub has the same row red without the ladders' work too (dungeons' ladders-2, dcf7410c3), and it has been green and red by turns since. A limit of a rung (0.25 m) would say what is meant.

7 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_climb_out | PASS | 23 | 2.5 | 2 |
| test_every_script_loads | PASS | 71 | 2.5 | 1 |
| test_hero_way | PASS | 9 | 2.5 | 3 |
| test_leap_out | PASS | 12 | 2.5 | 3 |
| test_ledge | PASS | 64 | 2.5 | 3 |
| test_line_climb | **red** | 91 | 2.5 | 2 |
| test_site_ladders | PASS | 118 | 3.0 | 3 |
| test_swim_pose | PASS | 65 | 2.5 | 2 |

test_line_climb:
```
  [FAIL] LC5 :: he hangs there with the stick let go (2.23, 2.43)
LINE CLIMB: FAIL (16 of 17)
```

test_site_ladders, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] LA1 12 ladders; []
   he stands at (2.752, 0.0, -0.900391) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (2.752, 0.0, -0.729492), move_dir (1.0, 0.0, 0.0); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA2 level 0: takes it true, reaches its end true, the key there leads to level 1, and out again true
   he stands at (0.06377, 0.0, 1.700012) of the ladder (up, aside, out), on the floor: true, high 5.62, top_out false
   after walking at it: (0.008047, 0.158203, 0.762146), move_dir (0.070905, 0.0, 0.997483); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA3 level 1: takes it true, reaches its end true, the key there leads to level 0
  [PASS] LA4 dropped a metre before it he stands at (0.000195, 0.0, 1.0) (up, aside, out), stays there true, takes it after true
   he stands at (2.750196, 0.0, -0.900024) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (2.750196, -0.00293, -0.434326), move_dir (0.000379, 0.0, 1.0); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA5 level 1: takes it true, reaches its end true, the key there leads to level 0, and out again true
   he stands at (0.000195, 0.0, 1.700195) of the ladder (up, aside, out), on the floor: true, high 5.62, top_out false
   after walking at it: (0.008762, 0.219666, 0.756836), move_dir (-0.995156, 0.0, 0.09831); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA6 level 0: takes it true, reaches its end true, the key there leads to level 1
SUMMARY test_site_ladders: 6 passed, 0 failed
```
