# Result 1230_132545_perf-wakesplit6_gt9 (complete, by GT9)
- branch: claude/prod-perf-wakediag-6 @ fb677f27; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 13:27 UTC: test_wake_probe.** What is not named here is free.

- **Run once, alone (195 s, nothing beside it). All 218 lines that hold WAKEPART are below, whole.** The eight longest frames of them, for a quick look:

| place | frame | ms | card | parts of 3 ms and more |
|---|---|---|---|---|
| open | f19 | 305 | true | pr.title_backdrop.gd: 264.7, before_physics: 35.8 |
| open | f30 | 226 | false | pr.living_valley.gd: 155.3, pr.player_controller.gd: 4.4, pr.valley_hud.gd: 9.4, pr.perf_telemetry_hud.gd: 5.5, pr.valley_lord_works.gd: 10.0, before_physics: 5.6, ph.hero_voice.gd: 7.8, ph.valley_we_ice.gd: 6.3, ph.voxel_rig.gd:  |
| open | f34 | 211 | false | pr.living_valley.gd: 151.8, pr.hung_lantern.gd: 5.3, pr.valley_grounded_props.gd: 8.5, pr.sk_acts.gd: 4.3, before_physics: 6.9, ph.hero_voice.gd: 9.2, ph.hoof_dust.gd: 8.1 |
| barrow | f28 | 176 | false | pr.living_valley.gd: 141.9, pr.valley_hud.gd: 13.1, ph.hero_voice.gd: 6.2 |
| open | f23 | 140 | false | pr.living_valley.gd: 29.4, pr.valley_hud.gd: 82.5, ph.hero_voice.gd: 6.3 |
| barrow | f27 | 138 | false | pr.living_valley.gd: 18.5, pr.region_pager.gd: 7.0, pr.valley_hud.gd: 82.4, before_physics: 12.2, ph.hero_voice.gd: 4.3, end: 3.9 |
| open | f27 | 136 | false | pr.living_valley.gd: 55.1, pr.db_boss_live.gd: 4.2, pr.valley_economy_binding.gd: 4.5, pr.voxel_rig.gd: 4.0, before_physics: 24.7, ph.hero_voice.gd: 27.2 |
| barrow | f32 | 125 | false | pr.living_valley.gd: 104.3, pr.valley_hud.gd: 3.8, before_physics: 3.6, ph.hero_voice.gd: 3.9 |

The test's own closing lines: barrow: longest 125 at frame 32 of 77; barrow: longest 176 at frame 28 of 77; barrow: longest 138 at frame 46 of 78; open: longest 305 at frame 19 of 77; open: longest 211 at frame 47 of 75.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_wake_probe | fb677f27 | pass | 195 | 4.6 | 0 |

test_wake_probe @ fb677f27, lines asked for:
```
WAKEPART --- barrow
WAKEPART f1 25 ms  card true laid true jump true  { "pr.living_valley.gd": 12.1, "before_physics": 10.9 }  { "P.2389": 9.9 }
WAKEPART f4 32 ms  card true laid true jump true  { "pr.title_backdrop.gd": 30.1 }  {  }
WAKEPART f5 29 ms  card true laid true jump true  { "pr.title_backdrop.gd": 26.5 }  {  }
WAKEPART f6 30 ms  card true laid true jump true  { "pr.title_backdrop.gd": 28.6 }  {  }
WAKEPART f17 92 ms  card true laid true jump true  { "pr.title_backdrop.gd": 85.9, "end": 3.4 }  {  }
WAKEPART f24 37 ms  card true laid true jump false  { "pr.title_backdrop.gd": 34.9 }  {  }
WAKEPART f26 105 ms  card false laid true jump false  { "pr.living_valley.gd": 25.2, "pr.region_pager.gd": 6.3, "pr.valley_hud.gd": 49.2, "before_physics": 10.1, "ph.hero_voice.gd": 4.4 }  { "P.2389": 4.9, "P.2390": 5.3, "L.town_life.gd": 4.3, "P.2393": 6.5, "P.2398": 5.3, "HH.1598": 6.0, "H.1457": 6.3, "HP.1656": 42.6, "H.1460": 42.7 }
WAKEPART f27 27 ms  card false laid true jump false  { "pr.living_valley.gd": 15.0 }  { "P.2398": 6.3 }
WAKEPART f28 50 ms  card false laid true jump false  { "pr.living_valley.gd": 31.4, "pr.valley_hud.gd": 3.0, "before_physics": 3.9, "ph.hero_voice.gd": 3.0 }  { "W.178": 12.4, "L.road_life.gd": 12.5, "P.2393": 17.5, "A.490": 5.6, "P.2398": 8.7 }
WAKEPART f29 39 ms  card false laid true jump false  { "pr.living_valley.gd": 18.5, "ph.hero_voice.gd": 3.4 }  { "A.490": 6.4, "P.2398": 10.0 }
WAKEPART f30 41 ms  card false laid true jump false  { "pr.living_valley.gd": 21.6, "pr.valley_hud.gd": 3.8, "ph.hero_voice.gd": 3.8 }  { "P.2389": 5.7, "A.490": 5.5, "P.2398": 8.9 }
WAKEPART f31 38 ms  card false laid true jump false  { "pr.living_valley.gd": 26.3 }  { "L.valley_stories.gd": 6.1, "L.valley_villains.gd": 4.9, "P.2393": 16.0, "P.2398": 4.0 }
WAKEPART f32 125 ms  card false laid true jump false  { "pr.living_valley.gd": 104.3, "pr.valley_hud.gd": 3.8, "before_physics": 3.6, "ph.hero_voice.gd": 3.9 }  { "O.184": 16.1, "L.valley_onward.gd": 17.2, "BT.169": 54.7, "B.325": 10.0, "BT.189": 10.2, "VB.841": 64.9, "V.1241": 65.1, "L.valley_places.gd": 67.5, "P.2393": 88.5, "P.2398": 4.1, "P.2400": 5.5 }
WAKEPART f33 32 ms  card false laid true jump false  { "pr.living_valley.gd": 13.4, "pr.valley_hud.gd": 4.1, "ph.hero_voice.gd": 3.1 }  {  }
WAKEPART f34 37 ms  card false laid true jump false  { "pr.living_valley.gd": 27.9 }  { "V.1229": 5.9, "L.valley_places.gd": 5.9, "P.2393": 12.5, "A.470": 7.7, "P.2398": 9.8 }
WAKEPART f35 30 ms  card false laid true jump false  { "pr.living_valley.gd": 11.1, "pr.valley_we_roads.gd": 7.0 }  {  }
WAKEPART f41 26 ms  card false laid true jump false  { "pr.living_valley.gd": 11.2, "pr.valley_hud.gd": 4.5 }  {  }
WAKEPART f45 36 ms  card false laid true jump false  { "pr.living_valley.gd": 21.2, "pr.region_pager.gd": 3.0 }  { "P.2389": 5.1, "W.178": 5.2, "L.road_life.gd": 5.2, "P.2393": 9.8 }
WAKEPART f46 28 ms  card false laid true jump false  { "pr.living_valley.gd": 16.1 }  { "P.2389": 5.8, "P.2398": 4.5 }
WAKEPART f47 33 ms  card false laid true jump false  { "pr.living_valley.gd": 14.9, "pr.valley_hud.gd": 3.7 }  { "P.2389": 4.9 }
WAKEPART f48 28 ms  card false laid true jump false  { "pr.living_valley.gd": 12.2, "pr.valley_hud.gd": 4.1 }  { "P.2389": 4.5 }
WAKEPART f49 30 ms  card false laid true jump false  { "pr.living_valley.gd": 13.0, "pr.valley_hud.gd": 4.3 }  { "P.2389": 4.8 }
WAKEPART f50 72 ms  card false laid true jump false  { "pr.living_valley.gd": 51.5, "ph.hero_voice.gd": 5.3 }  { "P.2389": 5.0, "B.325": 9.8, "BT.189": 10.0, "VB.841": 11.3, "V.1241": 11.5, "L.valley_places.gd": 12.6, "P.2393": 17.4, "P.2398": 7.4, "P.2400": 18.0 }
WAKEPART f51 35 ms  card false laid true jump false  { "pr.living_valley.gd": 14.4, "pr.valley_hud.gd": 3.7, "ph.hero_voice.gd": 3.5 }  { "P.2389": 4.7, "P.2398": 4.2 }
WAKEPART f52 44 ms  card false laid true jump false  { "pr.living_valley.gd": 26.2, "pr.valley_hud.gd": 3.5, "ph.hero_voice.gd": 4.0 }  { "P.2389": 6.2, "W.178": 5.5, "L.road_life.gd": 5.5, "P.2393": 10.0, "P.2398": 5.0 }
WAKEPART f53 32 ms  card false laid true jump false  { "pr.living_valley.gd": 13.3, "pr.valley_hud.gd": 5.0 }  { "P.2389": 4.5 }
WAKEPART f54 29 ms  card false laid true jump false  { "pr.living_valley.gd": 13.5, "pr.valley_hud.gd": 4.0 }  { "P.2389": 4.8, "P.2398": 4.3 }
WAKEPART f55 25 ms  card false laid true jump false  { "pr.living_valley.gd": 15.5 }  { "P.2389": 5.2, "P.2398": 4.4 }
WAKEPART f56 26 ms  card false laid true jump false  { "pr.living_valley.gd": 12.2 }  { "P.2389": 4.3 }
WAKEPART f58 27 ms  card false laid true jump false  { "pr.living_valley.gd": 12.7, "pr.valley_hud.gd": 3.4 }  { "P.2389": 5.0 }
WAKEPART f59 32 ms  card false laid true jump false  { "pr.living_valley.gd": 16.9, "pr.valley_hud.gd": 3.8 }  { "P.2389": 4.7, "P.2398": 5.5 }
WAKEPART f60 32 ms  card false laid true jump false  { "pr.living_valley.gd": 21.7 }  { "P.2389": 4.4, "W.178": 5.4, "L.road_life.gd": 5.4, "P.2393": 10.4, "P.2398": 4.1 }
WAKEPART f61 27 ms  card false laid true jump false  { "pr.living_valley.gd": 12.9 }  { "P.2389": 4.6 }
WAKEPART f62 32 ms  card false laid true jump false  { "pr.living_valley.gd": 13.2, "pr.valley_hud.gd": 3.7 }  { "P.2389": 4.7 }
WAKEPART f63 26 ms  card false laid true jump false  { "pr.living_valley.gd": 15.0, "pr.valley_hud.gd": 3.4 }  { "P.2389": 4.4, "P.2398": 4.7 }
WAKEPART f64 34 ms  card false laid true jump false  { "pr.living_valley.gd": 19.1, "pr.valley_hud.gd": 4.2 }  { "P.2389": 4.5, "P.2393": 8.7 }
WAKEPART f65 37 ms  card false laid true jump false  { "pr.living_valley.gd": 22.2 }  { "P.2389": 4.9, "L.valley_places.gd": 4.1, "P.2393": 9.6, "P.2398": 5.1 }
WAKEPART f66 33 ms  card false laid true jump false  { "pr.living_valley.gd": 16.5, "before_physics": 3.2 }  { "P.2389": 4.8, "P.2393": 5.1 }
WAKEPART f67 44 ms  card false laid true jump false  { "pr.living_valley.gd": 23.0, "pr.valley_hud.gd": 3.8, "ph.hero_voice.gd": 3.8 }  { "P.2389": 7.6, "P.2390": 4.2, "P.2398": 5.3 }
WAKEPART f68 45 ms  card false laid true jump false  { "pr.living_valley.gd": 27.7, "pr.valley_hud.gd": 3.4, "ph.hero_voice.gd": 3.8 }  { "P.2389": 10.3, "W.178": 5.3, "L.road_life.gd": 5.3, "P.2393": 10.4, "P.2398": 4.6 }
WAKEPART f69 29 ms  card false laid true jump false  { "pr.living_valley.gd": 14.1, "pr.valley_hud.gd": 3.8 }  { "P.2389": 5.0, "P.2398": 4.2 }
WAKEPART f70 31 ms  card false laid true jump false  { "pr.living_valley.gd": 15.4 }  { "P.2389": 4.4, "P.2398": 4.8 }
WAKEPART f71 26 ms  card false laid true jump false  { "pr.living_valley.gd": 13.8 }  { "P.2389": 4.7 }
WAKEPART f72 26 ms  card false laid true jump false  { "pr.living_valley.gd": 11.6, "pr.valley_hud.gd": 4.0 }  { "P.2389": 4.1 }
WAKEPART f74 28 ms  card false laid true jump false  { "pr.living_valley.gd": 14.1, "pr.valley_hud.gd": 3.8 }  { "P.2389": 4.5, "P.2398": 4.4 }
WAKEPART f76 34 ms  card false laid true jump false  { "pr.living_valley.gd": 21.1 }  { "P.2389": 4.4, "W.178": 5.4, "L.road_life.gd": 5.5, "P.2393": 10.1, "P.2398": 4.6 }
WAKEPART longest 125 at frame 32 of 77
WAKEPART --- barrow
WAKEPART f4 49 ms  card true laid true jump true  { "pr.title_backdrop.gd": 47.2 }  {  }
WAKEPART f6 27 ms  card true laid true jump true  { "pr.title_backdrop.gd": 24.7 }  {  }
WAKEPART f17 70 ms  card true laid true jump true  { "pr.title_backdrop.gd": 65.7 }  {  }
WAKEPART f20 28 ms  card true laid false jump true  { "pr.first": 25.7 }  {  }
WAKEPART f24 40 ms  card true laid true jump false  { "pr.title_backdrop.gd": 37.9 }  {  }
WAKEPART f26 120 ms  card false laid true jump false  { "pr.living_valley.gd": 28.6, "pr.valley_hud.gd": 71.6, "ph.hero_voice.gd": 5.7 }  { "P.2389": 5.2, "P.2390": 7.1, "P.2393": 6.2, "P.2398": 4.9, "HP.1656": 68.9, "H.1460": 68.9 }
WAKEPART f27 42 ms  card false laid true jump false  { "pr.living_valley.gd": 15.6, "pr.realm_arrivals_view.gd": 3.1, "ph.hero_voice.gd": 5.3 }  { "P.2389": 5.0, "P.2398": 4.3 }
WAKEPART f28 176 ms  card false laid true jump false  { "pr.living_valley.gd": 141.9, "pr.valley_hud.gd": 13.1, "ph.hero_voice.gd": 6.2 }  { "P.2389": 6.5, "O.184": 5.9, "L.valley_onward.gd": 6.1, "BT.169": 57.9, "B.325": 4.6, "BT.189": 4.9, "VB.841": 62.8, "V.1241": 63.0, "L.valley_places.gd": 69.4, "L.town_life.gd": 25.6, "P.2393": 105.2, "P.2398": 4.2, "P.2400": 23.6, "H.1460": 10.7 }
WAKEPART f29 34 ms  card false laid true jump false  { "pr.living_valley.gd": 17.4, "ph.hero_voice.gd": 3.7 }  { "P.2389": 5.5, "P.2398": 4.2 }
WAKEPART f30 74 ms  card false laid true jump false  { "pr.living_valley.gd": 52.7, "pr.valley_hud.gd": 4.0, "ph.hero_voice.gd": 5.6 }  { "W.178": 37.6, "L.road_life.gd": 37.7, "P.2393": 42.1, "P.2398": 4.3 }
WAKEPART f31 33 ms  card false laid true jump false  { "pr.living_valley.gd": 18.4, "pr.valley_hud.gd": 3.9 }  { "P.2389": 6.1, "P.2398": 4.7 }
WAKEPART f32 28 ms  card false laid true jump false  { "pr.living_valley.gd": 14.1, "pr.valley_hud.gd": 3.7 }  { "P.2389": 5.0 }
WAKEPART f33 29 ms  card false laid true jump false  { "pr.living_valley.gd": 14.0, "pr.valley_hud.gd": 4.7, "ph.hero_voice.gd": 3.0 }  { "P.2389": 5.0 }
WAKEPART f34 66 ms  card false laid true jump false  { "pr.living_valley.gd": 29.6, "pr.valley_world.gd": 8.1, "before_physics": 5.8, "ph.hero_voice.gd": 7.2, "end": 5.4 }  { "P.2389": 5.3, "A.486": 12.3, "P.2398": 17.4 }
WAKEPART f35 75 ms  card false laid true jump false  { "pr.living_valley.gd": 31.1, "pr.valley_hud.gd": 6.9, "pr.valley_we_roads.gd": 5.2, "ph.hero_voice.gd": 9.6, "ph.notice_toast_bar.gd": 4.0, "end": 5.2 }  { "P.2389": 8.9, "L.valley_places.gd": 4.1, "P.2393": 6.3, "A.470": 5.0, "P.2398": 8.0, "P.2424": 5.1, "H.1455": 5.3 }
WAKEPART f36 97 ms  card false laid true jump false  { "pr.living_valley.gd": 72.8, "pr.valley_hud.gd": 4.8, "ph.hero_voice.gd": 6.1 }  { "P.2389": 9.1, "P.2390": 6.0, "V.1229": 22.8, "L.valley_places.gd": 22.8, "W.178": 8.4, "L.road_life.gd": 8.6, "L.valley_skills_life.gd": 4.5, "P.2393": 40.0, "A.467": 4.3, "P.2398": 9.7, "P.2402": 5.4 }
WAKEPART f37 57 ms  card false laid true jump false  { "pr.living_valley.gd": 32.8, "pr.valley_hud.gd": 4.9, "ph.hero_voice.gd": 5.9 }  { "P.2389": 4.7, "L.valley_stories.gd": 7.1, "L.valley_villains.gd": 6.3, "P.2393": 19.9 }
WAKEPART f38 103 ms  card false laid true jump false  { "pr.living_valley.gd": 79.5, "pr.valley_hud.gd": 4.7, "ph.hero_voice.gd": 5.8 }  { "P.2389": 5.0, "B.325": 11.2, "BT.189": 11.3, "VB.841": 12.3, "V.1241": 12.6, "L.valley_places.gd": 14.0, "L.town_life.gd": 29.4, "P.2393": 48.2, "P.2398": 5.1, "P.2400": 16.9 }
WAKEPART f39 39 ms  card false laid true jump false  { "pr.living_valley.gd": 13.9, "before_physics": 4.8, "ph.hero_voice.gd": 5.6 }  { "P.2389": 4.5 }
WAKEPART f40 53 ms  card false laid true jump false  { "pr.living_valley.gd": 34.6, "ph.hero_voice.gd": 4.7 }  { "P.2389": 10.8, "W.178": 4.8, "L.road_life.gd": 5.0, "P.2393": 12.9, "P.2398": 5.8 }
WAKEPART f41 31 ms  card false laid true jump false  { "pr.living_valley.gd": 14.8, "pr.valley_hud.gd": 4.9, "ph.hero_voice.gd": 3.2 }  { "P.2389": 4.8, "P.2398": 4.1 }
WAKEPART f42 27 ms  card false laid true jump false  { "pr.living_valley.gd": 13.5, "pr.valley_hud.gd": 3.9, "ph.hero_voice.gd": 3.0 }  { "P.2389": 4.9 }
WAKEPART f43 45 ms  card false laid true jump false  { "pr.living_valley.gd": 16.0, "pr.valley_hud.gd": 12.1, "ph.hero_voice.gd": 5.5 }  { "P.2389": 5.0, "P.2398": 4.8, "H.1460": 9.1 }
WAKEPART f44 38 ms  card false laid true jump false  { "pr.living_valley.gd": 18.7, "ph.hero_voice.gd": 4.7 }  { "P.2389": 9.7 }
WAKEPART f45 36 ms  card false laid true jump false  { "pr.living_valley.gd": 13.7, "pr.valley_hud.gd": 6.2, "ph.hero_voice.gd": 3.0 }  { "P.2389": 4.4 }
WAKEPART f46 33 ms  card false laid true jump false  { "pr.living_valley.gd": 18.6, "pr.valley_hud.gd": 3.3 }  { "P.2389": 7.2, "P.2398": 4.4 }
WAKEPART f47 56 ms  card false laid true jump false  { "pr.living_valley.gd": 25.2, "pr.valley_hud.gd": 3.8, "pr.perf_telemetry_hud.gd": 4.4, "before_physics": 5.5, "ph.hero_voice.gd": 4.1, "ph.loading_veil.gd": 4.0 }  { "P.2389": 4.5, "W.178": 5.2, "L.road_life.gd": 5.3, "P.2393": 10.6, "P.2398": 6.7 }
WAKEPART f48 38 ms  card false laid true jump false  { "pr.living_valley.gd": 17.8, "pr.valley_hud.gd": 4.3 }  { "P.2389": 6.3, "P.2398": 5.1 }
WAKEPART f49 30 ms  card false laid true jump false  { "pr.living_valley.gd": 16.8 }  { "P.2389": 5.2, "P.2398": 4.9 }
WAKEPART f50 67 ms  card false laid true jump false  { "pr.living_valley.gd": 45.4, "pr.valley_hud.gd": 4.6, "ph.hero_voice.gd": 5.6 }  { "P.2389": 4.6, "L.town_life.gd": 25.8, "P.2393": 34.2 }
WAKEPART f51 46 ms  card false laid true jump false  { "pr.living_valley.gd": 25.5, "pr.valley_hud.gd": 3.4, "ph.hero_voice.gd": 4.6 }  { "P.2389": 7.1, "A.470": 5.9, "P.2398": 8.5 }
WAKEPART f52 35 ms  card false laid true jump false  { "pr.living_valley.gd": 18.4, "pr.valley_hud.gd": 3.4, "ph.hero_voice.gd": 4.3 }  { "P.2389": 5.0, "P.2398": 8.5 }
WAKEPART f53 37 ms  card false laid true jump false  { "pr.living_valley.gd": 21.7, "pr.valley_hud.gd": 4.4 }  { "P.2389": 4.7, "W.178": 4.5, "L.road_life.gd": 4.6, "P.2393": 8.7, "P.2398": 5.4 }
WAKEPART f54 28 ms  card false laid true jump false  { "pr.living_valley.gd": 16.0, "ph.hero_voice.gd": 3.1 }  { "P.2389": 4.6, "P.2398": 4.5 }
WAKEPART f55 29 ms  card false laid true jump false  { "pr.living_valley.gd": 15.3, "ph.flagon_door.gd": 5.6 }  { "P.2389": 6.5, "P.2398": 4.3 }
WAKEPART f58 28 ms  card false laid true jump false  { "pr.living_valley.gd": 16.4, "pr.valley_hud.gd": 3.5 }  { "A.459": 4.1, "P.2398": 8.4 }
WAKEPART f63 26 ms  card false laid true jump false  { "pr.living_valley.gd": 17.2 }  { "P.2393": 6.5 }
WAKEPART f66 29 ms  card false laid true jump false  { "pr.living_valley.gd": 14.0, "pr.valley_hud.gd": 4.9 }  { "P.2389": 4.6 }
WAKEPART f67 33 ms  card false laid true jump false  { "pr.living_valley.gd": 21.7, "pr.valley_hud.gd": 4.0 }  { "P.2389": 4.3, "L.valley_places.gd": 4.2, "P.2393": 9.7, "P.2398": 4.4 }
WAKEPART f68 32 ms  card false laid true jump false  { "pr.living_valley.gd": 16.4, "pr.valley_hud.gd": 4.9 }  { "P.2389": 4.5, "P.2398": 4.3 }
WAKEPART f70 77 ms  card false laid true jump false  { "pr.living_valley.gd": 16.2, "pr.valley_hud.gd": 3.5, "pr.valley_we_roads.gd": 17.5, "ph.hero_voice.gd": 22.7, "end": 5.0 }  { "P.2389": 6.0 }
WAKEPART f71 39 ms  card false laid true jump false  { "pr.living_valley.gd": 15.0, "pr.valley_hud.gd": 5.2, "ph.hero_voice.gd": 5.9 }  { "P.2389": 4.8, "P.2398": 4.1 }
WAKEPART f72 40 ms  card false laid true jump false  { "pr.living_valley.gd": 24.0, "pr.valley_hud.gd": 3.3, "ph.hero_voice.gd": 3.9 }  { "P.2389": 4.7, "W.178": 5.0, "L.road_life.gd": 5.0, "P.2393": 9.8, "P.2398": 6.1 }
WAKEPART f73 30 ms  card false laid true jump false  { "pr.living_valley.gd": 15.6, "pr.valley_hud.gd": 4.3, "ph.hero_voice.gd": 3.1 }  { "P.2389": 5.0 }
WAKEPART f74 28 ms  card false laid true jump false  { "pr.living_valley.gd": 14.6 }  { "P.2389": 4.6 }
WAKEPART f75 29 ms  card false laid true jump false  { "pr.living_valley.gd": 14.5, "ph.hero_voice.gd": 4.2 }  { "P.2389": 4.4, "P.2398": 5.4 }
WAKEPART f76 34 ms  card false laid true jump false  { "pr.living_valley.gd": 14.2, "pr.valley_hud.gd": 4.2 }  { "P.2389": 4.8 }
WAKEPART f77 31 ms  card false laid true jump false  { "pr.living_valley.gd": 15.6, "pr.valley_hud.gd": 3.6 }  { "P.2389": 5.7 }
WAKEPART longest 176 at frame 28 of 77
WAKEPART --- barrow
WAKEPART f4 32 ms  card true laid true jump true  { "pr.title_backdrop.gd": 30.3 }  {  }
WAKEPART f7 33 ms  card true laid true jump true  { "pr.title_backdrop.gd": 28.9 }  {  }
WAKEPART f18 60 ms  card true laid true jump true  { "pr.title_backdrop.gd": 54.3 }  {  }
WAKEPART f27 138 ms  card false laid true jump false  { "pr.living_valley.gd": 18.5, "pr.region_pager.gd": 7.0, "pr.valley_hud.gd": 82.4, "before_physics": 12.2, "ph.hero_voice.gd": 4.3, "end": 3.9 }  { "P.2389": 4.4, "P.2390": 4.5, "HP.1656": 80.3, "H.1460": 80.3 }
WAKEPART f28 98 ms  card false laid true jump false  { "pr.living_valley.gd": 76.6, "ph.hero_voice.gd": 4.2 }  { "P.2389": 8.0, "V.1229": 5.0, "L.valley_places.gd": 5.0, "W.178": 50.3, "L.road_life.gd": 50.4, "L.valley_skill_book_life.gd": 4.5, "P.2393": 62.2 }
WAKEPART f29 60 ms  card false laid true jump false  { "pr.living_valley.gd": 43.8, "ph.hero_voice.gd": 4.1 }  { "BT.169": 4.8, "VB.841": 5.9, "V.1241": 6.1, "L.valley_places.gd": 8.5, "L.town_life.gd": 12.7, "P.2393": 28.5, "P.2400": 4.8 }
WAKEPART f36 46 ms  card false laid true jump false  { "pr.living_valley.gd": 31.3, "pr.valley_hud.gd": 3.5 }  { "P.2389": 4.2, "V.1229": 13.2, "L.valley_places.gd": 13.2, "W.178": 4.4, "L.road_life.gd": 4.5, "P.2393": 21.0 }
WAKEPART f37 28 ms  card false laid true jump false  { "pr.living_valley.gd": 13.3, "pr.valley_hud.gd": 3.6, "ph.hero_voice.gd": 3.5 }  { "P.2389": 4.6 }
WAKEPART f39 31 ms  card false laid true jump false  { "pr.living_valley.gd": 15.3, "pr.valley_hud.gd": 5.4 }  { "P.2389": 4.6, "P.2398": 4.7 }
WAKEPART f40 31 ms  card false laid true jump false  { "pr.living_valley.gd": 14.4 }  { "P.2389": 4.4 }
WAKEPART f41 28 ms  card false laid true jump false  { "pr.living_valley.gd": 14.3, "ph.hero_voice.gd": 3.3 }  { "P.2389": 5.0 }
WAKEPART f43 28 ms  card false laid true jump false  { "pr.living_valley.gd": 16.2, "pr.valley_hud.gd": 3.2 }  { "P.2389": 4.8, "P.2398": 4.8 }
WAKEPART f44 54 ms  card false laid true jump false  { "pr.living_valley.gd": 36.4, "pr.valley_hud.gd": 4.8, "ph.hero_voice.gd": 4.0 }  { "P.2389": 5.3, "L.valley_stories.gd": 11.2, "L.valley_villains.gd": 5.5, "P.2393": 22.8, "P.2398": 4.1 }
WAKEPART f45 44 ms  card false laid true jump false  { "pr.living_valley.gd": 25.8, "ph.hero_voice.gd": 4.1 }  { "P.2389": 5.0, "W.178": 4.2, "L.road_life.gd": 4.3, "P.2393": 8.3, "A.470": 7.3, "P.2398": 9.8 }
WAKEPART f46 93 ms  card false laid true jump false  { "pr.living_valley.gd": 72.8, "ph.hero_voice.gd": 5.7 }  { "P.2389": 5.0, "V.1241": 4.0, "L.valley_places.gd": 5.1, "L.town_life.gd": 29.0, "P.2393": 38.7, "P.2398": 4.8, "P.2400": 19.0 }
WAKEPART f47 31 ms  card false laid true jump false  { "pr.living_valley.gd": 13.6, "pr.valley_hud.gd": 3.5, "ph.hero_voice.gd": 3.7 }  { "P.2389": 4.9 }
WAKEPART f48 30 ms  card false laid true jump false  { "pr.living_valley.gd": 16.9, "pr.valley_hud.gd": 3.5 }  { "P.2389": 5.3, "P.2398": 5.2 }
WAKEPART f49 25 ms  card false laid true jump false  { "pr.living_valley.gd": 11.5, "pr.valley_hud.gd": 4.4 }  { "P.2389": 4.1 }
WAKEPART f50 56 ms  card false laid true jump false  { "pr.living_valley.gd": 40.1, "ph.hero_voice.gd": 4.5 }  { "P.2389": 4.8, "P.2390": 24.7, "P.2398": 6.5 }
WAKEPART f51 36 ms  card false laid true jump false  { "pr.living_valley.gd": 23.0, "pr.valley_hud.gd": 3.6, "ph.hero_voice.gd": 3.1 }  { "P.2389": 4.5, "W.178": 4.7, "L.road_life.gd": 4.8, "P.2393": 9.4, "P.2398": 4.9 }
WAKEPART f52 28 ms  card false laid true jump false  { "pr.living_valley.gd": 14.4, "pr.valley_hud.gd": 4.0, "ph.hero_voice.gd": 3.0 }  { "P.2389": 4.6 }
WAKEPART f53 29 ms  card false laid true jump false  { "pr.living_valley.gd": 15.0, "pr.valley_hud.gd": 3.2 }  { "P.2389": 4.9 }
WAKEPART f54 33 ms  card false laid true jump false  { "pr.living_valley.gd": 15.8, "pr.valley_hud.gd": 4.4 }  { "P.2389": 4.4, "P.2398": 5.4 }
WAKEPART f58 35 ms  card false laid true jump false  { "pr.living_valley.gd": 15.5, "pr.valley_hud.gd": 3.6, "ph.hero_voice.gd": 6.9 }  { "P.2389": 4.4, "P.2398": 5.4 }
WAKEPART f59 57 ms  card false laid true jump false  { "pr.living_valley.gd": 21.9, "pr.valley_hud.gd": 5.2, "before_physics": 3.2, "ph.caption_strip.gd": 4.1, "end": 9.2 }  { "P.2389": 13.4 }
WAKEPART f60 101 ms  card false laid true jump false  { "pr.living_valley.gd": 68.4, "pr.voxel_rig.gd": 4.0, "before_physics": 11.1, "ph.hero_voice.gd": 5.6 }  { "P.2389": 21.2, "L.valley_faction_hall.gd": 10.4, "W.178": 8.9, "L.road_life.gd": 8.9, "L.valley_skill_book_life.gd": 8.4, "P.2393": 31.8, "P.2400": 9.2 }
WAKEPART f61 57 ms  card false laid true jump false  { "pr.living_valley.gd": 39.4, "ph.hero_voice.gd": 5.2 }  { "P.2389": 5.0, "L.town_life.gd": 17.6, "P.2393": 23.2, "P.2398": 5.3 }
WAKEPART f62 45 ms  card false laid true jump false  { "pr.living_valley.gd": 13.5, "pr.valley_hud.gd": 3.9, "ph.hero_voice.gd": 17.1 }  { "P.2389": 4.3, "P.2398": 4.7 }
WAKEPART f63 34 ms  card false laid true jump false  { "pr.living_valley.gd": 18.6, "pr.valley_hud.gd": 3.2, "ph.hero_voice.gd": 4.4 }  { "P.2389": 7.2, "P.2398": 6.2 }
WAKEPART f64 36 ms  card false laid true jump false  { "pr.living_valley.gd": 16.1, "pr.valley_hud.gd": 9.2, "ph.hero_voice.gd": 3.1 }  { "P.2389": 4.7, "P.2398": 5.3, "H.1460": 7.8 }
WAKEPART f65 91 ms  card false laid true jump false  { "pr.living_valley.gd": 28.4, "pr.player_controller.gd": 6.2, "pr.valley_hud.gd": 10.3, "before_physics": 12.6, "ph.hero_voice.gd": 4.3, "ph.caption_strip.gd": 16.1, "end": 4.8 }  { "P.2389": 4.2, "W.178": 4.8, "L.road_life.gd": 4.8, "P.2393": 9.4, "A.493": 8.5, "P.2398": 12.0, "H.1460": 8.6 }
WAKEPART f66 90 ms  card false laid true jump false  { "pr.living_valley.gd": 25.8, "pr.region_pager.gd": 10.4, "pr.valley_hud.gd": 10.8, "before_physics": 25.8, "ph.hero_voice.gd": 8.7 }  { "P.2389": 8.7, "L.valley_magic_life.gd": 4.4, "P.2393": 6.4, "A.470": 5.2, "P.2398": 7.5, "H.1460": 9.6 }
WAKEPART f67 43 ms  card false laid true jump false  { "pr.living_valley.gd": 27.1, "ph.hero_voice.gd": 3.6 }  { "P.2390": 5.2, "A.470": 6.9, "A.508": 4.1, "P.2398": 13.6 }
WAKEPART f68 29 ms  card false laid true jump false  { "pr.living_valley.gd": 12.2, "ph.weapon_trail_vfx.gd": 4.0 }  {  }
WAKEPART f69 29 ms  card false laid true jump false  { "pr.living_valley.gd": 13.6, "pr.valley_hud.gd": 3.4, "pr.valley_water.gd": 4.2 }  { "P.2389": 7.3 }
WAKEPART f70 55 ms  card false laid true jump false  { "pr.living_valley.gd": 23.1, "before_physics": 14.1, "end": 5.0 }  { "S.158": 4.1, "L.valley_open_sky.gd": 4.2, "P.2393": 10.1, "P.2398": 5.7 }
WAKEPART f71 83 ms  card false laid true jump false  { "pr.living_valley.gd": 36.2, "before_physics": 24.7, "ph.hero_voice.gd": 5.7, "end": 5.0 }  { "P.2389": 27.0 }
WAKEPART f72 58 ms  card false laid true jump false  { "pr.living_valley.gd": 25.5, "before_physics": 10.4, "ph.launcher.gd": 5.2, "ph.hero_voice.gd": 5.5 }  { "P.2389": 4.2, "L.place_troubles.gd": 4.1, "P.2393": 12.0, "P.2398": 5.4 }
WAKEPART f73 59 ms  card false laid true jump false  { "pr.first": 4.2, "pr.living_valley.gd": 24.0, "pr.valley_hud.gd": 7.5, "before_physics": 6.0, "ph.launcher.gd": 4.9, "ph.hero_voice.gd": 4.3 }  { "P.2389": 8.1, "R.678": 4.2, "A.452": 4.3, "P.2398": 6.7, "P.2424": 4.8, "HH.1577": 4.4, "H.1457": 5.2 }
WAKEPART f74 57 ms  card false laid true jump false  { "pr.living_valley.gd": 14.2, "pr.valley_hud.gd": 5.0, "before_physics": 17.6, "ph.hero_voice.gd": 6.5 }  { "P.2389": 4.2, "P.2398": 5.1 }
WAKEPART f75 91 ms  card false laid true jump false  { "pr.living_valley.gd": 35.1, "pr.region_pager.gd": 5.3, "pr.valley_hud.gd": 25.9, "before_physics": 4.5, "ph.launcher.gd": 7.0, "ph.hero_voice.gd": 4.0, "end": 3.5 }  { "P.2389": 7.6, "W.178": 15.0, "L.road_life.gd": 15.0, "P.2393": 18.4, "A.429": 4.4, "P.2398": 6.9, "H.1460": 24.7 }
WAKEPART f76 55 ms  card false laid true jump false  { "pr.living_valley.gd": 21.8, "pr.valley_water.gd": 4.1, "before_physics": 8.2, "ph.hero_voice.gd": 4.4, "end": 5.1 }  { "W.178": 9.4, "L.road_life.gd": 9.5, "P.2393": 11.1 }
WAKEPART f77 65 ms  card false laid true jump false  { "pr.living_valley.gd": 34.6, "pr.region_pager.gd": 5.4, "pr.valley_hud.gd": 6.9, "before_physics": 6.6, "ph.hero_voice.gd": 4.6 }  { "P.2389": 5.4, "W.178": 11.9, "L.road_life.gd": 11.9, "P.2393": 14.2, "A.470": 9.5, "P.2398": 11.4, "H.1460": 5.8 }
WAKEPART f78 61 ms  card false laid true jump false  { "pr.living_valley.gd": 19.2, "pr.region_pager.gd": 6.9, "pr.valley_hud.gd": 6.7, "pr.valley_siege_look.gd": 4.1, "before_physics": 8.8, "ph.hero_voice.gd": 4.6 }  { "P.2393": 5.2, "P.2398": 6.6, "H.1460": 5.7 }
WAKEPART longest 138 at frame 46 of 78
WAKEPART --- open
WAKEPART f1 27 ms  card true laid true jump false  { "pr.living_valley.gd": 24.7 }  { "P.2389": 8.5, "P.2393": 7.6, "P.2398": 4.8 }
WAKEPART f4 32 ms  card true laid true jump false  { "pr.title_backdrop.gd": 29.6 }  {  }
WAKEPART f6 27 ms  card true laid true jump false  { "pr.title_backdrop.gd": 24.2 }  {  }
WAKEPART f17 114 ms  card true laid true jump false  { "pr.title_backdrop.gd": 110.1 }  {  }
WAKEPART f19 305 ms  card true laid true jump true  { "pr.title_backdrop.gd": 264.7, "before_physics": 35.8 }  {  }
WAKEPART f21 71 ms  card true laid true jump false  { "pr.title_backdrop.gd": 68.2 }  {  }
WAKEPART f23 140 ms  card false laid true jump false  { "pr.living_valley.gd": 29.4, "pr.valley_hud.gd": 82.5, "ph.hero_voice.gd": 6.3 }  { "P.2390": 7.9, "P.2393": 8.1, "P.2398": 5.8, "HP.1656": 79.0, "H.1460": 79.0 }
WAKEPART f24 64 ms  card false laid true jump false  { "pr.living_valley.gd": 18.7, "before_physics": 7.4, "ph.hero_voice.gd": 16.7, "ph.valley_homestead.gd": 5.5, "end": 3.4 }  { "P.2393": 4.8, "P.2398": 6.3 }
WAKEPART f25 123 ms  card false laid true jump false  { "pr.first": 3.4, "pr.living_valley.gd": 58.2, "pr.region_pager.gd": 10.1, "pr.valley_hud.gd": 6.9, "before_physics": 25.8, "ph.hero_voice.gd": 8.9 }  { "L.valley_companion_life.gd": 17.6, "P.2393": 19.7, "R.678": 12.3, "A.452": 12.5, "A.502": 16.1, "P.2398": 33.0, "H.1460": 6.2 }
WAKEPART f26 94 ms  card false laid true jump false  { "pr.living_valley.gd": 47.8, "pr.valley_hud.gd": 5.3, "before_physics": 20.5, "ph.hero_voice.gd": 9.3 }  { "P.2389": 6.5, "L.plot_life.gd": 12.4, "P.2393": 15.4, "A.470": 14.1, "P.2398": 18.1, "P.2402": 5.4, "H.1460": 4.6 }
WAKEPART f27 136 ms  card false laid true jump false  { "pr.living_valley.gd": 55.1, "pr.db_boss_live.gd": 4.2, "pr.valley_economy_binding.gd": 4.5, "pr.voxel_rig.gd": 4.0, "before_physics": 24.7, "ph.hero_voice.gd": 27.2 }  { "L.valley_companion_life.gd": 9.9, "L.valley_homes_life.gd": 4.5, "W.178": 17.1, "L.road_life.gd": 17.2, "P.2393": 35.9, "A.433": 5.0, "A.490": 4.8, "P.2398": 13.1 }
WAKEPART f28 80 ms  card false laid true jump false  { "pr.living_valley.gd": 37.3, "pr.valley_hud.gd": 7.0, "pr.": 4.9, "before_physics": 14.2, "ph.hero_voice.gd": 5.3 }  { "L.valley_companion_life.gd": 9.9, "W.178": 6.8, "L.road_life.gd": 6.9, "P.2393": 19.1, "A.467": 4.2, "P.2398": 8.5, "P.2402": 5.2, "HH.1577": 4.5, "H.1457": 4.7 }
WAKEPART f29 70 ms  card false laid true jump false  { "pr.living_valley.gd": 31.0, "pr.valley_spell_hud.gd": 4.2, "before_physics": 13.6, "ph.hero_voice.gd": 9.3 }  { "P.2390": 5.8, "W.178": 6.9, "L.road_life.gd": 7.0, "P.2393": 10.2, "R.678": 4.3, "A.452": 4.4, "P.2398": 7.1, "P.2408": 4.1 }
WAKEPART f30 226 ms  card false laid true jump false  { "pr.living_valley.gd": 155.3, "pr.player_controller.gd": 4.4, "pr.valley_hud.gd": 9.4, "pr.perf_telemetry_hud.gd": 5.5, "pr.valley_lord_works.gd": 10.0, "before_physics": 5.6, "ph.hero_voice.gd": 7.8, "ph.valley_we_ice.gd": 6.3, "ph.voxel_rig.gd": 5.6 }  { "L.valley_companion_life.gd": 5.9, "L.valley_hunting_law.gd": 4.2, "O.184": 9.9, "L.valley_onward.gd": 10.0, "V.1235": 5.6, "BT.169": 13.5, "BD.400": 56.4, "BT.191": 56.9, "VB.841": 71.7, "V.1241": 71.9, "V.1242": 25.9, "L.valley_places.gd": 104.8, "P.2393": 132.2, "A.470": 5.2, "P.2398": 10.8, "P.2400": 6.8, "H.1457": 4.5, "H.1460": 4.7 }
WAKEPART f31 63 ms  card false laid true jump false  { "pr.first": 4.8, "pr.living_valley.gd": 34.4, "ph.hero_voice.gd": 5.2 }  { "L.council_hall.gd": 4.1, "V.1229": 9.9, "L.valley_places.gd": 9.9, "W.178": 6.5, "L.road_life.gd": 6.6, "P.2393": 25.7, "P.2398": 4.2 }
WAKEPART f32 34 ms  card false laid true jump false  { "pr.living_valley.gd": 14.2, "ph.hero_voice.gd": 8.2 }  { "P.2398": 5.0 }
WAKEPART f33 30 ms  card false laid true jump false  { "pr.living_valley.gd": 10.5, "pr.valley_hud.gd": 5.4, "ph.hero_voice.gd": 3.4 }  {  }
WAKEPART f34 37 ms  card false laid true jump false  { "pr.living_valley.gd": 18.9, "pr.valley_hud.gd": 3.1 }  { "P.2398": 9.6 }
WAKEPART f35 70 ms  card false laid true jump false  { "pr.living_valley.gd": 48.4, "pr.region_pager.gd": 3.5, "pr.valley_hud.gd": 3.0, "ph.hero_voice.gd": 3.8 }  { "P.2393": 7.1, "A.460": 13.3, "A.470": 4.5, "P.2398": 21.1, "P.2402": 15.1 }
WAKEPART f37 115 ms  card false laid true jump false  { "pr.living_valley.gd": 71.8, "pr.valley_hud.gd": 8.6, "pr.valley_lord_works.gd": 8.2, "ph.launcher.gd": 3.7, "ph.hero_voice.gd": 5.4 }  { "P.2390": 17.6, "W.178": 4.4, "L.road_life.gd": 4.5, "L.valley_stories.gd": 16.4, "L.valley_villains.gd": 5.7, "P.2393": 36.5, "A.470": 5.4, "P.2398": 11.1, "H.1450": 4.1 }
WAKEPART f38 65 ms  card false laid true jump false  { "pr.living_valley.gd": 26.8, "pr.valley_world.gd": 4.2, "pr.valley_hud.gd": 7.4, "pr.": 9.1, "ph.hero_voice.gd": 5.0 }  { "A.449": 4.1, "A.493": 9.4, "P.2398": 17.6, "H.1460": 6.6 }
WAKEPART f40 51 ms  card false laid true jump false  { "pr.living_valley.gd": 31.9, "ph.hero_voice.gd": 3.5 }  { "P.2393": 12.3, "P.2400": 12.4 }
WAKEPART f43 31 ms  card false laid true jump false  { "pr.living_valley.gd": 16.5 }  { "P.2393": 8.7 }
WAKEPART f45 36 ms  card false laid true jump false  { "pr.living_valley.gd": 11.2, "ph.hero_voice.gd": 14.3 }  { "P.2398": 4.2 }
WAKEPART f46 33 ms  card false laid true jump false  { "pr.living_valley.gd": 21.2 }  { "P.2424": 10.4 }
WAKEPART f49 38 ms  card false laid true jump false  { "pr.living_valley.gd": 13.6, "before_physics": 3.8, "ph.valley_talk.gd": 4.0, "end": 3.7 }  { "P.2398": 4.9 }
WAKEPART f50 50 ms  card false laid true jump false  { "pr.living_valley.gd": 14.7, "pr.region_pager.gd": 20.5, "pr.valley_hud.gd": 4.5 }  { "L.town_life.gd": 4.4, "P.2393": 6.6 }
WAKEPART f52 31 ms  card false laid true jump false  { "pr.living_valley.gd": 15.6 }  { "P.2393": 7.0, "P.2398": 4.8 }
WAKEPART f57 47 ms  card false laid true jump false  { "pr.living_valley.gd": 34.0 }  { "B.325": 4.6, "BT.189": 5.0, "BD.400": 14.0, "BT.191": 14.1, "VB.841": 19.5, "V.1241": 19.7, "L.valley_places.gd": 20.4, "P.2393": 28.0 }
WAKEPART f62 32 ms  card false laid true jump false  { "pr.living_valley.gd": 16.4 }  { "P.2393": 8.0, "P.2398": 4.6 }
WAKEPART f65 35 ms  card false laid true jump false  { "pr.living_valley.gd": 13.1, "ph.hero_voice.gd": 5.2, "end": 6.0 }  { "P.2398": 6.0 }
WAKEPART f66 34 ms  card false laid true jump false  { "pr.living_valley.gd": 19.3, "ph.hero_voice.gd": 3.1 }  { "P.2390": 6.1 }
WAKEPART f68 28 ms  card false laid true jump false  { "pr.living_valley.gd": 12.1, "ph.hero_voice.gd": 3.6 }  { "P.2398": 4.3 }
WAKEPART f69 36 ms  card false laid true jump false  { "pr.living_valley.gd": 19.6, "ph.hero_voice.gd": 6.1 }  { "P.2390": 5.2, "P.2398": 7.3 }
WAKEPART f70 30 ms  card false laid true jump false  { "pr.living_valley.gd": 15.4 }  { "P.2393": 4.4, "A.470": 4.6, "P.2398": 6.9 }
WAKEPART f72 26 ms  card false laid true jump false  { "pr.living_valley.gd": 14.6 }  { "P.2393": 6.7 }
WAKEPART longest 305 at frame 19 of 77
WAKEPART --- open
WAKEPART f1 31 ms  card true laid true jump false  { "pr.living_valley.gd": 21.8, "pr.": 7.0 }  { "P.2389": 5.0, "P.2393": 4.1, "P.2398": 7.1 }
WAKEPART f4 59 ms  card true laid true jump false  { "pr.title_backdrop.gd": 56.1 }  {  }
WAKEPART f6 26 ms  card true laid true jump false  { "pr.title_backdrop.gd": 22.9 }  {  }
WAKEPART f15 52 ms  card true laid true jump false  { "pr.title_backdrop.gd": 47.9 }  {  }
WAKEPART f21 79 ms  card false laid true jump false  { "pr.living_valley.gd": 16.9, "pr.valley_hud.gd": 48.8, "ph.hero_voice.gd": 4.4 }  { "P.2393": 4.7, "HP.1656": 48.3, "H.1460": 48.3 }
WAKEPART f22 29 ms  card false laid true jump false  { "pr.living_valley.gd": 18.1, "ph.hero_voice.gd": 3.5 }  { "W.178": 7.2, "L.road_life.gd": 7.3, "P.2393": 12.0 }
WAKEPART f31 51 ms  card false laid true jump false  { "pr.living_valley.gd": 32.1, "pr.valley_hud.gd": 7.1 }  { "P.2389": 17.7, "P.2393": 4.9, "A.486": 4.1, "P.2398": 6.7, "H.1460": 6.8 }
WAKEPART f32 63 ms  card false laid true jump false  { "pr.living_valley.gd": 22.0, "pr.region_pager.gd": 4.7, "pr.horse_voice.gd": 8.1, "before_physics": 5.6, "ph.hero_voice.gd": 3.7, "ph.voxel_rig.gd": 4.7, "end": 5.6 }  { "L.valley_companion_life.gd": 8.0, "P.2393": 9.5, "P.2400": 6.4 }
WAKEPART f33 79 ms  card false laid true jump false  { "pr.living_valley.gd": 45.3, "pr.valley_hud.gd": 4.0, "before_physics": 7.5, "ph.hero_voice.gd": 6.1, "end": 4.8 }  { "L.valley_companion_life.gd": 7.5, "V.1229": 16.6, "L.valley_places.gd": 16.6, "W.178": 5.1, "L.road_life.gd": 5.2, "P.2393": 33.8, "P.2398": 5.8 }
WAKEPART f34 211 ms  card false laid true jump false  { "pr.living_valley.gd": 151.8, "pr.hung_lantern.gd": 5.3, "pr.valley_grounded_props.gd": 8.5, "pr.sk_acts.gd": 4.3, "before_physics": 6.9, "ph.hero_voice.gd": 9.2, "ph.hoof_dust.gd": 8.1 }  { "O.184": 5.7, "L.valley_onward.gd": 5.8, "L.valley_places.gd": 6.6, "L.plot_life.gd": 7.9, "L.town_life.gd": 70.1, "L.wayside_life.gd": 8.6, "P.2393": 107.9, "A.483": 8.2, "P.2398": 12.7, "P.2400": 22.2, "P.2402": 5.5 }
WAKEPART f35 39 ms  card false laid true jump false  { "pr.living_valley.gd": 14.1, "ph.hero_voice.gd": 6.2 }  { "P.2393": 4.0, "P.2398": 4.9 }
WAKEPART f36 28 ms  card false laid true jump false  { "pr.living_valley.gd": 14.8 }  { "P.2398": 5.5 }
WAKEPART f38 35 ms  card false laid true jump false  { "pr.living_valley.gd": 20.8, "ph.hero_voice.gd": 3.1 }  { "W.178": 4.1, "L.road_life.gd": 4.2, "P.2393": 11.2, "P.2398": 4.7 }
WAKEPART f42 30 ms  card false laid true jump false  { "pr.living_valley.gd": 17.3 }  { "A.470": 5.0, "P.2398": 9.1 }
WAKEPART f43 83 ms  card false laid true jump false  { "pr.living_valley.gd": 30.6, "pr.valley_hud.gd": 4.1, "before_physics": 31.2, "ph.hero_voice.gd": 5.8 }  { "L.valley_stories.gd": 8.5, "L.valley_villains.gd": 5.1, "P.2393": 21.2, "P.2398": 4.9 }
WAKEPART f44 33 ms  card false laid true jump false  { "pr.living_valley.gd": 16.6, "ph.hero_voice.gd": 4.7 }  { "P.2393": 4.0, "P.2398": 4.6 }
WAKEPART f45 30 ms  card false laid true jump false  { "pr.living_valley.gd": 18.5 }  { "P.2393": 8.8, "P.2398": 5.0 }
WAKEPART f46 25 ms  card false laid true jump false  { "pr.living_valley.gd": 11.9 }  {  }
WAKEPART f47 91 ms  card false laid true jump false  { "pr.living_valley.gd": 69.9, "pr.valley_hud.gd": 3.0, "ph.hero_voice.gd": 5.8 }  { "BD.400": 35.0, "BT.191": 35.2, "VB.841": 35.9, "V.1241": 36.2, "L.valley_places.gd": 37.3, "P.2393": 44.2, "P.2398": 4.1, "P.2400": 17.4 }
WAKEPART f48 39 ms  card false laid true jump false  { "pr.living_valley.gd": 14.5, "pr.valley_hud.gd": 4.5, "ph.hero_voice.gd": 4.1 }  { "P.2398": 5.4 }
WAKEPART f49 26 ms  card false laid true jump false  { "pr.living_valley.gd": 14.1, "ph.hero_voice.gd": 3.0 }  {  }
WAKEPART f50 29 ms  card false laid true jump false  { "pr.living_valley.gd": 14.3 }  { "P.2398": 4.8 }
WAKEPART f51 33 ms  card false laid true jump false  { "pr.living_valley.gd": 19.7 }  { "P.2393": 9.3, "P.2398": 5.2 }
WAKEPART f53 25 ms  card false laid true jump false  { "pr.living_valley.gd": 10.8, "pr.valley_hud.gd": 3.3 }  {  }
WAKEPART f57 30 ms  card false laid true jump false  { "pr.living_valley.gd": 14.6 }  { "P.2398": 6.1 }
WAKEPART f58 27 ms  card false laid true jump false  { "pr.living_valley.gd": 11.5, "pr.valley_hud.gd": 3.6 }  {  }
WAKEPART f61 31 ms  card false laid true jump false  { "pr.living_valley.gd": 17.7, "pr.valley_hud.gd": 3.1 }  { "P.2393": 8.9 }
WAKEPART f63 26 ms  card false laid true jump false  { "pr.living_valley.gd": 11.5, "pr.valley_hud.gd": 3.4 }  { "P.2398": 4.1 }
WAKEPART f64 34 ms  card false laid true jump false  { "pr.living_valley.gd": 25.7 }  { "BD.400": 4.6, "BT.191": 4.8, "VB.841": 5.7, "V.1241": 5.9, "L.valley_places.gd": 6.9, "P.2393": 14.5, "P.2398": 5.3 }
WAKEPART f67 31 ms  card false laid true jump false  { "pr.living_valley.gd": 11.5 }  {  }
WAKEPART f68 29 ms  card false laid true jump false  { "pr.living_valley.gd": 14.4, "pr.valley_hud.gd": 3.3, "ph.hero_voice.gd": 3.1 }  { "P.2398": 5.5 }
WAKEPART f70 28 ms  card false laid true jump false  { "pr.living_valley.gd": 14.3 }  { "P.2398": 5.0 }
WAKEPART f71 30 ms  card false laid true jump false  { "pr.living_valley.gd": 17.0, "pr.valley_hud.gd": 3.1 }  { "P.2393": 8.3 }
WAKEPART f73 28 ms  card false laid true jump false  { "pr.living_valley.gd": 12.4, "pr.valley_hud.gd": 3.3, "ph.hero_voice.gd": 3.2 }  { "P.2398": 4.0 }
WAKEPART longest 211 at frame 47 of 75
```
