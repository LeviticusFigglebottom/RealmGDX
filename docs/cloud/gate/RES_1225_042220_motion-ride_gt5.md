# Result 1225_042220_motion-ride_gt5 (final, 04:48 UTC, by GT5; 2 of 2)
- taken by GT5, 2026-12-25 04:24 UTC
- branch: claude/prod-motion-ride @ badc8601; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_horse_ride | **red** (exit 2) | 83 | 2.5 | 0 | 1 |
| test_whistle_town | **red** (exit 2) | 1156 | 3.8 | 0 | 1 |



### test_horse_ride: failing lines
```
  [FAIL] CALL :: called from 60 m she comes within call_arrive_m in under 15 s over the ground — 20.0 s, 10.50 m off, refusals { &"slope": 16 }
  [FAIL] PERF :: a ridden tick costs under 100 us — 147.7 us
```

### test_whistle_town: failing lines
```
  [FAIL] COMES :: every whistle with a way brings her -- 60 whistles, 0 without any way for a horse, 5 she did not come to, the longest of the others 32.2 s
  [FAIL] ROUND :: from where she gave up before she comes now -- 17.2 m 6.4 s; 1.1 m 12.6 s; 1.3 m 18.3 s; 17.2 m 40.0 s; 1.1 m 24.8 s; 1.1 m 17.4 s; 
```

### test_whistle_town: where she did not come
```
    NOT COME: he at (37.4, 2.2, 37.6), she from (28.3, 2.5, 54.7) (19 m) looking -1.2: 16.1 m off after 40.0 s; she stands at (25.0, 2.3, 47.9) looking (-0.12, 0.99), refused { &"wall": 2206 }
    NOT COME: he at (58.5, 2.8, 21.4), she from (24.8, 2.3, 37.7) (37 m) looking 1.8: 13.4 m off after 40.0 s; she stands at (45.1, 2.6, 20.2) looking (-0.80, -0.60), refused { &"wall": 1737 }
    NOT COME: he at (23.2, 3.2, -3.3), she from (3.0, 2.5, 38.9) (47 m) looking -1.8: 17.7 m off after 6.3 s; she stands at (14.6, 3.2, 12.2) looking (0.49, -0.87), refused { &"wall": 90 }
    NOT COME: he at (43.9, 2.7, 17.6), she from (96.1, 4.5, 15.1) (52 m) looking -2.8: 33.3 m off after 40.0 s; she stands at (77.1, 3.0, 14.7) looking (1.00, -0.01), refused { &"wall": 1807 }
    NOT COME: he at (52.5, 2.5, 39.4), she from (23.7, 3.0, 11.3) (40 m) looking -3.1: 35.7 m off after 40.0 s; she stands at (30.6, 2.7, 11.2) looking (-0.88, 0.47), refused { &"wall": 2190 }
```

## Notes
- test_ride_pose: not run: green on badc8601, nothing that reaches it changed. 
- **test_horse_ride: 85 of 87. CALL is this commit's: called from 60 m she does not come, after 20 s she still stands 10.5 m off, refused by a slope 16 times (under 15 s is asked); it was green on fa1a0af8, and horse_comes.gd is one of the two files changed since.** PERF, 148 us a ridden tick with 100 allowed, is a time on a slow box with two games beside: a number, no verdict.
- **test_whistle_town: of 60 whistles in the town, none without a way for a horse, she does not come to 5; refused by a wall for 90 to 2206 ticks, and she stands 13 to 36 m off (his place and hers in the lines above). ROUND: of the six places where she used to give up, two still leave her 17.2 m off.** Both plants bite. With the CALL row of test_horse_ride: she finds her way round more often than before, not always.
