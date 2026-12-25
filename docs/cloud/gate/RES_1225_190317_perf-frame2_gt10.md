# Result 1225_190317_perf-frame2_gt10 (complete, by GT10)
- branch: claude/prod-perf-frame2 @ 5d57ba60; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **9 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 5

**Taken by GT10, 19:20 UTC: test_every_script_loads, test_town_nav, test_frame_asks (and -- --planted), test_walk_round_live, test_wayside_journey.** Free: test_dg_alive_walls_e2e, test_n_mixed_week_e2e, test_road_breaks, test_hand_bars and whatever stands after them; I take them when these are done.

**And from 19:27 UTC the rest: test_road_breaks, test_hand_bars, test_dg_alive_walls_e2e, test_n_mixed_week_e2e** (that last one takes half an hour).

**test_frame_asks finds its planted fault (the one red row); all else so far is green.**

**All ten green, test_n_mixed_week_e2e too (1881 s).**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 5d57ba60 | pass | 143 | 3.2 | 0 |
| test_town_nav | 5d57ba60 | pass | 4 | 0.1 | 0 |
| test_frame_asks | 5d57ba60 | pass | 40 | 3.1 | 0 |
| test_frame_asks -- --planted | 5d57ba60 | **FAIL** rc=1 | 38 | 3.1 | 0 |
| test_walk_round_live | 5d57ba60 | pass | 167 | 4.3 | 0 |
| test_wayside_journey | 5d57ba60 | pass | 580 | 4.2 | 0 |
| test_road_breaks | 5d57ba60 | pass | 46 | 3.1 | 0 |
| test_hand_bars | 5d57ba60 | pass | 2 | 0.0 | 0 |
| test_dg_alive_walls_e2e | 5d57ba60 | pass | 215 | 5.1 | 0 |
| test_n_mixed_week_e2e [--fixed-fps 60] | 5d57ba60 | pass | 1881 | 5.2 | 0 |

**test_frame_asks -- --planted** @ 5d57ba60 (rc=1, 38 s)
```
FAIL FA1 16 sets of gear, 2 fight; told wrong: ["{ \"saddle\": \"war_saddle\" }", "{ \"saddle\": \"war_saddle\" }"]
FRAME ASKS: FAIL (1)
```
