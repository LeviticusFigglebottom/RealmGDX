# Result 1225_034815_motion-ride_gt3 (part, 5 to come, 03:59 UTC, by GT3)
- branch: claude/prod-motion-ride @ 9eb311342; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_horse_river_country, test_saddle_pass, test_valley_saddle, test_we_horse_keys, test_whistle_town.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_horse_ride: 85 of 87. The two reds are the two new things the commit calls unproved.**
- **Past a post, the gap too narrow: she goes INTO the gap when her first look is to its side.** At x = 12 she is 0.68 m on the rail's side; wanted is more than 0.4 m on the free side. With the first look the other way she is right (-0.74 m). So the side she looks to first wins over whether she fits there: the rail (from z 0.9 on) leaves about 0.8 m and she takes it.
- **Braking before a house from the gallop: the last step still takes 3.86 m/s at once,** 1.8 are allowed. She stands 1.5 m from the wall, well, and from 10.8 m/s; planted, the old way loses all 10.8 in one. The braking begins too late, or too weak, by the last third.
- Seen beside: "past a post by herself" is green at the trot and the gallop, but the slowest on the way is 0.0 m/s in both (it may be her start from standing; the row does not ask).

0 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_horse_ride | **red** | 43 | 2.5 | 2 |
| test_ride_pose | **red** | 40 | 2.5 | 2 |

test_horse_ride:
```
  [FAIL] WALL :: a gap too narrow for her beside the post (first look to it): she takes the free side — 0.68 m to the side as she passes
  [FAIL] WALL :: at a house from the gallop she pulls up, no more than a walk's pace gone in a step — from 10.8 m/s, 3.86 m/s in the hardest step, stands 1.5 m from it
```

test_ride_pose:
```
  [FAIL] DISMOUNT :: his hands are on pommel and cantle until his feet are down — 58 ticks, 1.641 m off at the worst
  [FAIL] DISMOUNT :: no hand reaches out into the air: what holds nothing hangs — 0.14 m above his shoulder at the highest
```
