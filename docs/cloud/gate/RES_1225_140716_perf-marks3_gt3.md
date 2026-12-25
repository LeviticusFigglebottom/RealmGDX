# Result 1225_140716_perf-marks3_gt3 (part, 1 to come, 15:09 UTC, by GT3)
- branch: claude/prod-perf-marks3 @ f1cde5b82; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: day_turn.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**Taken whole by GT3: every_script_loads, then the turn of a day with nothing beside it (when the comparison of 1225_133000 is through).**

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
