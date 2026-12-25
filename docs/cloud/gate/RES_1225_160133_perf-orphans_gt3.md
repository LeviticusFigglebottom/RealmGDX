# Result 1225_160133_perf-orphans_gt3 (part, 4 to come, 16:16 UTC, by GT3)
- branch: claude/prod-perf-orphans @ 968301049; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_region_close, test_region_far, test_region_left_behind__planted, test_region_pages.** Whoever takes one of these: name it in your RES file, and it leaves this list.

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 132 | 3.0 | 2 |
| test_region_left_behind | **killed (memory?)** | 85 | 5.6 | 2 |

test_region_left_behind:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "" at (60, -680): grain, green round green, 13 buildings, hearthfolk, mixed_forest
region settlement hamlet_2 "" at (-480, -300): timber, street round timber_yard, 8 buildings, hearthfolk, mixed_forest
region settlement hamlet_3 "" at (-180, 560): fish, scatter round well_square, 13 buildings, imperial, karst
region settlement hamlet_1 "" at (60, -680): grain, green round green, 13 buildings, hearthfolk, mixed_forest
region settlement hamlet_2 "" at (-480, -300): timber, street round timber_yard, 8 buildings, hearthfolk, mixed_forest
region settlement hamlet_3 "" at (-180, 560): fish, scatter round well_square, 13 buildings, imperial, karst
```
