# Result 1225_034815_motion-ride_gt3 (final, 04:10 UTC, by GT3)
- branch: claude/prod-motion-ride @ 9eb311342; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_horse_ride: 85 of 87. The two reds are the two new things the commit calls unproved.**
- **Past a post, the gap too narrow: she goes INTO the gap when her first look is to its side.** At x = 12 she is 0.68 m on the rail's side; wanted is more than 0.4 m on the free side. With the first look the other way she is right (-0.74 m). So the side she looks to first wins over whether she fits there: the rail (from z 0.9 on) leaves about 0.8 m and she takes it.
- **Braking before a house from the gallop: the last step still takes 3.86 m/s at once,** 1.8 are allowed. She stands 1.5 m from the wall, well, and from 10.8 m/s; planted, the old way loses all 10.8 in one. The braking begins too late, or too weak, by the last third.
- Seen beside: "past a post by herself" is green at the trot and the gallop, but the slowest on the way is 0.0 m/s in both (it may be her start from standing; the row does not ask).

**test_ride_pose: 47 of 49, both DISMOUNT, the third unproved thing ("getting off by the saddle").** With the test's own DISMOUNT_TRACE:
- **The far hand (l) holds the pommel well to frame 16 and is then torn off it:** wrist to pommel 0.01 to 0.07 m until f16, 0.13 at f17, 0.40 at f19, 1.07 at f22, 1.64 at f34. Its shoulder is 0.56 m from the pommel at f16 and 0.68 at f19: beyond the arm's length, so `hold` lets go (far > 10 to 13 voxels), long before the feet are down. The rest of the way it hangs. Either he comes down nearer to the pommel, or that hand goes over to the cantle as well, or the row asks it only while the arm reaches.
- **The near hand (r) is late on the cantle and then stays too long:** 0.13 to 0.44 m off the pommel from f05 to f21 (the test lets it be anywhere between pommel and cantle, this may be fair), on the pommel or cantle from f23 to f31, but by then his shoulder is 0.31 m UNDER the wrist: that is the "0.14 m above" row, an arm stretched up at a saddle he has already come down from. It lets go at f33, in one frame (0.07, 0.32, 0.82).

**test_we_horse_keys: 28 of 30. The ride out from Tessa Merrow's rail, red since the switch, is GREEN here (19.5 m from home).** The two rows left are HOLLOW, not the ride's and red with the old valley too (1224_233500_switch-first-a_gt3): in Stag Hollow the key says "Read the tracks", the test looks for "Hunt", and no deer falls to him in six days.

test_saddle_pass and test_valley_saddle: green.

test_whistle_town: stopped by me after 756 s, no verdict; the horse's code is replaced by fa1a0af87, where it runs (RES_1225_040651_motion-ride_gt3). So far she had not come to him in 40 s at these places:
```
    NOT COME: he at (23.2, 3.2, -3.3), she from (3.0, 2.5, 38.9) (47 m) looking -1.8: 17.7 m off after 40.0 s; she stands at (14.6, 3.2, 12.2) looking (0.49, -0.87), refused { &"wall": 2112 }
    NOT COME: he at (26.0, 3.0, 11.0), she from (5.3, 3.2, 3.6) (22 m) looking -2.2: 4.5 m off after 40.0 s; she stands at (25.0, 3.0, 6.6) looking (0.80, 0.60), refused { &"wall": 1054 }
    NOT COME: he at (7.3, 2.2, 69.1), she from (39.9, 2.5, 26.6) (54 m) looking 1.8: 26.7 m off after 40.0 s; she stands at (24.5, 2.3, 48.7) looking (-0.64, 0.77), refused { &"wall": 1686 }
```

**test_horse_river_country: GREEN,** CR2 with it, red on d93db416, a206c197 and f55ae016 before.

3 pass, 3 not; SCRIPT ERROR lines 0; leaks at exit: test_horse_river_country, test_valley_saddle, test_we_horse_keys

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_horse_ride | **red** | 43 | 2.5 | 2 |
| test_horse_river_country | PASS | 117 | 3.9 | 1 |
| test_ride_pose | **red** | 40 | 2.5 | 2 |
| test_saddle_pass | PASS | 177 | 2.5 | 2 |
| test_valley_saddle | PASS | 253 | 4.1 | 2 |
| test_we_horse_keys | **red** | 347 | 4.1 | 2 |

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

test_we_horse_keys:
```
  [FAIL] HOLLOW :: in the hollow the key hunts, and says the licence covers it -- [@interact] Read the tracks in Stag Hollow (your licence covers it)
  [FAIL] HOLLOW :: a deer falls to him, and it is no deed -- 0 pieces, deeds 1 -> 1
```
