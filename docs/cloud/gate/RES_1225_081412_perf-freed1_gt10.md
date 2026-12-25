# Result 1225_081412_perf-freed1_gt10 (part, 1 to come, by GT10)
- branch: claude/prod-perf-freed @ 960e7c32; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 08:20 UTC: test_region_far, test_region_stream_cost, test_ways_ridden.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_region_far | 960e7c32 | **FAIL** rc=-15 | 26 | 2.9 | 0 |
| test_region_stream_cost | 960e7c32 | pass | 416 | 5.9 | 0 |

**test_region_far** @ 960e7c32 (rc=-15, 26 s)
```
... last lines:
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

```
