# Result 1230_122250_perf-wake_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-perf-wakediag @ 2e55ac22; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 0 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_wake_probe, 12:23 UTC. **What is not named here is free.**

A diagnosis, no verdict: run twice, alone on the box, one after the other. All WAKEPART lines are quoted whole.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_wake_probe | 2e55ac22 | pass | 112 | 4.6 | 0 |

test_wake_probe @ 2e55ac22, lines asked for:
```
WAKEPART --- barrow
WAKEPART f16 43 ms  physics 2 process 782  {  }
WAKEPART f17 17 ms  physics 2 process 782  {  }
WAKEPART f18 114 ms  physics 2 process 782  { "pages._dress_orchestrator": 32.4, "A.wildlife": 4.5, "p.2398": 8.8 }
WAKEPART f19 124 ms  physics 2 process 782  { "pages._dress_orchestrator": 47.9, "p.2389": 4.1, "L.valley_open_sky.gd": 20.9, "L.road_life.gd": 13.6, "p.2393": 40.2, "p.2398": 6.2 }
WAKEPART f20 39 ms  physics 3 process 118  { "pages._fill_orchestrator_pages": 10.0, "A.wildlife": 4.6, "p.2398": 6.1 }
WAKEPART f21 34 ms  physics 3 process 118  { "A.wildlife": 14.3, "p.2398": 16.6 }
WAKEPART f22 65 ms  physics 3 process 118  { "L.valley_onward.gd": 16.5, "L.valley_places.gd": 16.4, "p.2393": 36.2, "p.2398": 5.0, "p.2400": 6.3 }
WAKEPART f25 28 ms  physics 3 process 118  { "L.valley_places.gd": 4.4, "p.2393": 10.1 }
WAKEPART f58 26 ms  physics 3 process 118  { "p.2400": 10.9 }
WAKEPART longest 124 at frame 19 of 76
WAKEPART --- barrow
WAKEPART f15 45 ms  physics 3 process 160  {  }
WAKEPART f16 14 ms  physics 3 process 160  {  }
WAKEPART f17 90 ms  physics 3 process 160  { "pages._dress_orchestrator": 28.1, "p.2398": 4.2 }
WAKEPART f18 67 ms  physics 3 process 160  { "pages._dress_orchestrator": 35.9 }
WAKEPART f19 85 ms  physics 3 process 160  { "pages._fill_orchestrator_pages": 15.0, "L.valley_open_sky.gd": 20.9, "L.road_life.gd": 22.6, "p.2393": 47.6 }
WAKEPART f20 34 ms  physics 3 process 160  { "L.valley_places.gd": 4.2, "p.2393": 11.0, "p.2400": 4.7 }
WAKEPART longest 90 at frame 17 of 75
WAKEPART --- barrow
WAKEPART f15 41 ms  physics 10 process 83  {  }
WAKEPART f16 16 ms  physics 10 process 140  {  }
WAKEPART f17 113 ms  physics 10 process 140  { "pages._dress_orchestrator": 34.7, "p.2389": 4.7, "p.2390": 4.3, "p.2398": 5.1 }
WAKEPART f18 67 ms  physics 10 process 140  { "pages._dress_orchestrator": 38.1, "p.2398": 4.7 }
WAKEPART f19 29 ms  physics 10 process 140  { "pages._fill_orchestrator_pages": 11.1 }
WAKEPART f24 61 ms  physics 10 process 140  { "L.valley_open_sky.gd": 17.5, "L.road_life.gd": 18.4, "p.2393": 41.3 }
WAKEPART f25 28 ms  physics 10 process 140  {  }
WAKEPART f26 33 ms  physics 10 process 140  { "p.2393": 9.1, "p.2400": 4.2 }
WAKEPART f29 32 ms  physics 10 process 140  { "L.town_life.gd": 9.7, "p.2393": 10.8 }
WAKEPART f36 38 ms  physics 10 process 140  { "L.valley_places.gd": 6.1, "p.2393": 11.2 }
WAKEPART longest 113 at frame 17 of 75
WAKEPART --- open
WAKEPART f15 34 ms  physics 7 process 104  {  }
WAKEPART f17 117 ms  physics 7 process 104  { "p.2393": 4.8, "A.residents.valley": 63.4, "A.residents": 63.8, "p.2398": 66.2 }
WAKEPART f23 32 ms  physics 9 process 121  { "L.valley_open_sky.gd": 14.5, "L.road_life.gd": 4.8, "p.2393": 22.8 }
WAKEPART f26 41 ms  physics 9 process 121  { "L.valley_onward.gd": 9.0, "L.valley_places.gd": 13.6, "p.2393": 26.7 }
WAKEPART f34 27 ms  physics 9 process 121  {  }
WAKEPART f61 39 ms  physics 9 process 121  { "L.valley_places.gd": 17.3, "p.2393": 20.8, "p.2400": 8.2 }
WAKEPART longest 117 at frame 17 of 75
WAKEPART --- open
WAKEPART f15 37 ms  physics 25 process 66  {  }
WAKEPART f17 45 ms  physics 25 process 66  { "p.2398": 4.5 }
WAKEPART f18 29 ms  physics 25 process 66  {  }
WAKEPART f34 137 ms  physics 25 process 66  { "L.valley_onward.gd": 4.9, "L.valley_open_sky.gd": 17.7, "L.valley_places.gd": 76.0, "L.road_life.gd": 7.7, "p.2393": 114.5, "p.2400": 5.5 }
WAKEPART f36 27 ms  physics 25 process 66  { "L.town_life.gd": 10.9, "p.2393": 13.2 }
WAKEPART f70 82 ms  physics 15 process 130  { "L.valley_places.gd": 18.1, "p.2393": 22.5, "p.2398": 4.1, "p.2400": 12.4 }
WAKEPART longest 137 at frame 34 of 75
```
