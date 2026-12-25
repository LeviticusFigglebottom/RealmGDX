# Result 1225_140716_perf-marks3_gt3 (final, 15:10 UTC, by GT3)
- branch: claude/prod-perf-marks3 @ f1cde5b82; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**The turn of a day, run through to "DAY TURN DONE" with nothing beside it** (four cores, no GPU, headless; f1cde5b82). The "killed" and 137 below are the script's own end (day_turn.gd:94 ends its own process), not the box's memory. test_every_script_loads before it: green. **SCRIPT ERROR lines in the whole log: 0.**

From "HOUR 0" on, in the order of the log: every ZZ line of 15 ms or more (50), the LONG lines of 60 ms or more (6), HOUR and TURN. The TURN line of hour 23 stands before HOUR 0, so it is copied here: `TURN 23: 1754 frames within 10 s, middle 9.0, 99th 33.1, longest 44.2 ms`

    HOUR 0 at 148.2 s, a frame of 9.5 ms
    ZZ 17 ms ends before living_clock.gd _advance:405 frame 11112
    ZZ 47 ms ends before valley_economy_news.gd run_daily_pass:566 frame 11112
    ZZ 68 ms ends before living_clock.gd _advance:406 frame 11112
    ZZ 86 ms ends before living_clock.gd pump:270 frame 11112
    LONG at 148.2 s (0.000 h) 111.0 ms; clock: -; living_clock.gd 87; living_valley.gd 9; between the picture and the step (the wait for the screen, input) 1; rig_actor.gd (step) 1; region_pager.gd 1
    ZZ 33 ms ends before war_places.gd of_world:258 frame 11113
    ZZ 38 ms ends before valley_places.gd ensure_plan:191 frame 11113
    ZZ 42 ms ends before valley_hamlets.gd place_between:177 frame 11113
    ZZ 43 ms ends before valley_hamlets.gd _post:309 frame 11113
    ZZ 46 ms ends before valley_hamlets.gd on_valley_tick:114 frame 11113
    ZZ 63 ms ends before valley_hamlets.gd on_valley_tick:116 frame 11113
    ZZ 127 ms ends before living_valley.gd _process:2249 frame 11113
    ZZ 30 ms ends before wayside_life.gd _read_facts:253 frame 11113
    ZZ 35 ms ends before wayside_life.gd world_facts:192 frame 11113
    ZZ 35 ms ends before wayside_life.gd scenes_now:262 frame 11113
    ZZ 62 ms ends before wayside_life.gd interact_candidates:341 frame 11113
    ZZ 68 ms ends before valley_life.gd candidates:123 frame 11113
    ZZ 68 ms ends before living_valley.gd interact_candidates:3571 frame 11113
    ZZ 71 ms ends before living_valley.gd interact_target:3627 frame 11113
    ZZ 72 ms ends before living_valley.gd key_use:3655 frame 11113
    ZZ 73 ms ends before valley_hud.gd _process:1218 frame 11113
    LONG at 148.3 s (0.001 h) 238.8 ms; clock: ingest 0.9; living_valley.gd 140; valley_hud.gd 73; valley_band_view.gd 8; the engine before the nodes 3; region_pager.gd 1; rig_actor.gd (step) 1
    ZZ 37 ms ends before quest_director.gd situation_places:1622 frame 11115
    ZZ 77 ms ends before living_clock.gd _sync_quests:536 frame 11115
    ZZ 83 ms ends before living_clock.gd _run_job:509 frame 11115
    ZZ 83 ms ends before living_clock.gd pump:270 frame 11115
    LONG at 148.6 s (0.003 h) 121.7 ms; clock: quests 83.4; living_clock.gd 83; valley_hud.gd 9; living_valley.gd 8; valley_band_view.gd 8; region_pager.gd 1; rig_actor.gd (step) 1
    ZZ 32 ms ends before living_valley.gd _process:2249 frame 11119
    LONG at 148.8 s (0.005 h) 65.9 ms; clock: quests 7.2; living_valley.gd 46; living_clock.gd 7
    ZZ 172 ms ends before living_valley.gd _refresh_orchestrator_context:1578 frame 11137
    ZZ 26 ms ends before living_valley.gd _refresh_orchestrator_context:1579 frame 11137
    ZZ 903 ms ends before valley_deeds_presenter.gd tick:1193 frame 11137
    ZZ 903 ms ends before living_valley.gd _process:2253 frame 11137
    LONG at 149.3 s (0.012 h) 972.6 ms; clock: realm_collectors 4.2; living_valley.gd 920; between the picture and the step (the wait for the screen, input) 12; rig_actor.gd (step) 9; valley_hud.gd 8; valley_band_view.gd 6; living_clock.gd 4; region_pager.gd 1
    ZZ 17 ms ends before living_valley.gd _process:2249 frame 11146
    ZZ 17 ms ends before living_valley.gd _process:2249 frame 11220
    ZZ 39 ms ends before road_life.gd parties_near:187 frame 11249
    ZZ 57 ms ends before road_life.gd on_valley_tick:155 frame 11249
    ZZ 61 ms ends before living_valley.gd _process:2249 frame 11249
    LONG at 151.9 s (0.034 h) 85.8 ms; clock: -; living_valley.gd 68; valley_grounded_props.gd 2; InputPromptLive 1; region_pager.gd 1
    ZZ 15 ms ends before living_valley.gd _process:2249 frame 11283
    ZZ 26 ms ends before living_valley.gd _process:2249 frame 11368
    ZZ 16 ms ends before living_valley.gd _process:2249 frame 11434
    ZZ 15 ms ends before valley_hud.gd _process:1218 frame 11463
    ZZ 17 ms ends before living_valley.gd _process:2249 frame 11510
    ZZ 15 ms ends before living_valley.gd _process:2249 frame 11580
    ZZ 16 ms ends before living_valley.gd _process:2249 frame 11745
    ZZ 16 ms ends before living_valley.gd _process:2249 frame 11791
    ZZ 17 ms ends before road_life.gd on_valley_tick:155 frame 11838
    ZZ 22 ms ends before living_valley.gd _process:2249 frame 11838
    ZZ 15 ms ends before living_valley.gd _process:2249 frame 11866
    ZZ 16 ms ends before living_valley.gd _process:2249 frame 11948
    ZZ 15 ms ends before living_valley.gd _process:2249 frame 12028
    ZZ 15 ms ends before road_life.gd on_valley_tick:155 frame 12520
    ZZ 19 ms ends before living_valley.gd _process:2249 frame 12520
    ZZ 19 ms ends before living_valley.gd _process:2249 frame 12635
    TURN 23: 1754 frames within 10 s, middle 9.0, 99th 33.1, longest 44.2 ms
    TURN 0: 1588 frames within 10 s, middle 8.9, 99th 43.1, longest 972.6 ms
    DAY TURN DONE

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| day_turn | **killed (memory?)** | 385 | 0.0 | 0 |
| test_every_script_loads | PASS | 147 | 3.3 | 1 |

day_turn:
```
ZZ 12 ms ends before valley_band_view.gd tick_focus:138 frame 12473
ZZ 12 ms ends before valley_band_view.gd _process:113 frame 12473
LONG at 167.6 s (0.245 h) 43.6 ms; clock: -; valley_hud.gd 13; valley_band_view.gd 13; living_valley.gd 8; rig_actor.gd (step) 2
ZZ 15 ms ends before road_life.gd on_valley_tick:155 frame 12520
ZZ 19 ms ends before living_valley.gd _process:2249 frame 12520
LONG at 168.2 s (0.253 h) 34.0 ms; clock: -; living_valley.gd 25; valley_grounded_props.gd 2; region_pager.gd 1
ZZ 14 ms ends before living_valley.gd _process:2249 frame 12541
ZZ 19 ms ends before living_valley.gd _process:2249 frame 12635
TURN 23: 1754 frames within 10 s, middle 9.0, 99th 33.1, longest 44.2 ms
TURN 0: 1588 frames within 10 s, middle 8.9, 99th 43.1, longest 972.6 ms
DAY TURN DONE
/home/user/w/day_turn.sh: line 3:  6094 Killed                  REALM_REGION=1 timeout 1500 $G --headless --path game --script res://tools/perf/day_turn.gd -- normalprio out=$W/out --saves-root=$W/s --prefs-dir=$W/p x=-383 z=232
```
