# Result 1223_123238_worldgen (final, 16:09 UTC, by GT3)
- branch: claude/prod-worldgen-land @ 83245ec2c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_land_of cannot end on 83245ec2, by a fault of the test: line 53 calls `create_with(..., PackedStringArray())`, and the fourth argument is a Dictionary (`{}`; map_layers_check.gd:20 has it right).** The SCRIPT ERROR ends `_run`, nothing calls quit, and the run stands for ever; I stopped all three after 8 to 10 minutes (shown as red below, rc -15). Its first 16 rows are green; the atlas, the roads and the talk were not reached. (plant=word is caught before line 53, plant=atlas is not reached.)
Rows named REPAIRED_COPY are the same file with only that argument changed to `{}`, a scratch copy of mine that is not committed.

**With that one argument mended the suite is PASS, 38 rows, 32 s; plant=word fails on its one row ("frozen: jungle lies 36 degrees off") and plant=atlas on its one ("3268 of 3268 cells wrong").** So the game's side is green and only the test wants the change.

**test_player_words 10 of 11: PW3, 81 words on the title's pages, those printed are all on the settings' controls page:** builders' words in the actions' descriptions ("PlayerController ACTIONS", "QuickBar, PlayerGear.press", "ValleyWarBand", "Slot 1") which the player reads there. It is older than 83245ec2: 5f10b7bc has the same red. The valley's pages (PW4) and the codex are clean.

**data_tools: 94 gates pass, 7 fail, five causes, all small:**

| red gates | cause | by |
|---|---|---|
| signal_fit check | `test_land_of.gd:53`: value 4 of create_with is a PackedStringArray for a Dictionary, the fault above: this gate finds it in a minute | 83245ec2 |
| theme_lint tests and check | plant_meshes.gd (9 times "dwarf", 5 colours), cave_plants.gd, voxel_flora_bank.gd, region_pager.gd 3091 and 3120, region_biome_look.gd 182 and 237 (colours), valley_site_plan.gd (one noun over its baseline) | older: none of these files changes between 5f10b7bc and 83245ec2 |
| audio_audit tests | the test counts 20 + 86 sounds, the tree has 107; the audit itself has 0 errors | a merge |
| mod_lint tests and parity | expected.json is stale: `python3 tools/mod_lint/tests/gen_expected.py` | a merge |
| fork_drift doc | docs/FORK_DRIFT.md is not fresh (2081 files for 2060) | a merge |

save_audit and l10n_lint, red on the lead's batch 3, are green here.

**test_home_land_climate PASS (360 s).**

**test_z_belorgard_fit 8 of 9, FIT7 only: older than this branch.** The same row is red on the lead's batch 3 and came with the natural slopes 9037f89c (the ferry landing it needs is no longer placed): RES_1223_113127_lead-batch3a.md.

**test_home_land: the old journey's rows are red as on 5f10b7bc and on the lead's batch 3, from the natural slopes 9037f89c, not from this branch** (RES_1223_113127_lead-batch3a.md).

4 pass, 11 not; SCRIPT ERROR lines 3; leaks at exit: test_home_land, test_home_land_climate, test_player_words, test_player_words.on_5f10b7bc, test_player_words.run2, test_z_belorgard_fit

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| data_tools | **red** | 895 | 2.1 | 3 |
| test_config_live_world | PASS | 30 | 2.0 | 3 |
| test_home_land | **red** | 1299 | 3.9 | 3 |
| test_home_land_climate | PASS | 360 | 3.3 | 3 |
| test_land_of | **red** | 627 | 2.1 | 2 |
| test_land_of_REPAIRED_COPY | PASS | 32 | 2.1 | 1 |
| test_land_of_REPAIRED_COPY_plant_atlas | **red** | 32 | 2.1 | 3 |
| test_land_of_REPAIRED_COPY_plant_word | **red** | 33 | 2.1 | 2 |
| test_land_of_plant_atlas | **red** | 504 | 2.1 | 2 |
| test_land_of_plant_word | **red** | 587 | 2.1 | 2 |
| test_player_words | **red** | 160 | 3.2 | 2 |
| test_player_words.on_5f10b7bc | **red** | 130 | 3.2 | 2 |
| test_player_words.run2 | **red** | 136 | 3.2 | 2 |
| test_preset_rules_reach | PASS | 57 | 2.0 | 3 |
| test_z_belorgard_fit | **red** | 713 | 3.0 | 3 |

data_tools:
```
-- FAIL: fork_drift doc check (--no-git) (6 s)
=================================== FAILURES ===================================
FAILED tools/audio_audit/tests/test_audio_audit.py::test_real_repo_passes_strict
FAILED tools/audio_audit/tests/test_audio_audit.py::test_real_repo_without_requests_reports_existing_gaps
-- FAIL: audio_audit tests (1 s)
=================================== FAILURES ===================================
FAILED tools/theme_lint/tests/test_theme_lint.py::test_repo_baseline_holds - ...
-- FAIL: theme_lint tests (12 s)
-- FAIL: theme_lint check (no new hardcoded theme nouns/palettes) (4 s)
signal_fit: FAIL. The head of tools/signal_fit/signal_fit.py says what it asks.
-- FAIL: signal_fit check (handlers fit their signals) (67 s)
=================================== FAILURES ===================================
FAILED tools/mod_lint/tests/test_mod_lint.py::test_expected_fixture_is_current
-- FAIL: mod_lint tests (155 s)
-- FAIL: mod_lint parity fixture --check (0 s)
FAILED: fork_drift doc check (--no-git)
FAILED: audio_audit tests
FAILED: theme_lint tests
FAILED: theme_lint check (no new hardcoded theme nouns/palettes)
FAILED: signal_fit check (handlers fit their signals)
FAILED: mod_lint tests
FAILED: mod_lint parity fixture --check
```

test_home_land:
```
FAIL the old save: its own ground but for the places repaired since: 10 of 10 named squares changed, others changed: [(-256, -256), (-240, -256), (-96, -256), (-80, -256), (-256, -240), (-240, -240), (-96, -240), (-80, -240), (-96, -224), (-80, -224), (16, -224), (-96, -208), (-80, -208), (-16, -208), (0, -208), (16, -208), (-256, -192), (-240, -192), (-112, -192), (-96, -192), (-80, -192), (-32, 
FAIL the old save: its own 35 houses
FAIL saved again and loaded: its own ground but for the places repaired since: 10 of 10 named squares changed, others changed: [(-256, -256), (-240, -256), (-96, -256), (-80, -256), (-256, -240), (-240, -240), (-96, -240), (-80, -240), (-96, -224), (-80, -224), (16, -224), (-96, -208), (-80, -208), (-16, -208), (0, -208), (16, -208), (-256, -192), (-240, -192), (-112, -192), (-96, -192), (-80, -19
FAIL saved again and loaded: its own 35 houses
FAIL a journey looks only at what moved after it
FAIL who stands on the ground of today is left there (1678 of 1792 places)
SUMMARY 6 FAILED
```

test_land_of:
```
SCRIPT ERROR: Invalid type in function 'create_with (via call)' in base 'Chronicle'. Cannot convert argument 5 from PackedStringArray to Dictionary.
```

test_land_of_REPAIRED_COPY_plant_atlas:
```
FAIL the atlas shows the Chronicle's own land in the climate: 3268 of 3268 cells wrong
SUMMARY 1 FAILED
```

test_land_of_REPAIRED_COPY_plant_word:
```
FAIL frozen: every class of land is one that can lie there ["jungle lies 36 degrees off"]
SUMMARY 1 FAILED
```

test_land_of_plant_atlas:
```
SCRIPT ERROR: Invalid type in function 'create_with (via call)' in base 'Chronicle'. Cannot convert argument 5 from PackedStringArray to Dictionary.
```

test_land_of_plant_word:
```
FAIL frozen: every class of land is one that can lie there ["jungle lies 36 degrees off"]
SCRIPT ERROR: Invalid type in function 'create_with (via call)' in base 'Chronicle'. Cannot convert argument 5 from PackedStringArray to Dictionary.
```

test_player_words:
```
  [FAIL] [PW3] the title's pages are in plain words -- 20 pages, 81 words
```

test_player_words.on_5f10b7bc:
```
  [FAIL] [PW3] the title's pages are in plain words -- 20 pages, 81 words
```

test_player_words.run2:
```
  [FAIL] [PW3] the title's pages are in plain words -- 20 pages, 81 words
```

test_z_belorgard_fit:
```
FAIL FIT7 planted fault: the gate off, a key reader takes the key from the nearer pick  [{  }]
```

test_home_land_climate, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

ok   temperate: the meadow it was made in
ok   frozen: each of its lands comes: { "taiga": 200 }
ok   frozen: taiga is a land without a coast
ok   taiga is known
ok   cold: each of its lands comes: { "birch_hills": 93, "highland_moor": 107 }
ok   cold: highland_moor is a land without a coast
ok   highland_moor is known
ok   cold: birch_hills is a land without a coast
ok   birch_hills is known
ok   warm: each of its lands comes: { "laurel_forest": 93, "olive_terraces": 107 }
ok   warm: olive_terraces is a land without a coast
ok   olive_terraces is known
ok   warm: laurel_forest is a land without a coast
ok   laurel_forest is known
ok   hot: each of its lands comes: { "cactus_scrub": 93, "savanna": 107 }
ok   hot: savanna is a land without a coast
ok   savanna is known
ok   hot: cactus_scrub is a land without a coast
ok   cactus_scrub is known
ok   a word that is no land is the meadow
ok   every world's word is a land the basin can wear: { "daggerfall_classic": "", "dark_age": "", "free_cities": "", "frontier_colonies": "", "old_empire": "", "shattered_provinces": "" }
ok   deepwood is a land, without a coast
ok   highland_moor is a land, without a coast
ok   steppe is a land, without a coast
ok   taiga is a land, without a coast
ok   birch_hills is a land, without a coast
ok   olive_terraces is a land, without a coast
ok   laurel_forest is a land, without a coast
ok   savanna is a land, without a coast
ok   cactus_scrub is a land, without a coast
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:66)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:66)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3279)
         [4] interact_target (res://scenes/valley/living_valley.gd:3342)
         [5] key_use (res://scenes/valley/living_valley.gd:3367)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3356)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1109)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1068)
         [9] _process (res://scenes/valley/valley_hud.gd:962)
ok   a temperate journey: no other land
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:73)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:73)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3279)
         [4] interact_target (res://scenes/valley/living_valley.gd:3342)
         [5] key_use (res://scenes/valley/living_valley.gd:3367)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3356)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1109)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1068)
         [9] _process (res://scenes/valley/valley_hud.gd:962)
ok   a hot journey of seed 7: savanna
ok   the valley was built in it
ok   the same ground and the same 35 houses
ok   it is taken along to other scenes
ok   it is saved
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:86)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:86)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3279)
         [4] interact_target (res://scenes/valley/living_valley.gd:3342)
         [5] key_use (res://scenes/valley/living_valley.gd:3367)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3356)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1109)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1068)
         [9] _process (res://scenes/valley/valley_hud.gd:962)
ok   loaded: savanna again
WARNING: DungeonBarrowSave: barrow state is for another barrow (layout 85647cfd1836); the barrow starts fresh
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] attach (res://world/dungeons/dungeon_barrow_save.gd:98)
         [1] bind (res://world/dungeons/dungeon_barrow_save.gd:58)
         [2] _build_embedded_dungeon (res://scenes/valley/valley_world.gd:1896)
         [3] build_valley (res://scenes/valley/valley_world.gd:457)
         [4] _ready (res://scenes/valley/living_valley.gd:619)
         [5] open (res://tests/saves/home_land_lib.gd:15)
         [6] _run (res://tests/saves/test_home_land_climate.gd:94)
         [7] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for hunters_blind near (182.0, 100.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:94)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for wandering_minstrel near (-36.0, 9.5)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:94)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyGroundedProps: no clear ground for flagon_kitchen near (-16.5, -22.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_grounded_props.gd:113)
         [1] after_world_ready (res://scenes/valley/valley_economy_binding.gd:354)
         [2] _ready (res://scenes/valley/living_valley.gd:698)
         [3] open (res://tests/saves/home_land_lib.gd:15)
         [4] _run (res://tests/saves/test_home_land_climate.gd:94)
         [5] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyMounts: no clear ground for the stable near (13.0, 38.0); standing it there anyway
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] _place_stable (res://scenes/valley/valley_mounts.gd:216)
         [1] build (res://scenes/valley/valley_mounts.gd:154)
         [2] after_world_ready (res://scenes/valley/valley_economy_binding.gd:357)
         [3] _ready (res://scenes/valley/living_valley.gd:698)
         [4] open (res://tests/saves/home_land_lib.gd:15)
         [5] _run (res://tests/saves/test_home_land_climate.gd:94)
         [6] close (res://tests/saves/home_land_lib.gd:24)
WARNING: ValleyWaystoneStones: no clear ground for waystone_cathedral near (-92.0, 18.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_wayfarer near (-56.0, 4.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyWaystoneStones: no clear ground for waystone_physick near (100.0, 12.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_waystone_stones.gd:122)
         [1] _raise (res://scenes/valley/valley_waystone_stones.gd:106)
WARNING: ValleyTravelPlaces: no clear ground for ferry_landing near (-60.0, 23.0)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] build (res://scenes/valley/valley_travel_places.gd:58)
         [1] ensure_places (res://scenes/valley/valley_road_travel.gd:271)
         [2] interact_candidates (res://scenes/valley/valley_road_travel.gd:280)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3279)
         [4] interact_target (res://scenes/valley/living_valley.gd:3342)
         [5] key_use (res://scenes/valley/living_valley.gd:3367)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3356)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1109)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1068)
         [9] _process (res://scenes/valley/valley_hud.gd:962)
ok   a journey from before the word keeps its meadow, whatever the menu's rules say
SUMMARY PASS
WARNING: 488 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```
