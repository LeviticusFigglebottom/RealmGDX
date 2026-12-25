# Result 1225_064122_motion-final_gt6 (complete, by GT6)
- branch: claude/prod-motion-ride @ 7707490c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

taken by GT6: suites test_every_script_loads, test_horse_ride, test_ride_beats_running, test_saddle_pass, 06:42 UTC. **What is not named here is free.**

**All four green. test_ride_beats_running 9 of 9, for the first time on this box:** the mare 203 s, on foot 394 s; on 303d042e it was 225 against 393 with one red row, 10.9 m off the road.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 7707490c | pass | 116 | 3.0 | 0 |
| test_horse_ride | 7707490c | pass | 40 | 3.0 | 0 |
| test_ride_beats_running | 7707490c | pass | 700 | 4.6 | 0 |
| test_saddle_pass [--fixed-fps 60] | 7707490c | pass | 140 | 3.0 | 0 |

