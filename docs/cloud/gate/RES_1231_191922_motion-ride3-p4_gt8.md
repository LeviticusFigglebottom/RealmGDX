# Result 1231_191922_motion-ride3-p4_gt8 (part, 2 to come, 20:08 UTC, by GT8)
- branch: claude/prod-motion-p4@37c17bf1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_ride_pose | PASS | 0 | 51 | 0 | 1 |
| test_walk_smooth | **FAIL** | 5 | 1180 | 0 | 0 |

**test_ride_pose** (rc=0, 51 s)
```
SUMMARY 63/63
```

**test_walk_smooth** (rc=5, 1180 s)
```
  [FAIL] crowds@60 Belorgard on foot 33-60 m feet -- the standing foot moves at 0.26 of the body's speed, 0 frames a foot jumps
  [FAIL] crowds@144 rows -- no measurement came back: Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [FAIL] hamlet@30 rows -- no measurement came back: Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [FAIL] hamlet@60 rows -- no measurement came back: Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [FAIL] hamlet@144 rows -- no measurement came back: Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
== test_walk_smooth: 393 passed, 5 failed ==
```

**Taken by GT8, 19:20 UTC: test_walk_smooth, test_ride_smooth, test_ride_pose.** What is not named here is free.

**test_walk_smooth: a red of its hamlet rows alone ("no measurement came back", "Killed") is memory on my box, no verdict.** The suite starts games of its own beside mine. The hamlet part runs once more by itself: the row `test_walk_smooth_only_hamlet_alone`. test_ride_smooth was killed the same way once and runs again.

