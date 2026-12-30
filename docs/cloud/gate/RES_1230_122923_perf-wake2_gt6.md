# Result 1230_122923_perf-wake2_gt6 (complete, by GT6)
- branch: claude/prod-perf-wakediag-2 @ 19f8717b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_wake_probe, 12:32 UTC. **What is not named here is free.**

A diagnosis, no verdict: run twice, alone on the box, one after the other. All WAKEPART lines are quoted whole.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_wake_probe | 19f8717b | pass | 110 | 4.7 | 0 |
| test_wake_probe (second_run) | 19f8717b | pass | 112 | 4.7 | 0 |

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

test_wake_probe (second_run) @ 19f8717b, lines asked for:
```
WAKEPART --- barrow
WAKEPART f17 48 ms  physics 6 process 779  {  }
WAKEPART f20 42 ms  physics 6 process 779  { "H.1355": 32.8 }
WAKEPART f24 103 ms  physics 6 process 779  {  }
WAKEPART f25 55 ms  physics 6 process 779  {  }
WAKEPART f26 83 ms  physics 6 process 779  { "O.184": 19.4, "L.valley_onward.gd": 20.7, "VB.841": 18.7, "V.1241": 18.9, "L.valley_places.gd": 21.5 }
WAKEPART f27 41 ms  physics 6 process 779  {  }
WAKEPART f28 68 ms  physics 6 process 779  { "L.valley_open_sky.gd": 19.0, "W.178": 12.4, "L.road_life.gd": 12.6 }
WAKEPART f29 28 ms  physics 7 process 89  {  }
WAKEPART f40 25 ms  physics 7 process 89  {  }
WAKEPART f46 30 ms  physics 7 process 89  { "L.valley_stories.gd": 6.3 }
WAKEPART f47 33 ms  physics 7 process 89  {  }
WAKEPART longest 103 at frame 24 of 77
WAKEPART --- barrow
WAKEPART f15 41 ms  physics 2 process 139  {  }
WAKEPART f18 41 ms  physics 2 process 139  { "H.1355": 31.2 }
WAKEPART f22 54 ms  physics 2 process 139  {  }
WAKEPART f23 41 ms  physics 2 process 139  { "L.town_life.gd": 12.1 }
WAKEPART f25 54 ms  physics 2 process 139  { "L.valley_open_sky.gd": 14.6, "W.178": 20.6, "L.road_life.gd": 20.6 }
WAKEPART f26 26 ms  physics 2 process 139  {  }
WAKEPART f38 26 ms  physics 2 process 139  { "V.1229": 5.0, "L.valley_places.gd": 5.0 }
WAKEPART f44 30 ms  physics 11 process 51  { "L.valley_stories.gd": 5.9, "L.valley_villains.gd": 4.0 }
WAKEPART f45 41 ms  physics 11 process 51  { "O.184": 4.0, "L.valley_onward.gd": 4.2, "L.valley_places.gd": 5.6 }
WAKEPART f46 25 ms  physics 11 process 51  {  }
WAKEPART f47 35 ms  physics 11 process 51  { "L.town_life.gd": 15.2 }
WAKEPART f53 27 ms  physics 11 process 51  {  }
WAKEPART f68 36 ms  physics 11 process 51  {  }
WAKEPART f70 30 ms  physics 11 process 51  {  }
WAKEPART f71 28 ms  physics 11 process 51  { "L.town_life.gd": 9.7 }
WAKEPART f74 37 ms  physics 11 process 51  {  }
WAKEPART f75 33 ms  physics 11 process 51  {  }
WAKEPART longest 54 at frame 22 of 75
WAKEPART --- barrow
WAKEPART f15 40 ms  physics 5 process 116  {  }
WAKEPART f18 38 ms  physics 5 process 116  { "H.1355": 29.7 }
WAKEPART f22 52 ms  physics 5 process 116  {  }
WAKEPART f40 54 ms  physics 5 process 116  { "L.valley_open_sky.gd": 16.3, "W.178": 17.7, "L.road_life.gd": 17.8 }
WAKEPART f42 33 ms  physics 5 process 116  { "L.valley_stories.gd": 6.5 }
WAKEPART f43 34 ms  physics 5 process 116  {  }
WAKEPART f46 43 ms  physics 5 process 116  { "L.town_life.gd": 14.1 }
WAKEPART f47 27 ms  physics 5 process 116  {  }
WAKEPART f49 30 ms  physics 5 process 116  { "V.1229": 5.8, "L.valley_places.gd": 5.8 }
WAKEPART f50 34 ms  physics 5 process 116  {  }
WAKEPART f71 39 ms  physics 3 process 51  { "VB.841": 11.3, "V.1241": 11.5, "L.valley_places.gd": 12.3 }
WAKEPART longest 54 at frame 40 of 75
WAKEPART --- open
WAKEPART f15 38 ms  physics 2 process 61  {  }
WAKEPART f19 182 ms  physics 2 process 61  {  }
WAKEPART f20 31 ms  physics 2 process 61  {  }
WAKEPART f24 45 ms  physics 2 process 61  { "L.valley_open_sky.gd": 14.2, "V.1229": 4.8, "L.valley_places.gd": 4.8, "W.178": 6.4, "L.road_life.gd": 6.5 }
WAKEPART f27 67 ms  physics 2 process 61  { "O.184": 4.1, "L.valley_onward.gd": 4.2, "VB.841": 16.8, "V.1241": 16.9, "L.valley_places.gd": 19.2 }
WAKEPART f30 29 ms  physics 2 process 61  { "L.town_life.gd": 10.7 }
WAKEPART f43 45 ms  physics 2 process 61  {  }
WAKEPART f50 27 ms  physics 2 process 61  { "L.valley_stories.gd": 6.8 }
WAKEPART f53 97 ms  physics 2 process 61  { "VB.841": 54.7, "V.1241": 54.9, "L.valley_places.gd": 55.5 }
WAKEPART f55 28 ms  physics 14 process 165  { "L.town_life.gd": 13.4 }
WAKEPART longest 182 at frame 19 of 75
WAKEPART --- open
WAKEPART f15 73 ms  physics 3 process 110  {  }
WAKEPART f19 56 ms  physics 3 process 110  {  }
WAKEPART f20 46 ms  physics 3 process 110  { "L.valley_open_sky.gd": 15.0, "W.178": 9.3, "L.road_life.gd": 9.3 }
WAKEPART f31 34 ms  physics 3 process 110  { "W.178": 5.1, "L.road_life.gd": 5.1 }
WAKEPART f34 30 ms  physics 3 process 110  { "V.1229": 8.8, "L.valley_places.gd": 8.9 }
WAKEPART f35 132 ms  physics 3 process 110  { "VB.841": 79.7, "V.1241": 79.8, "L.valley_places.gd": 82.4, "W.178": 8.5, "L.road_life.gd": 8.6 }
WAKEPART f36 30 ms  physics 3 process 110  { "W.178": 9.8, "L.road_life.gd": 9.9 }
WAKEPART f37 44 ms  physics 3 process 110  { "W.178": 7.9, "L.road_life.gd": 8.0, "L.town_life.gd": 9.6 }
WAKEPART f56 30 ms  physics 25 process 125  { "L.valley_stories.gd": 7.0 }
WAKEPART f60 37 ms  physics 25 process 125  { "VB.841": 13.5, "V.1241": 13.6, "L.valley_places.gd": 14.3 }
WAKEPART longest 132 at frame 35 of 75
```
