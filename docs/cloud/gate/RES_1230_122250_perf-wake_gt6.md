# Result 1230_122250_perf-wake_gt6 (complete, by GT6)
- branch: claude/prod-perf-wakediag @ 2e55ac22; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_wake_probe, 12:23 UTC. **What is not named here is free.**

A diagnosis, no verdict: run twice, alone on the box, one after the other. All WAKEPART lines are quoted whole.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_wake_probe | 2e55ac22 | pass | 112 | 4.6 | 0 |
| test_wake_probe (second_run) | 2e55ac22 | pass | 112 | 4.6 | 0 |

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

test_wake_probe (second_run) @ 2e55ac22, lines asked for:
```
WAKEPART --- barrow
WAKEPART f16 45 ms  physics 5 process 864  {  }
WAKEPART f17 20 ms  physics 5 process 864  { "leave.weather": 4.0 }
WAKEPART f18 123 ms  physics 3 process 114  { "pages._dress_orchestrator": 37.1, "p.2389": 4.3, "p.2393": 4.3, "A.wildlife": 4.3, "p.2398": 8.1 }
WAKEPART f19 72 ms  physics 3 process 114  { "pages._dress_orchestrator": 39.3 }
WAKEPART f20 83 ms  physics 3 process 114  { "pages._fill_orchestrator_pages": 11.4, "L.valley_open_sky.gd": 17.7, "L.road_life.gd": 14.4, "p.2393": 37.6, "A.wildlife": 8.8, "p.2398": 10.3 }
WAKEPART f25 62 ms  physics 3 process 114  { "L.valley_onward.gd": 17.5, "L.valley_places.gd": 13.8, "p.2393": 35.0, "p.2400": 5.7 }
WAKEPART f28 29 ms  physics 3 process 114  { "L.valley_places.gd": 5.6, "p.2393": 11.8 }
WAKEPART f36 29 ms  physics 3 process 114  { "A.wildlife": 10.9, "p.2398": 13.1 }
WAKEPART f52 30 ms  physics 3 process 114  { "L.valley_stories.gd": 6.7, "p.2393": 15.8 }
WAKEPART f53 31 ms  physics 3 process 114  { "p.2393": 5.2, "p.2400": 11.2 }
WAKEPART longest 123 at frame 18 of 76
WAKEPART --- barrow
WAKEPART f4 31 ms  physics 6 process 75  {  }
WAKEPART f14 43 ms  physics 6 process 75  {  }
WAKEPART f15 13 ms  physics 6 process 75  {  }
WAKEPART f16 106 ms  physics 6 process 75  { "pages._dress_orchestrator": 31.8, "p.2398": 6.1 }
WAKEPART f17 69 ms  physics 6 process 75  { "pages._dress_orchestrator": 44.7 }
WAKEPART f18 40 ms  physics 10 process 162  { "pages._fill_orchestrator_pages": 14.7 }
WAKEPART f19 43 ms  physics 10 process 162  { "L.valley_places.gd": 4.1, "L.town_life.gd": 10.3, "p.2393": 20.6, "p.2400": 4.6 }
WAKEPART f22 49 ms  physics 10 process 162  { "L.valley_open_sky.gd": 14.3, "L.road_life.gd": 17.4, "p.2393": 34.5 }
WAKEPART f29 27 ms  physics 10 process 162  {  }
WAKEPART f51 37 ms  physics 10 process 162  { "L.town_life.gd": 12.4, "p.2393": 15.8, "p.2400": 10.4 }
WAKEPART longest 106 at frame 16 of 74
WAKEPART --- barrow
WAKEPART f15 43 ms  physics 4 process 180  {  }
WAKEPART f16 15 ms  physics 4 process 180  {  }
WAKEPART f17 86 ms  physics 4 process 180  { "pages._dress_orchestrator": 29.7, "p.2398": 4.3 }
WAKEPART f18 56 ms  physics 4 process 180  { "pages._dress_orchestrator": 33.8 }
WAKEPART f19 50 ms  physics 4 process 180  { "pages._fill_orchestrator_pages": 7.5, "L.town_life.gd": 10.6, "p.2393": 18.4 }
WAKEPART f20 51 ms  physics 4 process 180  { "L.valley_open_sky.gd": 12.5, "L.road_life.gd": 17.9, "p.2393": 34.6 }
WAKEPART f43 32 ms  physics 7 process 78  { "L.valley_stories.gd": 7.9, "p.2393": 14.5 }
WAKEPART f49 37 ms  physics 7 process 78  { "L.town_life.gd": 11.3, "p.2393": 14.5, "p.2400": 9.0 }
WAKEPART f61 31 ms  physics 7 process 78  {  }
WAKEPART longest 86 at frame 17 of 75
WAKEPART --- open
WAKEPART f15 45 ms  physics 5 process 100  {  }
WAKEPART f17 137 ms  physics 5 process 100  { "p.2393": 5.1, "A.residents.valley": 75.7, "A.residents": 76.2, "p.2398": 78.1 }
WAKEPART f18 38 ms  physics 5 process 100  { "L.valley_open_sky.gd": 14.1, "L.road_life.gd": 4.9, "p.2393": 23.2 }
WAKEPART f36 31 ms  physics 5 process 100  {  }
WAKEPART f38 52 ms  physics 5 process 100  { "L.valley_places.gd": 7.4, "p.2393": 13.4 }
WAKEPART f40 25 ms  physics 5 process 100  {  }
WAKEPART f43 60 ms  physics 16 process 131  { "L.valley_onward.gd": 4.3, "L.valley_places.gd": 20.7, "L.town_life.gd": 10.1, "p.2393": 40.8 }
WAKEPART longest 137 at frame 17 of 75
WAKEPART --- open
WAKEPART f15 63 ms  physics 3 process 150  {  }
WAKEPART f17 165 ms  physics 3 process 150  { "p.2390": 4.6, "L.valley_places.gd": 49.4, "L.town_life.gd": 9.9, "p.2393": 70.7, "p.2398": 6.9, "p.2400": 5.7 }
WAKEPART f18 31 ms  physics 3 process 150  {  }
WAKEPART f19 55 ms  physics 3 process 150  { "L.valley_open_sky.gd": 21.0, "L.road_life.gd": 9.2, "p.2393": 35.4 }
WAKEPART f30 26 ms  physics 3 process 150  { "L.valley_stories.gd": 5.8, "p.2393": 12.9 }
WAKEPART f42 48 ms  physics 3 process 150  { "L.valley_places.gd": 16.3, "L.town_life.gd": 7.6, "p.2393": 27.6, "p.2400": 8.1 }
WAKEPART f59 46 ms  physics 29 process 127  {  }
WAKEPART longest 165 at frame 17 of 75
```
