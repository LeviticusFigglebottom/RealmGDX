# Result 1224_213831_country-pt3_gt10 (complete, by GT10)
- branch: claude/pc-country-pt3 @ bff5aa4f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 4

**Taken by GT10, 21:40 UTC: test_projectile_aim, test_cloak_falls, test_shoulder_closed, test_hand_grip, test_saddle_fight, test_throwing.** What is not named here is free.

**test_throwing, one row red in three runs of three (two of the suite, one of a copy): "REST he can take it up".** The key is the horse's, not the javelin's. A copy of the test that prints the target (local, not in git) says: `horses:own_knight`, "untie", 1.14 m off at 140 degrees from where he looks; the javelin lies 0.6 m off, straight behind him by the same reckoning (180 degrees), because the test sets him down beside it and does not turn him. InteractPick goes mostly by the angle, so the tied horse wins. In play he would have to look at the javelin; the horse is simply tied where the test throws. Whether the test should turn him, or a thing at his feet should win, is the lane's to say. The row "parent_playtest3" tells whether the horse stood there before the merge.

**The parent 8e62a8a1 (claude/pc-playtest3) is green, 21 of 21, so the row comes with the join:** in the country's tree the player's horse is tied, or allowed as a target, where the test throws. Not run on the other parent f78f5492.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_projectile_aim | bff5aa4f | pass | 58 | 2.5 | 0 |
| test_hand_grip [--fixed-fps 60] | bff5aa4f | pass | 84 | 2.6 | 0 |
| test_saddle_fight [--fixed-fps 60] | bff5aa4f | pass | 105 | 2.5 | 0 |
| test_throwing [--fixed-fps 60] | bff5aa4f | **FAIL** rc=1 | 246 | 3.8 | 0 |
| test_cloak_falls [--fixed-fps 60] | bff5aa4f | pass | 57 | 2.6 | 0 |
| test_shoulder_closed | bff5aa4f | pass | 530 | 2.7 | 0 |
| test_throwing (again) [--fixed-fps 60] | bff5aa4f | **FAIL** rc=1 | 183 | 3.9 | 0 |
| trace_gt10_throwing (copy_that_prints_the_target) [--fixed-fps 60] | bff5aa4f | **FAIL** rc=1 | 191 | 3.8 | 0 |
| test_throwing (parent_playtest3) [--fixed-fps 60] | 8e62a8a1 | pass | 118 | 3.2 | 0 |

**test_throwing [--fixed-fps 60]** @ bff5aa4f (rc=1, 246 s)
```
CHECK FAIL REST he can take it up life
TEST throwing FAIL (21 checks, 1 failed)
```

**test_throwing (again) [--fixed-fps 60]** @ bff5aa4f (rc=1, 183 s)
```
CHECK FAIL REST he can take it up life
TEST throwing FAIL (21 checks, 1 failed)
```

**trace_gt10_throwing (copy_that_prints_the_target) [--fixed-fps 60]** @ bff5aa4f (rc=1, 191 s)
```
CHECK FAIL REST he can take it up life
TEST throwing FAIL (21 checks, 1 failed)
```

trace_gt10_throwing (copy_that_prints_the_target) [--fixed-fps 60] @ bff5aa4f, lines asked for:
```
TRACE target { "id": "horses:own_knight", "pos": (30.60004, 2.430027, 27.00596), "reach": 1.9, "fixed": true, "what": "untie", "horse": "own_knight", "kind": "life", "provider": "horses", "distance_m": 1.13716053962708, "angle_deg": 139.604870711943, "score": 138.427833949705 } heap at (31.337, 2.452, 27.272) he (31.337, 2.430027, 27.872)
```
