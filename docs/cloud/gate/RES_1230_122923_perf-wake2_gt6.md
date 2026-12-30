# Result 1230_122923_perf-wake2_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-perf-wakediag-2 @ 19f8717b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 0 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_wake_probe, 12:32 UTC. **What is not named here is free.**

A diagnosis, no verdict: run twice, alone on the box, one after the other. All WAKEPART lines are quoted whole.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_wake_probe | 19f8717b | pass | 110 | 4.7 | 0 |

test_wake_probe @ 19f8717b, lines asked for:
```
WAKEPART --- barrow
WAKEPART f17 40 ms  physics 3 process 793  {  }
WAKEPART f20 41 ms  physics 3 process 793  { "H.1355": 33.4 }
WAKEPART f24 71 ms  physics 3 process 793  {  }
WAKEPART f25 59 ms  physics 3 process 793  { "L.valley_open_sky.gd": 15.5, "W.178": 10.3, "L.road_life.gd": 10.4 }
WAKEPART f27 28 ms  physics 3 process 793  {  }
WAKEPART f28 63 ms  physics 3 process 793  { "O.184": 14.0, "L.valley_onward.gd": 15.1, "VB.841": 11.8, "V.1241": 11.9, "L.valley_places.gd": 14.1 }
WAKEPART f33 28 ms  physics 3 process 793  { "V.1229": 5.4, "L.valley_places.gd": 5.5 }
WAKEPART f49 26 ms  physics 7 process 65  {  }
WAKEPART f56 28 ms  physics 7 process 65  { "L.valley_stories.gd": 6.1, "L.valley_villains.gd": 5.0 }
WAKEPART f57 31 ms  physics 7 process 65  {  }
WAKEPART longest 71 at frame 24 of 77
WAKEPART --- barrow
WAKEPART f15 45 ms  physics 9 process 123  {  }
WAKEPART f18 43 ms  physics 9 process 123  { "H.1355": 33.3 }
WAKEPART f22 80 ms  physics 9 process 123  {  }
WAKEPART f23 28 ms  physics 9 process 123  {  }
WAKEPART f24 54 ms  physics 9 process 123  { "L.valley_open_sky.gd": 15.2, "W.178": 17.7, "L.road_life.gd": 17.8 }
WAKEPART f27 42 ms  physics 9 process 123  { "L.valley_places.gd": 4.3, "L.town_life.gd": 11.6 }
WAKEPART f60 25 ms  physics 9 process 123  { "L.valley_stories.gd": 5.3 }
WAKEPART f62 41 ms  physics 9 process 123  { "L.town_life.gd": 11.9 }
WAKEPART longest 80 at frame 22 of 75
WAKEPART --- barrow
WAKEPART f15 43 ms  physics 8 process 64  {  }
WAKEPART f18 37 ms  physics 8 process 64  { "H.1355": 28.6 }
WAKEPART f22 53 ms  physics 8 process 64  {  }
WAKEPART f23 28 ms  physics 8 process 64  {  }
WAKEPART f30 58 ms  physics 8 process 64  { "L.valley_open_sky.gd": 14.3, "W.178": 17.7, "L.road_life.gd": 17.7 }
WAKEPART f33 52 ms  physics 9 process 126  { "L.town_life.gd": 9.8 }
WAKEPART f64 27 ms  physics 9 process 126  { "L.valley_stories.gd": 6.2 }
WAKEPART f65 28 ms  physics 9 process 126  {  }
WAKEPART f66 58 ms  physics 9 process 126  { "VB.841": 12.5, "V.1241": 12.7, "L.valley_places.gd": 13.5, "L.town_life.gd": 12.7 }
WAKEPART f67 26 ms  physics 9 process 126  {  }
WAKEPART longest 58 at frame 66 of 75
WAKEPART --- open
WAKEPART f15 40 ms  physics 7 process 84  {  }
WAKEPART f19 134 ms  physics 7 process 84  {  }
WAKEPART f20 57 ms  physics 7 process 84  { "L.valley_open_sky.gd": 14.2, "W.178": 5.2, "L.road_life.gd": 5.3, "L.valley_stories.gd": 5.5 }
WAKEPART f21 86 ms  physics 7 process 84  { "O.184": 6.7, "L.valley_onward.gd": 6.8, "VB.841": 33.9, "V.1241": 34.1, "L.valley_places.gd": 36.6, "L.town_life.gd": 10.4 }
WAKEPART f23 35 ms  physics 7 process 84  {  }
WAKEPART f24 40 ms  physics 7 process 84  {  }
WAKEPART f54 50 ms  physics 12 process 124  { "VB.841": 16.1, "V.1241": 16.2, "L.valley_places.gd": 16.9, "L.town_life.gd": 8.7 }
WAKEPART f66 35 ms  physics 12 process 124  {  }
WAKEPART longest 134 at frame 19 of 75
WAKEPART --- open
WAKEPART f15 41 ms  physics 3 process 96  {  }
WAKEPART f19 57 ms  physics 3 process 96  {  }
WAKEPART f20 85 ms  physics 3 process 96  { "VB.841": 44.1, "V.1241": 44.2, "L.valley_places.gd": 46.5, "L.town_life.gd": 8.5 }
WAKEPART f29 33 ms  physics 3 process 96  { "L.valley_open_sky.gd": 14.3, "W.178": 5.6, "L.road_life.gd": 5.6 }
WAKEPART f38 43 ms  physics 3 process 96  {  }
WAKEPART f42 26 ms  physics 3 process 96  { "L.valley_stories.gd": 5.6 }
WAKEPART f48 53 ms  physics 4 process 79  { "VB.841": 16.8, "V.1241": 16.9, "L.valley_places.gd": 17.5, "L.town_life.gd": 8.8 }
WAKEPART longest 85 at frame 20 of 75
```
