# Result 1225_040651_motion-ride_gt3 (part, 1 to come, 04:18 UTC, by GT3)
- branch: claude/prod-motion-ride @ fa1a0af87; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_whistle_town.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_horse_ride: 87 of 87.** The gap beside the post and the braking before the house are right now.

**test_ride_pose: 48 of 49, much nearer.** No arm is stretched up any more. Left is "his hands are on pommel and cantle until his feet are down", 1.293 m off at the worst: both hands hold to the end but for the last few frames. Traced (run2_traced): the far hand (l) is within 0.04 m of the pommel to f27, then 0.09, 0.23, 0.45, 0.74, 1.03, 1.29 (f28 to f34), its shoulder 0.53 to 0.56 m off as it goes; the near hand (r) is on pommel or cantle to f30, then 0.14, 0.36, 0.64, 0.94 (f31 to f34). On 9eb311342 the far one was torn off at f17. So either `hold` ends two to six frames before the row stops asking, or the row should stop asking at f28.

**test_we_horse_keys: 28 of 30,** the ride green; the two HOLLOW rows are the old ones (see RES_1225_034815_motion-ride_gt3).

1 pass, 3 not; SCRIPT ERROR lines 0; leaks at exit: test_we_horse_keys

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_horse_ride | PASS | 43 | 2.5 | 1 |
| test_ride_pose | **red** | 39 | 2.5 | 1 |
| test_ride_pose.run2_traced | **red** | 39 | 2.5 | 2 |
| test_we_horse_keys | **red** | 332 | 4.0 | 1 |

test_ride_pose:
```
  [FAIL] DISMOUNT :: his hands are on pommel and cantle until his feet are down — 38 ticks, 1.293 m off at the worst
```

test_ride_pose.run2_traced:
```
  [FAIL] DISMOUNT :: his hands are on pommel and cantle until his feet are down — 38 ticks, 1.293 m off at the worst
```

test_we_horse_keys:
```
  [FAIL] HOLLOW :: in the hollow the key hunts, and says the licence covers it -- [@interact] Read the tracks in Stag Hollow (your licence covers it)
  [FAIL] HOLLOW :: a deer falls to him, and it is no deed -- 0 pieces, deeds 1 -> 1
```
