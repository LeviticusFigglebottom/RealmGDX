# Result 1225_110642_perf-roads1_gt4 (final)
- branch: claude/prod-perf-roads; run on 2d9c8970; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 3 pass, 1 not green; SCRIPT ERROR 0

**test_road_life_journey, 21 of 24.** Read from the code and the rows, not proved by a second run:
- **RJ21, the new row (a storm comes up):** 476 numbers are drawn in the frame that turns, 316 before it; allowed are 4 a road, 144. `_draw_ahead` has 1 ms of the clock a frame (`AHEAD_US`) and one second beforehand (`AHEAD_S`): on this box, with a journey beside it, a second holds few frames, so the drawing is not finished when the facts turn. A budget by frames of the game (some draws a frame) would not hang on the machine. Its plant shows nothing (0): the turn back to "clear" finds the roads of the clear sky drawn already, from before the storm, so there is nothing to draw at once. Plant on a weather that has not been yet.
- **RJ8, "the party stops while it is talked to [shelter]"**, and perhaps **RJ5 (one body popped up in plain view)**: the party is on its way to shelter, as from the storm that RJ21 has just called up. Both rows were green for GT3 and GT5 last night, before RJ21 stood in front of them. Let RJ21 come last, or wait until the weather's own sky is back.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_road_life_model | - | PASS | 58 | 2.9 | 0 | - | 2d9c8970 |
| test_every_script_loads | - | PASS | 147 | 2.9 | 0 | - | 2d9c8970 |
| test_road_routes | - | PASS | 4 | 0 | 0 | - | 2d9c8970 |
| test_road_life_journey | - | RED (exit 1) | 584 | 4.2 | 0 | 1427 | 2d9c8970 |

test_road_life_journey, the failing lines:
```
FAIL RJ21 a storm comes up: 476 numbers drawn in the frame that turns, 316 before it; planted, nothing drawn ahead, 0
FAIL RJ5 no body appeared in plain view near the player  [popped 1, deferred 4]
FAIL RJ8 the party stops while it is talked to  [shelter]
ROADLIFE JOURNEY: 21/24 passed
```
