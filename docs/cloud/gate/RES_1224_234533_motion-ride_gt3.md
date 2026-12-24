# Result 1224_234533_motion-ride_gt3 (final, 23:54 UTC, by GT3)
- branch: claude/prod-motion-ride @ f55ae0161; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_horse_river_country on f55ae016, 6 of 7: CR2 at (56, -880) stays red; the new allowance (`_rides_on`) does not bring him down there.** She stands at (64.6, 25.5, -872.6) now, a metre on from before: left 1.5 and 2.0 m lower, water; right and ahead 1.6 to 1.8 m higher; behind not walkable. The line `_rides_on` prints when it finds a place is not in the log, so it gave false: either where she stands counts as walkable for a man (then it asks no further, by its first line), or eight seconds of riding on bring her to no place. The test does not say which; a word printed in both cases would. CR1 is green for all 13 places.

test_ride_beats_running: not GT3's.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_horse_river_country

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_horse_river_country | **red** | 264 | 3.7 | 1 |

test_horse_river_country:
```
FAIL CR2 on the bank he can get down  [["(56.0, -880.0) at (64.6, 25.5, -872.6): l -1.5 m unwalkable water no room, r +1.6 m unwalkable, l2 -2.0 m unwalkable water, r2 +1.8 m, back +0.0 m unwalkable, front +1.6 m unwalkable"]]
HORSE RIVER COUNTRY: FAIL
```
