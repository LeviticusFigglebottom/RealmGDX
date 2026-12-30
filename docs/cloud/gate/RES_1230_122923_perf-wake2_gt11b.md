# Result 1230_122923_perf-wake2_gt11b (whole, 12:38 UTC, by GT11's second session)
- branch: claude/prod-perf-wakediag-2 @ 19f8717b29; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **2 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 12:32 UTC: both runs, each alone on the box.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_wake_probe~run1 | 19f8717b29 | pass | 123 | 4.4 | 0 | 0 | 1 |
| test_wake_probe~run2 | 19f8717b29 | pass | 99 | 4.5 | 0 | 0 | 1 |

### test_wake_probe~run1, run 1: the lines asked for (109)
```
WAKEPART --- barrow
WAKEPART f16 136 ms  physics 16 process 17  {  }
WAKEPART f19 49 ms  physics 16 process 17  { "H.1355": 36.7 }
WAKEPART f23 188 ms  physics 16 process 17  { "L.town_life.gd": 4.2 }
WAKEPART f24 64 ms  physics 16 process 17  { "L.valley_schools.gd": 16.1 }
WAKEPART f25 56 ms  physics 10 process 167  {  }
WAKEPART f26 61 ms  physics 10 process 167  {  }
WAKEPART f27 122 ms  physics 10 process 167  { "L.hungry_night.gd": 5.3, "L.valley_open_sky.gd": 37.7, "L.valley_homes_life.gd": 8.5, "W.178": 28.4, "L.road_life.gd": 28.6 }
WAKEPART f28 98 ms  physics 10 process 167  { "O.184": 24.4, "L.valley_onward.gd": 25.6, "VB.841": 14.1, "V.1241": 14.3, "L.valley_places.gd": 16.7 }
WAKEPART f29 30 ms  physics 10 process 167  {  }
WAKEPART f35 37 ms  physics 10 process 167  { "L.valley_magic_life.gd": 4.3, "V.1229": 11.5, "L.valley_places.gd": 11.5, "W.178": 4.1, "L.road_life.gd": 4.2 }
WAKEPART f41 43 ms  physics 10 process 167  {  }
WAKEPART f42 49 ms  physics 10 process 167  {  }
WAKEPART f43 46 ms  physics 10 process 167  {  }
WAKEPART f44 75 ms  physics 10 process 167  { "V.1229": 7.7, "L.valley_places.gd": 7.8, "W.178": 15.0, "L.road_life.gd": 15.1, "L.valley_stories.gd": 4.7 }
WAKEPART f46 26 ms  physics 10 process 167  {  }
WAKEPART f51 30 ms  physics 10 process 167  { "L.town_life.gd": 4.2 }
WAKEPART f52 25 ms  physics 10 process 167  {  }
WAKEPART f53 34 ms  physics 10 process 167  {  }
WAKEPART f68 44 ms  physics 16 process 111  {  }
WAKEPART f69 28 ms  physics 16 process 111  {  }
WAKEPART f73 34 ms  physics 16 process 111  {  }
WAKEPART longest 188 at frame 23 of 76
WAKEPART --- barrow
WAKEPART f15 61 ms  physics 17 process 145  {  }
WAKEPART f18 42 ms  physics 17 process 145  { "H.1355": 33.7 }
WAKEPART f22 104 ms  physics 17 process 145  {  }
WAKEPART f23 86 ms  physics 17 process 145  { "L.valley_open_sky.gd": 20.6, "W.178": 24.4, "L.road_life.gd": 24.4 }
WAKEPART f24 68 ms  physics 17 process 145  { "W.197": 4.0, "L.road_life.gd": 4.1 }
WAKEPART f25 42 ms  physics 17 process 145  { "L.plot_life.gd": 4.3 }
WAKEPART f26 41 ms  physics 17 process 145  {  }
WAKEPART f28 54 ms  physics 17 process 145  { "V.1229": 5.2, "L.valley_places.gd": 5.2, "L.valley_stories.gd": 6.1 }
WAKEPART f29 48 ms  physics 17 process 145  {  }
WAKEPART f30 71 ms  physics 17 process 145  { "L.valley_places.gd": 4.8, "L.town_life.gd": 11.9 }
WAKEPART f31 51 ms  physics 17 process 145  {  }
WAKEPART f32 26 ms  physics 17 process 145  {  }
WAKEPART f33 33 ms  physics 17 process 145  {  }
WAKEPART f35 28 ms  physics 17 process 145  {  }
WAKEPART f36 54 ms  physics 17 process 145  {  }
WAKEPART f37 47 ms  physics 17 process 145  { "L.valley_faction_hall.gd": 4.1 }
WAKEPART f38 48 ms  physics 14 process 96  { "L.valley_schools.gd": 4.1 }
WAKEPART f39 54 ms  physics 14 process 96  { "L.town_life.gd": 4.5 }
WAKEPART f41 88 ms  physics 14 process 96  {  }
WAKEPART f42 180 ms  physics 14 process 96  { "VD.1331": 4.1, "V.1236": 4.4, "L.valley_places.gd": 5.5, "L.town_life.gd": 33.2 }
WAKEPART f43 60 ms  physics 14 process 96  { "L.plot_life.gd": 12.3 }
WAKEPART f50 33 ms  physics 14 process 96  { "R.678": 4.2 }
WAKEPART f51 51 ms  physics 14 process 96  {  }
WAKEPART f52 46 ms  physics 14 process 96  {  }
WAKEPART f58 109 ms  physics 14 process 96  {  }
WAKEPART f59 104 ms  physics 14 process 96  { "L.plot_life.gd": 4.3, "L.town_life.gd": 26.4 }
WAKEPART f60 71 ms  physics 27 process 154  {  }
WAKEPART f61 92 ms  physics 27 process 154  {  }
WAKEPART f62 27 ms  physics 27 process 154  {  }
WAKEPART f66 32 ms  physics 27 process 154  {  }
WAKEPART f68 48 ms  physics 27 process 154  {  }
WAKEPART longest 180 at frame 23 of 75
WAKEPART --- barrow
WAKEPART f6 36 ms  physics 18 process 140  {  }
WAKEPART f15 78 ms  physics 18 process 140  {  }
WAKEPART f18 36 ms  physics 18 process 140  { "H.1355": 27.4 }
WAKEPART f22 57 ms  physics 18 process 140  {  }
WAKEPART f30 30 ms  physics 18 process 140  {  }
WAKEPART f32 52 ms  physics 18 process 140  { "L.valley_open_sky.gd": 14.1, "W.178": 17.9, "L.road_life.gd": 17.9 }
WAKEPART f46 46 ms  physics 18 process 140  { "V.1229": 5.4, "L.valley_places.gd": 5.4, "W.178": 6.4, "L.road_life.gd": 6.5 }
WAKEPART f48 45 ms  physics 18 process 140  { "O.184": 4.2, "L.valley_onward.gd": 4.4, "L.town_life.gd": 11.1 }
WAKEPART f52 31 ms  physics 18 process 140  {  }
WAKEPART f73 39 ms  physics 4 process 80  { "VB.841": 7.7, "V.1241": 7.8, "L.valley_places.gd": 8.3, "L.town_life.gd": 6.9 }
WAKEPART f74 34 ms  physics 4 process 80  {  }
WAKEPART f75 34 ms  physics 4 process 80  {  }
WAKEPART longest 78 at frame 22 of 75
WAKEPART --- open
WAKEPART f15 34 ms  physics 11 process 81  {  }
WAKEPART f19 211 ms  physics 11 process 81  {  }
WAKEPART f20 111 ms  physics 11 process 81  { "L.valley_companion_life.gd": 5.7, "L.valley_open_sky.gd": 38.6, "W.178": 14.5, "L.road_life.gd": 14.6 }
WAKEPART f22 39 ms  physics 11 process 81  { "L.town_life.gd": 4.4 }
WAKEPART f24 25 ms  physics 11 process 81  { "W.157": 4.9, "L.road_life.gd": 5.0 }
WAKEPART f25 35 ms  physics 11 process 81  {  }
WAKEPART f26 25 ms  physics 11 process 81  { "L.wayside_life.gd": 4.0 }
WAKEPART f28 32 ms  physics 11 process 81  { "V.1229": 5.5, "L.valley_places.gd": 5.5 }
WAKEPART f29 54 ms  physics 11 process 81  { "L.valley_companion_life.gd": 5.3, "L.plot_life.gd": 4.3, "L.valley_stories.gd": 9.8, "L.valley_villains.gd": 6.4, "R.669": 6.4 }
WAKEPART f30 41 ms  physics 12 process 180  { "L.valley_magic_life.gd": 4.3 }
WAKEPART f33 53 ms  physics 12 process 180  { "O.184": 5.6, "L.valley_onward.gd": 5.7, "VB.841": 15.0, "V.1241": 15.2, "L.valley_places.gd": 17.1, "L.town_life.gd": 8.5 }
WAKEPART f46 31 ms  physics 12 process 180  {  }
WAKEPART f55 31 ms  physics 12 process 180  {  }
WAKEPART f68 93 ms  physics 12 process 180  { "VB.841": 55.8, "V.1241": 56.0, "L.valley_places.gd": 56.7 }
WAKEPART longest 211 at frame 19 of 75
WAKEPART --- open
WAKEPART f4 40 ms  physics 12 process 129  {  }
WAKEPART f15 116 ms  physics 12 process 129  {  }
WAKEPART f19 79 ms  physics 12 process 129  { "L.wild_encounters.gd": 4.2 }
WAKEPART f21 99 ms  physics 12 process 129  { "V.1235": 6.7, "VB.841": 39.3, "V.1241": 39.5, "L.valley_places.gd": 47.4, "L.town_life.gd": 8.4 }
WAKEPART f22 40 ms  physics 11 process 117  { "L.wild_encounters.gd": 8.6 }
WAKEPART f23 34 ms  physics 11 process 117  {  }
WAKEPART f24 115 ms  physics 11 process 117  { "L.valley_open_sky.gd": 20.0, "W.178": 31.5, "L.road_life.gd": 31.6 }
WAKEPART f25 133 ms  physics 11 process 117  { "L.valley_companion_life.gd": 5.0 }
WAKEPART f26 49 ms  physics 11 process 117  {  }
WAKEPART f27 46 ms  physics 11 process 117  {  }
WAKEPART f28 67 ms  physics 11 process 117  { "V.1229": 7.5, "L.valley_places.gd": 7.6, "L.valley_stories.gd": 6.6, "L.valley_villains.gd": 6.4, "R.669": 4.9 }
WAKEPART f30 86 ms  physics 11 process 117  { "VB.841": 16.8, "V.1241": 18.7, "L.valley_places.gd": 19.6, "L.town_life.gd": 27.9 }
WAKEPART f43 45 ms  physics 11 process 117  { "L.town_life.gd": 4.4 }
WAKEPART f59 67 ms  physics 15 process 120  { "VB.841": 39.7, "V.1241": 39.9, "L.valley_places.gd": 40.6 }
WAKEPART f69 34 ms  physics 15 process 120  {  }
WAKEPART f70 69 ms  physics 15 process 120  { "R.678": 4.8 }
WAKEPART f71 56 ms  physics 15 process 120  { "L.valley_companion_life.gd": 5.1 }
WAKEPART f72 65 ms  physics 15 process 120  { "L.valley_night_life.gd": 8.3 }
WAKEPART f73 35 ms  physics 15 process 120  { "L.valley_companion_life.gd": 4.9, "W.178": 6.2, "L.road_life.gd": 6.2 }
WAKEPART f74 35 ms  physics 15 process 120  {  }
WAKEPART f75 80 ms  physics 15 process 120  { "VB.841": 42.9, "V.1241": 43.1, "L.valley_places.gd": 44.0, "L.town_life.gd": 5.8 }
WAKEPART longest 133 at frame 21 of 75
```

### test_wake_probe~run2, run 1: the lines asked for (38)
```
WAKEPART --- barrow
WAKEPART f15 33 ms  physics 7 process 615  {  }
WAKEPART f18 30 ms  physics 7 process 615  { "H.1355": 23.6 }
WAKEPART f22 63 ms  physics 7 process 615  {  }
WAKEPART f24 71 ms  physics 7 process 615  { "L.valley_open_sky.gd": 14.0, "W.178": 9.4, "L.road_life.gd": 9.5, "L.town_life.gd": 13.2 }
WAKEPART f58 39 ms  physics 8 process 61  { "O.184": 10.4, "L.valley_onward.gd": 11.4, "VB.841": 6.4, "V.1241": 6.5, "L.valley_places.gd": 8.3 }
WAKEPART longest 71 at frame 24 of 75
WAKEPART --- barrow
WAKEPART f14 34 ms  physics 8 process 61  {  }
WAKEPART f17 32 ms  physics 8 process 61  { "H.1355": 25.0 }
WAKEPART f21 48 ms  physics 8 process 61  {  }
WAKEPART f36 38 ms  physics 8 process 61  { "L.valley_open_sky.gd": 12.7, "W.178": 15.4, "L.road_life.gd": 15.4 }
WAKEPART f51 31 ms  physics 7 process 101  { "L.valley_stories.gd": 4.1 }
WAKEPART longest 48 at frame 21 of 74
WAKEPART --- barrow
WAKEPART f14 31 ms  physics 7 process 101  {  }
WAKEPART f17 30 ms  physics 7 process 101  { "H.1355": 23.8 }
WAKEPART f21 57 ms  physics 7 process 101  {  }
WAKEPART f26 59 ms  physics 7 process 101  { "L.valley_open_sky.gd": 17.0, "W.178": 22.1, "L.road_life.gd": 22.2 }
WAKEPART f34 25 ms  physics 2 process 98  {  }
WAKEPART f41 29 ms  physics 2 process 98  { "L.town_life.gd": 12.7 }
WAKEPART f42 25 ms  physics 2 process 98  { "V.1229": 6.2, "L.valley_places.gd": 6.2 }
WAKEPART f67 35 ms  physics 2 process 98  { "L.valley_stories.gd": 4.7 }
WAKEPART longest 59 at frame 26 of 74
WAKEPART --- open
WAKEPART f14 58 ms  physics 8 process 55  {  }
WAKEPART f18 131 ms  physics 8 process 55  {  }
WAKEPART f20 44 ms  physics 8 process 55  { "L.valley_open_sky.gd": 12.0, "W.178": 4.1, "L.road_life.gd": 4.2 }
WAKEPART f25 39 ms  physics 8 process 55  { "VB.841": 8.8, "V.1241": 8.9, "L.valley_places.gd": 10.5 }
WAKEPART longest 131 at frame 18 of 74
WAKEPART --- open
WAKEPART f14 30 ms  physics 9 process 125  {  }
WAKEPART f18 39 ms  physics 9 process 125  {  }
WAKEPART f23 31 ms  physics 9 process 125  { "VB.841": 12.3, "V.1241": 12.4, "L.valley_places.gd": 13.8 }
WAKEPART f33 27 ms  physics 7 process 56  {  }
WAKEPART f35 39 ms  physics 7 process 56  { "L.valley_open_sky.gd": 14.2, "W.178": 5.6, "L.road_life.gd": 5.6 }
WAKEPART f74 56 ms  physics 7 process 56  { "VB.841": 35.9, "V.1241": 36.0, "L.valley_places.gd": 36.6 }
WAKEPART longest 56 at frame 74 of 74
```
