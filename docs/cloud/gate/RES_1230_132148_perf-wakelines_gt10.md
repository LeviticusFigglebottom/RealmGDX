# Result 1230_132148_perf-wakelines_gt10 (complete, by GT10)
- branch: claude/prod-perf-wakediag-5 @ 80821fe4; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 suites green, 0 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 13:29 UTC: test_wake_probe, ;;, show=WAKEPART, mem=12.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_wake_probe | 80821fe4 | pass | 86 | 4.6 | 0 |

test_wake_probe @ 80821fe4, lines asked for:
```
WAKEPART --- barrow
WAKEPART f14 34 ms  card true laid true jump true  { "pr.title_backdrop.gd": 32.2 }  {  }
WAKEPART f23 55 ms  card false laid true jump false  { "pr.living_valley.gd": 13.2, "pr.valley_hud.gd": 26.1, "before_physics": 7.1 }  {  }
WAKEPART f24 112 ms  card false laid true jump false  { "pr.living_valley.gd": 98.3, "before_physics": 3.0 }  { "O.184": 11.0, "L.valley_onward.gd": 11.9, "B.325": 9.3, "VB.841": 42.1, "V.1241": 42.3, "L.valley_places.gd": 44.1, "L.town_life.gd": 8.8, "P.2393": 76.4, "A.470": 7.2, "P.2398": 11.2 }
WAKEPART f25 36 ms  card false laid true jump false  { "pr.living_valley.gd": 21.2, "pr.valley_hud.gd": 3.3 }  { "W.178": 8.2, "L.road_life.gd": 8.3, "P.2393": 12.3, "P.2398": 4.8 }
WAKEPART f66 27 ms  card false laid true jump false  { "pr.living_valley.gd": 20.8 }  { "VB.841": 4.6, "V.1241": 4.7, "L.valley_places.gd": 5.3, "P.2393": 7.7, "P.2400": 8.2 }
WAKEPART longest 112 at frame 24 of 74
WAKEPART --- barrow
WAKEPART f14 32 ms  card true laid true jump true  { "pr.title_backdrop.gd": 30.2 }  {  }
WAKEPART f23 46 ms  card false laid true jump false  { "pr.living_valley.gd": 13.0, "pr.valley_hud.gd": 25.7 }  {  }
WAKEPART f40 26 ms  card false laid true jump false  { "pr.living_valley.gd": 19.9 }  { "W.178": 13.1, "L.road_life.gd": 13.1, "P.2393": 15.3 }
WAKEPART f59 63 ms  card false laid true jump false  { "pr.living_valley.gd": 54.1 }  { "VB.841": 25.0, "V.1241": 25.1, "L.valley_places.gd": 28.2, "L.town_life.gd": 5.7, "P.2393": 45.0 }
WAKEPART longest 63 at frame 59 of 74
WAKEPART --- barrow
WAKEPART f14 35 ms  card true laid true jump true  { "pr.title_backdrop.gd": 32.1 }  {  }
WAKEPART f23 51 ms  card false laid true jump false  { "pr.living_valley.gd": 14.1, "pr.valley_hud.gd": 27.5 }  {  }
WAKEPART f29 35 ms  card false laid true jump false  { "pr.living_valley.gd": 24.2, "end": 4.0 }  { "W.178": 14.8, "L.road_life.gd": 14.9, "P.2393": 18.6 }
WAKEPART f39 65 ms  card false laid true jump false  { "pr.living_valley.gd": 53.6 }  { "VB.841": 29.4, "V.1241": 29.5, "L.valley_places.gd": 31.2, "L.town_life.gd": 6.7, "P.2393": 43.6 }
WAKEPART f42 27 ms  card false laid true jump false  { "pr.living_valley.gd": 15.4 }  { "V.1229": 5.0, "L.valley_places.gd": 5.0, "P.2393": 9.4 }
WAKEPART longest 65 at frame 39 of 74
WAKEPART --- open
WAKEPART f13 31 ms  card true laid true jump false  { "pr.title_backdrop.gd": 29.7 }  {  }
WAKEPART f15 60 ms  card true laid true jump true  { "pr.title_backdrop.gd": 59.2 }  {  }
WAKEPART f19 50 ms  card false laid true jump false  { "pr.living_valley.gd": 14.7, "pr.valley_hud.gd": 23.9, "end": 4.5 }  { "P.2393": 4.4 }
WAKEPART f22 107 ms  card false laid true jump false  { "pr.living_valley.gd": 93.4, "before_physics": 4.1 }  { "BD.400": 35.5, "VB.841": 64.7, "V.1241": 64.9, "L.valley_places.gd": 66.5, "L.town_life.gd": 8.5, "P.2393": 83.9 }
WAKEPART f23 29 ms  card false laid true jump false  { "pr.living_valley.gd": 10.5, "before_physics": 3.0, "ph.hero_voice.gd": 7.0 }  { "P.2398": 4.0 }
WAKEPART f67 40 ms  card false laid true jump false  { "pr.living_valley.gd": 33.6 }  { "V.1242": 4.2, "L.valley_places.gd": 6.6, "L.town_life.gd": 10.1, "P.2393": 21.6, "P.2400": 8.1 }
WAKEPART longest 107 at frame 22 of 73
WAKEPART --- open
WAKEPART f14 32 ms  card true laid true jump false  { "pr.title_backdrop.gd": 30.5 }  {  }
WAKEPART f20 45 ms  card false laid true jump false  { "pr.living_valley.gd": 12.0, "pr.valley_hud.gd": 24.1 }  {  }
WAKEPART f21 69 ms  card false laid true jump false  { "pr.living_valley.gd": 59.3 }  { "VB.841": 32.3, "V.1241": 32.4, "L.valley_places.gd": 34.5, "L.town_life.gd": 5.4, "P.2393": 48.8, "P.2400": 4.3 }
WAKEPART f71 53 ms  card false laid true jump false  { "pr.living_valley.gd": 40.7, "before_physics": 4.2 }  { "BD.400": 17.3, "VB.841": 18.5, "V.1241": 18.7, "L.valley_places.gd": 19.2, "L.town_life.gd": 6.6, "P.2393": 29.3, "P.2400": 7.2 }
WAKEPART longest 69 at frame 21 of 74
```
