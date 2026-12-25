# Result 1225_160133_perf-orphans_gt3 (closed 20:32 UTC, by GT3; NOT RUN here: test_region_close, test_region_far, test_region_pages)

**test_region_close, test_region_far, test_region_pages: never finished by GT3, no verdict, and free.** Set aside for newer work, then the pause of 25 December; ask again on the newest commit if it is still wanted.

- branch: claude/prod-perf-orphans @ 968301049; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside


**The planted run is red at another place than the plant:** `LB2 a step did wait with a node in its hand: something was tested []`: here 0 nodes were ever in the hands of a waiting step, at any of the closings (2, 5, 8, 15 s), so on this machine the run tests nothing, planted or not. test_region_left_behind itself: killed for memory (5.6 GB) after 85 s, no verdict; the newer 712f36ba4 asks for it alone (1225_161745), GT3 takes that one. There is no suite test_quit_while_loading in this commit.

test_region_close: a first run was killed for memory (it starts a second program, 5.3 GB, beside its own): it runs again with nothing beside it.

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
