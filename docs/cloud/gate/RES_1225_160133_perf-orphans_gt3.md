# Result 1225_160133_perf-orphans_gt3 (part, 4 to come, 16:21 UTC, by GT3)
- branch: claude/prod-perf-orphans @ 968301049; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_region_close, test_region_far, test_region_left_behind, test_region_pages.** Whoever takes one of these: name it in your RES file, and it leaves this list.

test_region_left_behind: a first run was killed for memory by GT3's box after 85 s (5.6 GB): no verdict, it runs again with room. There is no suite test_quit_while_loading in this commit.

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 132 | 3.0 | 2 |
| test_region_left_behind__planted | **red** | 364 | 5.9 | 2 |

test_region_left_behind__planted:
```
FAIL LB2 a step did wait with a node in its hand: something was tested  []
REGION LEFT BEHIND: FAIL (1)
```
