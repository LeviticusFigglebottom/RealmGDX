# Result 1225_041751_perf-ring_gt10 (complete, by GT10)
- branch: claude/prod-perf-ring @ a753bf80; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 04:31 UTC: test_region_far, test_region_safety.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_region_far | a753bf80 | **FAIL** rc=1 | 263 | 5.4 | 0 |
| test_region_safety | a753bf80 | pass | 297 | 4.8 | 0 |
| trace_gt10_far (copy_that_tells_why) | a753bf80 | (green so; no row for seen.py) | 76 | 5.5 | 0 |

**test_region_far** @ a753bf80 (rc=1, 263 s)
```
FAIL right after the build sky stands under the mountains in 256 of 256 directions, and the card stays
FAIL in the frame the card lifts there is land up to the mountains in all 256 directions (open: 256)
REGION FAR: 2 FAILED (35 checks)
```

trace_gt10_far (copy_that_tells_why) @ a753bf80, lines asked for:
```
TRACE launcher in tree false; active_world is the stub true; world is ValleyWorld true; in tree true; he in tree true at (1000000.0, 5.0, 0.0)
TRACE far_land_stands false plants true houses true visuals true pages 0 of 24 jobs 1 todo 23 in dungeon true
TRACE seen at once 256 land_ms 0
TRACE after three frames 256
```
