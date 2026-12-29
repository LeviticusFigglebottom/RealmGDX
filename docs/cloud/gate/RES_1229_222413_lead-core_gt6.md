# Result 1229_222413_lead-core_gt6 (part, 16 to come, by GT6)
- branch: claude/cloud-z-r29 @ 6cde8006; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **22 pass, 7 red, 16 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3


**Taken by GT6, 22:50 UTC, part 4 from its beginning, rows 10 to 238 of the whole list (every sixth, 39 suites):** test_we_house_unit, test_we_road_ahead, test_we_open_sky, test_pressed_home, test_shots_fly_through, test_overhaul_p4_valley_world, test_commands, test_camp_days_e2e, test_w_ledger_barter, test_valley_load_stress, test_load_paths, test_config_validator_and_calendar_hud, test_config_live_camera, test_town_world, test_household_service, test_kin_greets_2, test_kin_greets_refused, test_free_cities, test_town_sights_walk, test_living_den, test_config_live_defeat, test_config_live_look_knobs, test_config_live_wave8a_magic_history, test_audio_buses, test_places_voice, test_hero_voice_place, test_hub_window_rule, test_all_31_models_multi_theme_and_l10n, test_pack_people_table, test_valley_router_purse_complete, test_controls_remap_page, test_toast_whole, test_text_fit_inn_talk, test_colour_not_alone, test_combat_feedback_vfx, test_w_stray_far_live, test_w_trading_days_live, test_w_travel_live, test_we_hamlet_sky_journey.
Row 4, shortcut_clash_lint check (Python): pass, 0 errors.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_we_house_unit | 6cde8006 | pass | 38 | 3.3 | 0 |
| test_we_road_ahead | 6cde8006 | pass | 211 | 4.9 | 0 |
| test_we_open_sky | 6cde8006 | pass | 38 | 3.2 | 0 |
| test_pressed_home | 6cde8006 | pass | 38 | 3.2 | 0 |
| test_shots_fly_through | 6cde8006 | pass | 110 | 4.0 | 0 |
| test_commands | 6cde8006 | pass | 2 | 0.0 | 0 |
| test_w_ledger_barter | 6cde8006 | pass | 155 | 4.4 | 0 |
| test_valley_load_stress | 6cde8006 | pass | 151 | 4.5 | 0 |
| test_load_paths | 6cde8006 | pass | 40 | 3.3 | 0 |
| test_config_validator_and_calendar_hud | 6cde8006 | pass | 38 | 3.2 | 0 |
| test_config_live_camera | 6cde8006 | pass | 157 | 4.8 | 0 |
| test_town_world | 6cde8006 | pass | 54 | 3.3 | 0 |
| test_household_service | 6cde8006 | pass | 259 | 4.8 | 0 |
| test_kin_greets_refused | 6cde8006 | **FAIL** rc=1 | 372 | 4.8 | 0 |
| test_config_live_look_knobs | 6cde8006 | pass | 636 | 3.2 | 0 |
| test_audio_buses | 6cde8006 | pass | 56 | 3.2 | 0 |
| test_places_voice | 6cde8006 | **FAIL** rc=1 | 66 | 3.2 | 0 |
| test_hero_voice_place | 6cde8006 | pass | 38 | 3.2 | 0 |
| test_hub_window_rule | 6cde8006 | **FAIL** rc=12 | 38 | 3.1 | 0 |
| test_pack_people_table | 6cde8006 | pass | 50 | 3.1 | 0 |
| test_controls_remap_page | 6cde8006 | pass | 104 | 3.2 | 0 |
| test_toast_whole | 6cde8006 | pass | 38 | 3.3 | 0 |
| test_text_fit_inn_talk | 6cde8006 | pass | 66 | 5.5 | 0 |
| test_colour_not_alone | 6cde8006 | pass | 40 | 3.3 | 0 |
| test_combat_feedback_vfx | 6cde8006 | pass | 2 | 0.0 | 0 |
| test_places_voice (again) | 6cde8006 | **FAIL** rc=1 | 66 | 3.2 | 0 |
| test_places_voice (old_build) | 86ae5988 | **FAIL** rc=1 | 64 | 3.3 | 0 |
| test_hub_window_rule (again) | 6cde8006 | **FAIL** rc=12 | 38 | 3.1 | 0 |
| test_hub_window_rule (old_build) | 86ae5988 | **FAIL** rc=12 | 38 | 3.2 | 0 |

**test_kin_greets_refused** @ 6cde8006 (rc=1, 372 s)
```
CHECK FAIL KG07 an older save plays on without it [0.06666666666667, {  }]
CHECK FAIL KG09 where the history knows nobody, a townsman of the walked town stands in [0.05194399999999, "", { "v": 1, "sid": "216172782113783817", "kind": "debt_owed", "pid": "0", "key": "marta_quillfeather", "caller": "Marta Quillfeather", "role": "", "world": "", "op": -15, "state": "due", "step": 0, "start": 1997, "day": 1997, "quiet": 2876733 }]
TEST kin_greets_refused FAIL (9 checks, 2 failed)
```

**test_places_voice** @ 6cde8006 (rc=1, 66 s)
```
FAIL every place has its recipe and every cue its file: ["biomes/olive_terraces", "biomes/laurel_forest", "biomes/cactus_scrub", "dungeons/under:geode", "dungeons/under:ziggurat", "dungeons/under:blight"]
PLACES VOICE: 35 checks, 1 failed
```

**test_hub_window_rule** @ 6cde8006 (rc=12, 38 s)
```
  [FAIL] 1280x720: the window rectangle is the same on all ten tabs ([P: (210.0, 60.0), S: (1180.0, 780.0)]) -- ground on journal: [P: (246.0, 216.0), S: (1108.0, 588.0)], on map: [P: (96.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 1280x720: the header and the tab row do not move between tabs -- ground on journal: [P: (246.0, 216.0), S: (1108.0, 588.0)], on map: [P: (96.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 1280x720: the page area is one rectangle on all ten tabs ([P: (246.0, 216.0), S: (1108.0, 588.0)]) -- ground on journal: [P: (246.0, 216.0), S: (1108.0, 588.0)], on map: [P: (96.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 1920x1080: the window rectangle is the same on all ten tabs ([P: (210.0, 60.0), S: (1180.0, 780.0)]) -- ground on journal: [P: (246.0, 216.0), S: (1108.0, 588.0)], on map: [P: (96.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 1920x1080: the header and the tab row do not move between tabs -- ground on journal: [P: (246.0, 216.0), S: (1108.0, 588.0)], on map: [P: (96.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 1920x1080: the page area is one rectangle on all ten tabs ([P: (246.0, 216.0), S: (1108.0, 588.0)]) -- ground on journal: [P: (246.0, 216.0), S: (1108.0, 588.0)], on map: [P: (96.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 2560x1080: the window rectangle is the same on all ten tabs ([P: (477.0, 60.0), S: (1180.0, 780.0)]) -- ground on journal: [P: (513.0, 216.0), S: (1108.0, 588.0)], on map: [P: (363.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 2560x1080: the header and the tab row do not move between tabs -- ground on journal: [P: (513.0, 216.0), S: (1108.0, 588.0)], on map: [P: (363.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 2560x1080: the page area is one rectangle on all ten tabs ([P: (513.0, 216.0), S: (1108.0, 588.0)]) -- ground on journal: [P: (513.0, 216.0), S: (1108.0, 588.0)], on map: [P: (363.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 1440x900: the window rectangle is the same on all ten tabs ([P: (130.0, 60.0), S: (1180.0, 780.0)]) -- ground on journal: [P: (166.0, 216.0), S: (1108.0, 588.0)], on map: [P: (68.0, 188.0), S: (1304.0, 644.0)]
  [FAIL] 1440x900: the header and the tab row do not move between tabs -- ground on journal: [P: (166.0, 216.0), S: (1108.0, 588.0)], on map: [P: (68.0, 188.0), S: (1304.0, 644.0)]
  [FAIL] 1440x900: the page area is one rectangle on all ten tabs ([P: (166.0, 216.0), S: (1108.0, 588.0)]) -- ground on journal: [P: (166.0, 216.0), S: (1108.0, 588.0)], on map: [P: (68.0, 188.0), S: (1304.0, 644.0)]
```

**test_places_voice (again)** @ 6cde8006 (rc=1, 66 s)
```
FAIL every place has its recipe and every cue its file: ["biomes/olive_terraces", "biomes/laurel_forest", "biomes/cactus_scrub", "dungeons/under:geode", "dungeons/under:ziggurat", "dungeons/under:blight"]
PLACES VOICE: 35 checks, 1 failed
```

**test_places_voice (old_build)** @ 86ae5988 (rc=1, 64 s)
```
FAIL every place has its recipe and every cue its file: ["biomes/olive_terraces", "biomes/laurel_forest", "biomes/cactus_scrub", "dungeons/under:geode", "dungeons/under:ziggurat", "dungeons/under:blight"]
PLACES VOICE: 35 checks, 1 failed
```

**test_hub_window_rule (again)** @ 6cde8006 (rc=12, 38 s)
```
  [FAIL] 1280x720: the window rectangle is the same on all ten tabs ([P: (210.0, 60.0), S: (1180.0, 780.0)]) -- ground on journal: [P: (246.0, 216.0), S: (1108.0, 588.0)], on map: [P: (96.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 1280x720: the header and the tab row do not move between tabs -- ground on journal: [P: (246.0, 216.0), S: (1108.0, 588.0)], on map: [P: (96.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 1280x720: the page area is one rectangle on all ten tabs ([P: (246.0, 216.0), S: (1108.0, 588.0)]) -- ground on journal: [P: (246.0, 216.0), S: (1108.0, 588.0)], on map: [P: (96.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 1920x1080: the window rectangle is the same on all ten tabs ([P: (210.0, 60.0), S: (1180.0, 780.0)]) -- ground on journal: [P: (246.0, 216.0), S: (1108.0, 588.0)], on map: [P: (96.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 1920x1080: the header and the tab row do not move between tabs -- ground on journal: [P: (246.0, 216.0), S: (1108.0, 588.0)], on map: [P: (96.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 1920x1080: the page area is one rectangle on all ten tabs ([P: (246.0, 216.0), S: (1108.0, 588.0)]) -- ground on journal: [P: (246.0, 216.0), S: (1108.0, 588.0)], on map: [P: (96.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 2560x1080: the window rectangle is the same on all ten tabs ([P: (477.0, 60.0), S: (1180.0, 780.0)]) -- ground on journal: [P: (513.0, 216.0), S: (1108.0, 588.0)], on map: [P: (363.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 2560x1080: the header and the tab row do not move between tabs -- ground on journal: [P: (513.0, 216.0), S: (1108.0, 588.0)], on map: [P: (363.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 2560x1080: the page area is one rectangle on all ten tabs ([P: (513.0, 216.0), S: (1108.0, 588.0)]) -- ground on journal: [P: (513.0, 216.0), S: (1108.0, 588.0)], on map: [P: (363.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 1440x900: the window rectangle is the same on all ten tabs ([P: (130.0, 60.0), S: (1180.0, 780.0)]) -- ground on journal: [P: (166.0, 216.0), S: (1108.0, 588.0)], on map: [P: (68.0, 188.0), S: (1304.0, 644.0)]
  [FAIL] 1440x900: the header and the tab row do not move between tabs -- ground on journal: [P: (166.0, 216.0), S: (1108.0, 588.0)], on map: [P: (68.0, 188.0), S: (1304.0, 644.0)]
  [FAIL] 1440x900: the page area is one rectangle on all ten tabs ([P: (166.0, 216.0), S: (1108.0, 588.0)]) -- ground on journal: [P: (166.0, 216.0), S: (1108.0, 588.0)], on map: [P: (68.0, 188.0), S: (1304.0, 644.0)]
```

**test_hub_window_rule (old_build)** @ 86ae5988 (rc=12, 38 s)
```
  [FAIL] 1280x720: the window rectangle is the same on all ten tabs ([P: (210.0, 60.0), S: (1180.0, 780.0)]) -- ground on journal: [P: (246.0, 216.0), S: (1108.0, 588.0)], on map: [P: (96.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 1280x720: the header and the tab row do not move between tabs -- ground on journal: [P: (246.0, 216.0), S: (1108.0, 588.0)], on map: [P: (96.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 1280x720: the page area is one rectangle on all ten tabs ([P: (246.0, 216.0), S: (1108.0, 588.0)]) -- ground on journal: [P: (246.0, 216.0), S: (1108.0, 588.0)], on map: [P: (96.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 1920x1080: the window rectangle is the same on all ten tabs ([P: (210.0, 60.0), S: (1180.0, 780.0)]) -- ground on journal: [P: (246.0, 216.0), S: (1108.0, 588.0)], on map: [P: (96.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 1920x1080: the header and the tab row do not move between tabs -- ground on journal: [P: (246.0, 216.0), S: (1108.0, 588.0)], on map: [P: (96.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 1920x1080: the page area is one rectangle on all ten tabs ([P: (246.0, 216.0), S: (1108.0, 588.0)]) -- ground on journal: [P: (246.0, 216.0), S: (1108.0, 588.0)], on map: [P: (96.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 2560x1080: the window rectangle is the same on all ten tabs ([P: (477.0, 60.0), S: (1180.0, 780.0)]) -- ground on journal: [P: (513.0, 216.0), S: (1108.0, 588.0)], on map: [P: (363.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 2560x1080: the header and the tab row do not move between tabs -- ground on journal: [P: (513.0, 216.0), S: (1108.0, 588.0)], on map: [P: (363.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 2560x1080: the page area is one rectangle on all ten tabs ([P: (513.0, 216.0), S: (1108.0, 588.0)]) -- ground on journal: [P: (513.0, 216.0), S: (1108.0, 588.0)], on map: [P: (363.0, 188.0), S: (1408.0, 644.0)]
  [FAIL] 1440x900: the window rectangle is the same on all ten tabs ([P: (130.0, 60.0), S: (1180.0, 780.0)]) -- ground on journal: [P: (166.0, 216.0), S: (1108.0, 588.0)], on map: [P: (68.0, 188.0), S: (1304.0, 644.0)]
  [FAIL] 1440x900: the header and the tab row do not move between tabs -- ground on journal: [P: (166.0, 216.0), S: (1108.0, 588.0)], on map: [P: (68.0, 188.0), S: (1304.0, 644.0)]
  [FAIL] 1440x900: the page area is one rectangle on all ten tabs ([P: (166.0, 216.0), S: (1108.0, 588.0)]) -- ground on journal: [P: (166.0, 216.0), S: (1108.0, 588.0)], on map: [P: (68.0, 188.0), S: (1304.0, 644.0)]
```
