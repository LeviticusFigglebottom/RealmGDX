# Result 1225_160133_perf-orphans_gt3 (part, 3 to come, 16:33 UTC, by GT3)
- branch: claude/prod-perf-orphans @ 968301049; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_region_close, test_region_far, test_region_pages.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**The planted run is red at another place than the plant:** `LB2 a step did wait with a node in its hand: something was tested []`: here 0 nodes were ever in the hands of a waiting step, at any of the closings (2, 5, 8, 15 s), so on this machine the run tests nothing, planted or not. test_region_left_behind itself: killed for memory (5.6 GB) after 85 s, no verdict; the newer 712f36ba4 asks for it alone (1225_161745), GT3 takes that one. There is no suite test_quit_while_loading in this commit.

1 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 132 | 3.0 | 2 |
| test_region_close | **killed (memory?)** | 570 | 6.1 | 1 |
| test_region_left_behind__planted | **red** | 364 | 5.9 | 2 |

test_region_close:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "" at (60, -680): grain, green round green, 13 buildings, hearthfolk, mixed_forest
region settlement hamlet_2 "" at (-480, -300): timber, street round timber_yard, 8 buildings, hearthfolk, mixed_forest
region settlement hamlet_3 "" at (-180, 560): fish, scatter round well_square, 13 buildings, imperial, karst
QUIT with the world standing
ok   quit 1 with towns in growth: exit code 0
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "" at (60, -680): grain, green round green, 13 buildings, hearthfolk, mixed_forest
region settlement hamlet_2 "" at (-480, -300): timber, street round timber_yard, 8 buildings, hearthfolk, mixed_forest
region settlement hamlet_3 "" at (-180, 560): fish, scatter round well_square, 13 buildings, imperial, karst
```

test_region_left_behind__planted:
```
FAIL LB2 a step did wait with a node in its hand: something was tested  []
REGION LEFT BEHIND: FAIL (1)
```
