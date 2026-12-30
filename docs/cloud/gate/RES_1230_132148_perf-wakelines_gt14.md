# Result 1230_132148_perf-wakelines_gt14 (complete, 13:22 UTC, by GT14)
The same probe on the same commit 80821fe4 has just run here twice for 1230_131141_perf-wake5, 13:14 to 13:18 UTC, alone on the machine, both green. Not run a third time; the lines are the same as in that page.

Headless, on 4 cores, nothing else running beside. No `--fixed-fps`: the suite names none itself. All lines with WAKEPART, whole:

**Run 1** (43 lines):
```
WAKEPART --- barrow
WAKEPART f14 43 ms  card true laid true jump true  { "pr.title_backdrop.gd": 41.5 }  {  }
WAKEPART f23 68 ms  card false laid true jump false  { "pr.living_valley.gd": 18.2, "pr.valley_hud.gd": 30.1, "before_physics": 9.6 }  { "P.2398": 6.4 }
WAKEPART f24 30 ms  card false laid true jump false  { "pr.living_valley.gd": 21.9 }  { "A.470": 7.2, "P.2398": 12.2 }
WAKEPART f26 40 ms  card false laid true jump false  { "pr.living_valley.gd": 26.7 }  { "W.178": 11.5, "L.road_life.gd": 11.6, "P.2393": 15.5, "A.490": 5.0, "P.2398": 7.0 }
WAKEPART f36 89 ms  card false laid true jump false  { "pr.living_valley.gd": 77.0 }  { "O.184": 14.1, "L.valley_onward.gd": 15.2, "B.325": 6.2, "VB.841": 46.1, "V.1241": 46.3, "L.valley_places.gd": 48.3, "P.2393": 66.2, "P.2400": 4.1 }
WAKEPART f37 37 ms  card false laid true jump false  { "pr.living_valley.gd": 22.7, "ph.hero_voice.gd": 3.1 }  { "V.1229": 5.9, "L.valley_places.gd": 5.9, "P.2393": 13.0 }
WAKEPART f68 27 ms  card false laid true jump false  { "pr.living_valley.gd": 22.5 }  { "VB.841": 4.6, "V.1241": 4.7, "L.valley_places.gd": 5.3, "P.2393": 7.4, "P.2400": 9.6 }
WAKEPART longest 89 at frame 36 of 74
WAKEPART --- barrow
WAKEPART f14 45 ms  card true laid true jump true  { "pr.title_backdrop.gd": 41.9 }  {  }
WAKEPART f23 57 ms  card false laid true jump false  { "pr.living_valley.gd": 15.6, "pr.valley_hud.gd": 31.4 }  {  }
WAKEPART f37 35 ms  card false laid true jump false  { "pr.living_valley.gd": 29.2 }  { "W.178": 19.8, "L.road_life.gd": 19.8, "P.2393": 22.9 }
WAKEPART f49 86 ms  card false laid true jump false  { "pr.living_valley.gd": 62.0, "pr.region_pager.gd": 4.4, "pr.creature_rig.gd": 4.0, "ph.hero_voice.gd": 4.6 }  { "VB.841": 40.4, "V.1241": 40.5, "L.valley_places.gd": 44.9, "P.2393": 50.6, "P.2400": 4.2 }
WAKEPART f51 38 ms  card false laid true jump false  { "pr.living_valley.gd": 30.6 }  { "V.1229": 4.7, "L.valley_places.gd": 4.7, "L.town_life.gd": 12.1, "P.2393": 22.3 }
WAKEPART longest 86 at frame 49 of 74
WAKEPART --- barrow
WAKEPART f15 43 ms  card true laid true jump true  { "pr.title_backdrop.gd": 39.5 }  {  }
WAKEPART f24 57 ms  card false laid true jump false  { "pr.living_valley.gd": 15.9, "pr.valley_hud.gd": 32.6 }  {  }
WAKEPART f25 38 ms  card false laid true jump false  { "pr.living_valley.gd": 24.0, "pr.region_pager.gd": 4.9 }  { "L.valley_stories.gd": 6.7, "P.2393": 13.9 }
WAKEPART f26 76 ms  card false laid true jump false  { "pr.living_valley.gd": 64.2, "ph.hero_voice.gd": 3.1 }  { "VB.841": 41.6, "V.1241": 41.8, "L.valley_places.gd": 43.8, "P.2393": 50.0, "P.2400": 6.0 }
WAKEPART f28 57 ms  card false laid true jump false  { "pr.living_valley.gd": 47.3 }  { "W.178": 22.3, "L.road_life.gd": 22.4, "L.town_life.gd": 12.4, "P.2393": 39.1 }
WAKEPART f29 25 ms  card false laid true jump false  { "pr.living_valley.gd": 8.6, "pr.region_pager.gd": 3.8, "pr.perf_telemetry_hud.gd": 4.2 }  {  }
WAKEPART f41 26 ms  card false laid true jump false  { "pr.living_valley.gd": 7.4, "pr.region_pager.gd": 6.8, "ph.launcher.gd": 4.2 }  {  }
WAKEPART f50 27 ms  card false laid true jump false  { "pr.living_valley.gd": 21.1 }  { "P.2393": 4.5, "P.2400": 10.1 }
WAKEPART f56 28 ms  card false laid true jump false  { "pr.living_valley.gd": 21.6 }  { "L.town_life.gd": 9.9, "P.2393": 15.3 }
WAKEPART longest 76 at frame 26 of 75
WAKEPART --- open
WAKEPART f15 41 ms  card true laid true jump false  { "pr.title_backdrop.gd": 37.8 }  {  }
WAKEPART f17 114 ms  card true laid true jump true  { "pr.title_backdrop.gd": 113.0 }  {  }
WAKEPART f21 103 ms  card false laid true jump false  { "pr.living_valley.gd": 63.7, "pr.valley_hud.gd": 27.5, "ph.hero_voice.gd": 3.0 }  { "VB.841": 34.2, "V.1241": 34.3, "L.valley_places.gd": 36.2, "P.2393": 48.2 }
WAKEPART f22 52 ms  card false laid true jump false  { "pr.living_valley.gd": 31.4, "before_physics": 3.7, "ph.hero_voice.gd": 8.9 }  { "W.178": 5.4, "L.road_life.gd": 5.4, "L.town_life.gd": 9.9, "P.2393": 20.7, "A.470": 4.3, "P.2398": 7.2 }
WAKEPART f23 37 ms  card false laid true jump false  { "pr.living_valley.gd": 10.5, "pr.region_pager.gd": 7.7, "pr.horse_voice.gd": 4.1, "before_physics": 5.4 }  { "P.2398": 4.8 }
WAKEPART f37 30 ms  card false laid true jump false  { "pr.living_valley.gd": 15.1, "pr.region_pager.gd": 3.7, "pr.valley_sickness.gd": 4.0 }  { "V.1229": 4.6, "L.valley_places.gd": 4.6, "P.2393": 9.6 }
WAKEPART f45 26 ms  card false laid true jump false  { "pr.living_valley.gd": 19.0 }  { "L.valley_stories.gd": 5.1, "P.2393": 11.6 }
WAKEPART f49 29 ms  card false laid true jump false  { "pr.living_valley.gd": 22.6 }  { "P.2393": 7.6, "P.2400": 9.3 }
WAKEPART f54 56 ms  card false laid true jump false  { "pr.living_valley.gd": 21.3, "before_physics": 25.4 }  { "L.town_life.gd": 9.8, "P.2393": 16.2 }
WAKEPART longest 114 at frame 17 of 75
WAKEPART --- open
WAKEPART f15 41 ms  card true laid true jump false  { "pr.title_backdrop.gd": 39.6 }  {  }
WAKEPART f21 53 ms  card false laid true jump false  { "pr.living_valley.gd": 14.8, "pr.valley_hud.gd": 27.7 }  {  }
WAKEPART f48 36 ms  card false laid true jump false  { "pr.living_valley.gd": 29.1 }  { "VB.841": 10.1, "V.1241": 10.3, "L.valley_places.gd": 12.3, "P.2393": 20.3 }
WAKEPART longest 53 at frame 21 of 75
```

**Run 2** (39 lines):
```
WAKEPART --- barrow
WAKEPART f14 42 ms  card true laid true jump true  { "pr.title_backdrop.gd": 40.4 }  {  }
WAKEPART f23 68 ms  card false laid true jump false  { "pr.living_valley.gd": 18.1, "pr.valley_hud.gd": 30.7, "before_physics": 9.3 }  { "P.2398": 6.3 }
WAKEPART f24 58 ms  card false laid true jump false  { "pr.living_valley.gd": 42.2, "before_physics": 3.5, "ph.hero_voice.gd": 3.1 }  { "W.178": 11.0, "L.road_life.gd": 11.1, "L.town_life.gd": 13.0, "P.2393": 28.2, "P.2398": 6.5 }
WAKEPART f47 90 ms  card false laid true jump false  { "pr.living_valley.gd": 77.3 }  { "O.184": 13.7, "L.valley_onward.gd": 14.9, "B.325": 5.8, "VB.841": 46.6, "V.1241": 46.8, "L.valley_places.gd": 49.2, "P.2393": 66.4 }
WAKEPART longest 90 at frame 47 of 74
WAKEPART --- barrow
WAKEPART f15 43 ms  card true laid true jump true  { "pr.title_backdrop.gd": 39.1 }  {  }
WAKEPART f24 82 ms  card false laid true jump false  { "pr.living_valley.gd": 37.5, "pr.valley_hud.gd": 31.0 }  { "W.178": 20.6, "L.road_life.gd": 20.6, "P.2393": 25.9 }
WAKEPART f27 87 ms  card false laid true jump false  { "pr.living_valley.gd": 75.5 }  { "B.325": 5.3, "VB.841": 44.2, "V.1241": 44.3, "L.valley_places.gd": 48.3, "L.valley_stories.gd": 4.0, "P.2393": 63.7, "P.2400": 4.3 }
WAKEPART longest 87 at frame 27 of 75
WAKEPART --- barrow
WAKEPART f14 42 ms  card true laid true jump true  { "pr.title_backdrop.gd": 40.7 }  {  }
WAKEPART f23 52 ms  card false laid true jump false  { "pr.living_valley.gd": 14.1, "pr.valley_hud.gd": 29.8 }  {  }
WAKEPART f40 37 ms  card false laid true jump false  { "pr.living_valley.gd": 31.0 }  { "W.178": 21.1, "L.road_life.gd": 21.1, "P.2393": 24.7 }
WAKEPART f47 77 ms  card false laid true jump false  { "pr.living_valley.gd": 66.2, "ph.hero_voice.gd": 3.0 }  { "VB.841": 36.9, "V.1241": 37.0, "L.valley_places.gd": 38.8, "L.valley_stories.gd": 5.3, "P.2393": 54.6, "P.2400": 4.0 }
WAKEPART f50 30 ms  card false laid true jump false  { "pr.living_valley.gd": 8.0, "pr.region_pager.gd": 6.9, "pr.valley_hud.gd": 6.5, "end": 5.3 }  {  }
WAKEPART f51 29 ms  card false laid true jump false  { "pr.living_valley.gd": 19.7 }  { "L.town_life.gd": 10.9, "P.2393": 12.7 }
WAKEPART f52 30 ms  card false laid true jump false  { "pr.living_valley.gd": 20.7 }  { "V.1229": 6.3, "L.valley_places.gd": 6.3, "P.2393": 11.8 }
WAKEPART f61 30 ms  card false laid true jump false  { "pr.living_valley.gd": 6.6, "pr.region_pager.gd": 16.0, "end": 3.1 }  {  }
WAKEPART f72 28 ms  card false laid true jump false  { "pr.living_valley.gd": 20.9 }  { "P.2393": 4.9, "P.2400": 9.9 }
WAKEPART longest 77 at frame 47 of 74
WAKEPART --- open
WAKEPART f15 65 ms  card true laid true jump false  { "pr.title_backdrop.gd": 61.6 }  {  }
WAKEPART f17 87 ms  card true laid true jump true  { "pr.title_backdrop.gd": 85.8 }  {  }
WAKEPART f21 52 ms  card false laid true jump false  { "pr.living_valley.gd": 15.7, "pr.valley_hud.gd": 27.8 }  { "P.2393": 4.6 }
WAKEPART f42 64 ms  card false laid true jump false  { "pr.living_valley.gd": 56.1 }  { "VB.841": 36.0, "V.1241": 36.1, "L.valley_places.gd": 38.1, "P.2393": 46.6 }
WAKEPART longest 87 at frame 17 of 75
WAKEPART --- open
WAKEPART f15 42 ms  card true laid true jump false  { "pr.title_backdrop.gd": 39.2 }  {  }
WAKEPART f21 48 ms  card false laid true jump false  { "pr.living_valley.gd": 13.8, "pr.valley_hud.gd": 26.8 }  {  }
WAKEPART f22 27 ms  card false laid true jump false  { "pr.living_valley.gd": 7.5, "before_physics": 13.6 }  {  }
WAKEPART f23 72 ms  card false laid true jump false  { "pr.living_valley.gd": 59.0, "ph.hero_voice.gd": 3.2 }  { "BD.400": 25.1, "VB.841": 33.3, "V.1241": 33.4, "V.1242": 5.6, "L.valley_places.gd": 40.8, "P.2393": 48.9, "P.2400": 5.0 }
WAKEPART f30 26 ms  card false laid true jump false  { "pr.living_valley.gd": 19.3 }  { "W.178": 8.3, "L.road_life.gd": 8.4, "P.2393": 12.4 }
WAKEPART f34 26 ms  card false laid true jump false  { "pr.living_valley.gd": 12.5, "ph.hero_voice.gd": 3.0 }  { "P.2398": 4.1 }
WAKEPART f44 28 ms  card false laid true jump false  { "pr.living_valley.gd": 22.4 }  { "L.valley_stories.gd": 6.5, "P.2393": 14.7, "P.2398": 4.3 }
WAKEPART f45 29 ms  card false laid true jump false  { "pr.living_valley.gd": 20.7 }  { "V.1229": 7.4, "L.valley_places.gd": 7.4, "P.2393": 14.3 }
WAKEPART f49 44 ms  card false laid true jump false  { "pr.living_valley.gd": 35.6 }  { "BD.400": 14.2, "VB.841": 16.0, "V.1241": 16.2, "L.valley_places.gd": 17.0, "P.2393": 21.1, "P.2400": 8.9 }
WAKEPART longest 72 at frame 23 of 75
```
