# Result 0101_idle_sk-after-sweep2_gt8 (FINAL, 01:26 UTC, by GT8)
- branch: claude/cloud-sk-after@070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_accessibility_live_reach | PASS | 0 | 164 | 0 | 0 |
| test_b5_second_theme_journey | PASS | 0 | 128 | 0 | 0 |
| test_camp_days_e2e | **FAIL** | 1 | 534 | 0 | 0 |
| test_config_live_camera | PASS | 0 | 149 | 0 | 0 |
| test_config_live_defeat | PASS | 0 | 250 | 0 | 0 |
| test_config_live_people | PASS | 0 | 58 | 0 | 0 |
| test_controls_remap_journey | PASS | 0 | 206 | 0 | 0 |
| test_day_clock | PASS | 0 | 53 | 0 | 1 |
| test_db_barrow_traps_e2e | **FAIL** | 0 | 287 | 2 | 0 |
| test_db_barrow_traps_e2e_probe | **FAIL** | 0 | 229 | 2 | 0 |
| test_dg_alive_walls_e2e | **FAIL** | 1 | 208 | 0 | 1 |
| test_dg_bot_e2e | **FAIL** | 1 | 335 | 0 | 2 |
| test_dg_country_build_e2e | PASS | 0 | 283 | 0 | 2 |
| test_dg_earth_e2e | PASS | 0 | 326 | 0 | 2 |
| test_dg_hamlet_e2e | PASS | 0 | 326 | 0 | 2 |
| test_dg_ways_cell_e2e | PASS | 0 | 321 | 0 | 2 |
| test_hall_pages_by_keys | PASS | 0 | 85 | 0 | 0 |
| test_journey_rules_page | PASS | 0 | 218 | 0 | 0 |
| test_known_land_journey | **FAIL** | 1 | 141 | 1 | 0 |
| test_live_play_fixes_b | PASS | 0 | 127 | 0 | 1 |
| test_lives_rules | PASS | 0 | 61 | 0 | 0 |
| test_modkit_pack_e2e | **FAIL** | 1 | 112 | 0 | 0 |
| test_n_angling_e2e | **FAIL** | 5 | 557 | 0 | 0 |
| test_n_angling_e2e_mended | **FAIL** | 1 | 325 | 0 | 0 |
| test_n_land_e2e | PASS | 0 | 216 | 0 | 2 |
| test_n_needs_e2e | PASS | 0 | 219 | 0 | 1 |
| test_n_siege_look_e2e | **FAIL** | 1 | 212 | 0 | 1 |
| test_n_siege_look_e2e_probe | **FAIL** | 1 | 219 | 0 | 1 |
| test_old_deeds_live | **FAIL** | 1 | 177 | 0 | 0 |
| test_old_deeds_live_probe | **FAIL** | 1 | 172 | 0 | 0 |
| test_play_log | PASS | 0 | 202 | 0 | 0 |
| test_playable_wave5_integrated | **FAIL** | 1 | 241 | 0 | 3 |
| test_playable_wave5_integrated_oldkey | PASS | 0 | 236 | 0 | 3 |
| test_plot_live | PASS | 0 | 151 | 0 | 0 |
| test_road_days | PASS | 0 | 135 | 0 | 0 |
| test_sellsword_muster_journey | PASS | 0 | 365 | 0 | 0 |
| test_town_tables_live | PASS | 0 | 681 | 0 | 1 |
| test_w_craft_live | PASS | 0 | 232 | 0 | 1 |
| test_walked_siege_journey | PASS | 0 | 210 | 0 | 1 |
| test_we_country_e2e | PASS | 0 | 253 | 0 | 1 |
| test_we_road_ahead_e2e | PASS | 0 | 326 | 0 | 1 |
| test_we_roads_e2e | PASS | 0 | 203 | 0 | 1 |
| test_we_sickness_journey | **FAIL** | 1 | 420 | 0 | 1 |
| test_we_sickness_journey_oldkey | **FAIL** | 1 | 419 | 0 | 1 |
| test_we_sight_journey | **FAIL** | 1 | 170 | 1 | 1 |
| test_we_sight_journey_oldkey | **FAIL** | 1 | 193 | 1 | 2 |
| test_we_sight_journey_probe | **FAIL** | 1 | 188 | 1 | 2 |
| test_wild_hunt_journey | PASS | 0 | 526 | 0 | 1 |

**test_accessibility_live_reach** (rc=0, 164 s)
```
ACCESSIBILITY_LIVE_REACH_SUMMARY: passed=26 failed=0
```

**test_b5_second_theme_journey** (rc=0, 128 s)
```
```

**test_camp_days_e2e** (rc=1, 534 s)
```
CHECK FAIL W6: out to the Title and in by Continue: the same life [{ "goods": "[{ \"id\": \"smoked_meat\", \"name\": \"smoked meat\", \"qty\": 1.0 }, { \"id\": \"flint\", \"name\": \"knapped flint cores\", \"qty\": 6.0 }, { \"id\": \"obsidian\", \"name\": \"obsidian blades & spears\", \"qty\": 2.0 }, { \"id\": \"mammoth_hide\", \"name\": \"cured mammoth hide\", \"qty\": 2.0 }]", "flags": ["arrived", "done:bare_racks", "done:raise_roof", "done:roof_down", "done:winter_pit", "end:ask_ketu", "end:feed", "end:own_hides", "end:raise_in", "fed_outcasts", "fourth_day", "gathered:bone_poles", "gathered:river_fish", "hung_own", "ketu_shared", "met:birch_stand", "met:bone_lodge", "met:fish_weir", "met:ketu_tent", "met:long_hearth", "met:outcast_fire", "met:pit_dwelling", "met:racks_bare", "met:winter_stones", "outcasts_home", "racks_filled", "roof_mine", "slept", "taken:bare_racks", "taken:raise_roof", "taken:roof_down", "taken:winter_pit", "third_day"], "store": 5, "day": 4, "morning": 36200, "done": 4 }, {  }]
TEST camp_days_e2e FAIL (48 checks, 1 failed)
(tail)
       [3] take_for_save (res://core/game_session.gd:916)
       [4] save_to_file (res://core/game_session.gd:901)
       [5] save_valley (res://scenes/valley/valley_session.gd:3357)
       [6] action_quick_save (res://scenes/valley/living_valley.gd:4578)
       [7] action_quick_save_behind (res://scenes/valley/living_valley.gd:4600)
       [8] _unhandled_input (res://scenes/valley/living_valley.gd:4857)
CHECK FAIL W6: out to the Title and in by Continue: the same life [{ "goods": "[{ \"id\": \"smoked_meat\", \"name\": \"smoked meat\", \"qty\": 1.0 }, { \"id\": \"flint\", \"name\": \"knapped flint cores\", \"qty\": 6.0 }, { \"id\": \"obsidian\", \"name\": \"obsidian blades & spears\", \"qty\": 2.0 }
TEST camp_days_e2e FAIL (48 checks, 1 failed)
```

**test_config_live_camera** (rc=0, 149 s)
```
CONFIG_LIVE_CAMERA_SUMMARY: passed=7 failed=0
```

**test_config_live_defeat** (rc=0, 250 s)
```
  rescued: { "handed": { "politics.plot_rate": "high", "combat.defeat_outcomes": ["rescued"], "combat.wounds": "off" }, "coin_before": 150, "minute_before": 2875140, "sky_before": 900, "planned": { "outcome": &"rescued", "victor": &"bandit", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.0, "text": "Someone found you, carried you to safety and tended your hurts. Hours have passed.", "wound_text": "" }, "woke": { "outcome": &"rescued", "victor": &"bandit", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.0, "text": "Someone found you, carried you to safety and tended your hurts. Hours have passed.", "wound_text": "", "woke": "town", "woke_at": (0.0, 3.35, 0.0) }, "up": true, "hp_frac": 0.5, "coin_after": 150, "minute_after": 2875380, "sky_after": 1140, "log": [{ "slot": 0, "outcome": "rescued", "victor": "bandit", "coin_taken": 0, "hours": 4, "wound": "" }] }
  [PASS] [DF04] "Hours have passed": the clock the player sees moves the same four hours -- 240 minutes
CONFIG_LIVE_DEFEAT_SUMMARY: passed=8 failed=0
```

**test_config_live_people** (rc=0, 58 s)
```
```

**test_controls_remap_journey** (rc=0, 206 s)
```
CONTROLS_REMAP_JOURNEY_SUMMARY: passed=32 failed=0
```

**test_day_clock** (rc=0, 53 s)
```
DAY_CLOCK_SUMMARY: passed=23 failed=0 total=23
```

**test_db_barrow_traps_e2e** (rc=0, 287 s)
```
SCRIPT ERROR: Invalid access to property or key 'rooms' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'entry' on a base object of type 'Dictionary'.
SUMMARY: 17/17 PASS, 0 FAIL
```

**test_db_barrow_traps_e2e_probe** (rc=0, 229 s)
```
SCRIPT ERROR: Invalid access to property or key 'rooms' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'entry' on a base object of type 'Dictionary'.
SUMMARY: 17/17 PASS, 0 FAIL
```

**test_dg_alive_walls_e2e** (rc=1, 208 s)
```
  [FAIL] HITCH :: a piece set costs the walkers' register under 1.5 ms, the first way through a hamlet of 25 houses under 25 ms, every later one under 8 (holds false, with the fault false) -- 670 us the longest piece of 300, 17282 us the first way (grid 7249 us), 19475 us the longest of 20 more, 2 us for a walk elsewhere
DG_ALIVE_WALLS_E2E_SUMMARY: passed=22 failed=1 total=23
(tail)
       [10] _horse (res://scenes/valley/dg/tests/test_dg_alive_walls_e2e.gd:431)
region settlement hamlet_1 "Belabrook" at (20, 660): timber, green round timber_yard, 30 buildings, hearthfolk, mixed_forest
region settlement hamlet_2 "Evebrook" at (-180, -600): grain, street round green, 115 buildings, fjordfolk, witchwood
region settlement hamlet_3 "Beloias" at (280, -720): fish, strand round well_square, 26 buildings, fjordfolk, fen
    at once: 256 squares of wall, 242 of lip, 1 doors, 12 pieces
  [PASS] SAVE :: after save, title and Continue the same squares are barred, walls and pit; fault caught -- 256 squares of wall (256 before), 242 of lip (242)
  [PASS] ORPHANS :: the whole of it leaves no orphan nodes; fault caught -- orphans=0
DG_ALIVE_WALLS_E2E_SUMMARY: passed=22 failed=1 total=23
```

**test_dg_bot_e2e** (rc=1, 335 s)
```
  [FAIL] HUT :: a hut raised by hand is a house by its shape (holds false, with the fault false) -- []
  [FAIL] SLEPT :: he sleeps the night in his own bed (holds false, with the fault false) -- 0 hours waited; 'The bed stands under the open sky. Close it in with walls, a door and a roof, and you can sleep in it.'
  [FAIL] SEASON :: and so is the hut (holds false, with the fault false) -- 12 pieces
DG_WORKS_E2E_SUMMARY: passed=7 failed=3 total=10
```

**test_dg_country_build_e2e** (rc=0, 283 s)
```
DG_COUNTRY_BUILD_SUMMARY: passed=35 failed=0 total=35
```

**test_dg_earth_e2e** (rc=0, 326 s)
```
DG_EARTH_E2E_SUMMARY: passed=38 failed=0
```

**test_dg_hamlet_e2e** (rc=0, 326 s)
```
DG_HAMLET_E2E: passed=32 failed=0
```

**test_dg_ways_cell_e2e** (rc=0, 321 s)
```
LIFE LAW: 17/17 passed
```

**test_hall_pages_by_keys** (rc=0, 85 s)
```
HALL PAGES BY KEYS: 40 passed, 0 failed
```

**test_journey_rules_page** (rc=0, 218 s)
```
RULES PAGE FIT: passed=30 failed=0 cut=0
JOURNEY RULES: 8 passed, 0 failed
```

**test_known_land_journey** (rc=1, 141 s)
```
SCRIPT ERROR: Invalid access to property or key 'atlas_view' on a base object of type 'Nil'.
FAIL KJ1a the map key opens the atlas on the valley's sheet
KNOWN LAND JOURNEY: 0/1 passed
```

**test_live_play_fixes_b** (rc=0, 127 s)
```
LIVE_PLAY_FIXES_B_SUMMARY: passed=11 failed=0 total=11
```

**test_lives_rules** (rc=0, 61 s)
```
```

**test_modkit_pack_e2e** (rc=1, 112 s)
```
CHECK FAIL M5 the settlement planner places the building in the heath's settlements, raised as its model 0
TEST modkit_pack_e2e FAIL (33 checks, 1 failed)
(tail)
CHECK ok   M6 the goods leave the pack and the coin is paid [1230, 120]
CHECK ok   M6 a finished errand leaves the board 
CHECK ok   M7 the pack's item is in the player's inventory ["clo.tunic", "clo.hose", "clo.boots", "clo.cloak", "wpn.short.knife", "kit.bread", "kit.bread", "kit.waterskin", "kit.flint", "heath_charm"]
CHECK ok   M8 the spell is learned and joins the player's spells ["ember_dart", "water_jet", "lightning", "peat_spark"]
CHECK ok   M8 the spell key's cycle selects it by its name Peat Spark
CHECK ok   M8 cast: MagicSystem knows the spell { &"ok": true, &"matter": false, &"spell": "peat_spark", &"element": "fire", &"school": "heat", &"site": "", &"why": "no matter here", "will_over": 0.0, "will": 61.0 }
CHECK ok   M9 turned off in the Mod Manager, after a restart none of the six is there 
TEST modkit_pack_e2e FAIL (33 checks, 1 failed)
```

**test_n_angling_e2e** (rc=5, 557 s)
```
  [FAIL] AN02 :: the float goes under, the HUD says strike, the key lands the fish: one less in the pool, one more in the creel -- You draw the line in. Nothing was near it. | 49 min | ["[@interact] Draw the line in", "[@interact] Draw the line in (the float trembles)", "[@interact] Fish the mill race"]
  [FAIL] AN03 :: a strike at once scares it; the pool keeps its fish -- The line goes out and the float settles.
  [FAIL] AN05 :: who watches the float lands more of them than who lays a line -- { "rod": 0, "cast": 7 }
  [FAIL] AN06 :: the millpond gives its own fish out of its own stock; in winter it is frozen, the race is not -- You draw the line in. Nothing was near it. | pond at (-68.94235, -0.893389, 45.41473)
  [FAIL] AN07 :: the pond and the biggest fish go through the save; an old save finds the pond full -- 3320 g
test_n_angling_e2e: 3 passed, 5 failed
```

**test_n_angling_e2e_mended** (rc=1, 325 s)
```
  [FAIL] AN03 :: a strike at once scares it; the pool keeps its fish -- The line goes out and the float settles.
test_n_angling_e2e: 7 passed, 1 failed
(tail)
  [FAIL] AN03 :: a strike at once scares it; the pool keeps its fish -- The line goes out and the float settles.
  [PASS] AN04 :: no strike: the worm is gone, the pool keeps its fish -- Too late. It has taken the worm and left you the hook.
  [PASS] AN05 :: who watches the float lands more of them than who lays a line -- { "rod": 11, "cast": 5 }
  [PASS] AN06 :: the millpond gives its own fish out of its own stock; in winter it is frozen, the race is not -- You strike, and it is on. You land Moonbeam Bream (1.4 kg). | pond at (-68.94235, -0.893389, 45.41473)
  [PASS] AN07 :: the pond and the biggest fish go through the save; an old save finds the pond full -- 1590 g
  refused: 
  [PASS] WK06 :: 0 script errors
test_n_angling_e2e: 7 passed, 1 failed
```

**test_n_land_e2e** (rc=0, 216 s)
```
N_LAND_E2E_SUMMARY: passed=45 failed=0
```

**test_n_needs_e2e** (rc=0, 219 s)
```
N_NEEDS_E2E_SUMMARY: passed=16 failed=0 total=16
```

**test_n_siege_look_e2e** (rc=1, 212 s)
```
  [FAIL] LIFT :: the siege is gone from the people's reasons; nobody hurries -- ["siege", "war", "story"]
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
== 23 passed, 1 failed ==
SUMMARY 23/24
```

**test_n_siege_look_e2e_probe** (rc=1, 219 s)
```
  [FAIL] LIFT :: the siege is gone from the people's reasons; nobody hurries -- ["siege", "war", "story"]
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
== 23 passed, 1 failed ==
SUMMARY 23/24
```

**test_old_deeds_live** (rc=1, 177 s)
```
CHECK FAIL the same marks after a save and load ["[@interact] Hilde\'s Granary", []]
TEST old_deeds_live FAIL (17 checks, 1 failed)
(tail)
CHECK ok   loaded 
CHECK ok   still the same day, so the two looks can be compared 
  differs after the load: tales
    ["You'll not pay for bread at my table. Not after the grain, ten years ago."]
    []
CHECK FAIL the same marks after a save and load ["[@interact] Hilde\'s Granary", []]
CHECK ok   no script errors 
TEST old_deeds_live FAIL (17 checks, 1 failed)
```

**test_old_deeds_live_probe** (rc=1, 172 s)
```
CHECK FAIL the same marks after a save and load ["[@interact] Hilde\'s Granary", []]
TEST old_deeds_live FAIL (17 checks, 1 failed)
(tail)
CHECK ok   loaded 
CHECK ok   still the same day, so the two looks can be compared 
  differs after the load: tales
    ["You'll not pay for bread at my table. Not after the grain, ten years ago."]
    []
CHECK FAIL the same marks after a save and load ["[@interact] Hilde\'s Granary", []]
CHECK ok   no script errors 
TEST old_deeds_live FAIL (17 checks, 1 failed)
```

**test_play_log** (rc=0, 202 s)
```
PLAY LOG: 17 passed, 0 failed
```

**test_playable_wave5_integrated** (rc=1, 241 s)
```
  [FAIL] W5-19 Walking player + canonical `interact` @ civic_cathedral_board -> NoticeFeed + WorldCodex 'livelihoods' — journal=6->6 toasts=10->10 ch=craftworks
  [FAIL] W5-21 Walking player + canonical `interact` @ assize_exchequer_pillar -> NoticeFeed + WorldCodex 'institutions' — journal=6->6 toasts=12->12 ch=almanac
  [FAIL] W5-22 Walking player + canonical `interact` @ apothecary_physick_post -> NoticeFeed + WorldCodex 'livelihoods' — journal=6->6 toasts=12->12 ch=almanac
  [PASS] W5-25 All 14 Craftworks & Arts pillar subsystems execute live via `pillar <id>` with valid state_hash — passed=14/14 failed=[]
  [PASS] W5-26 First 11 Civic & Livelihoods pillar subsystems execute live via `pillar <id>` — passed=11/11 failed=[]
  [PASS] W5-27 Remaining 11 Civic & Livelihoods pillar subsystems execute live via `pillar <id>` — passed=11/11 failed=[]
  [PASS] W5-28 All 12 Wayfaring, Seas & Spectacle pillar subsystems execute live via `pillar <id>` — passed=12/12 failed=[]
  [PASS] W5-29 All 18 Wave 3/4 Institutions & Living-World subsystems execute live via `pillar <id>` — passed=18/18 failed=[]
  [FAIL] W5-36 Canonical deterministic WAVE5_DIGEST computed cleanly — sha256=d34d80b4cedeb112
=== Wave 5 Summary: 32 passed, 4 failed (orphan_delta=0, codex=952, subsystems=79) ===
```

**test_playable_wave5_integrated_oldkey** (rc=0, 236 s)
```
  [PASS] W5-25 All 14 Craftworks & Arts pillar subsystems execute live via `pillar <id>` with valid state_hash — passed=14/14 failed=[]
  [PASS] W5-26 First 11 Civic & Livelihoods pillar subsystems execute live via `pillar <id>` — passed=11/11 failed=[]
  [PASS] W5-27 Remaining 11 Civic & Livelihoods pillar subsystems execute live via `pillar <id>` — passed=11/11 failed=[]
  [PASS] W5-28 All 12 Wayfaring, Seas & Spectacle pillar subsystems execute live via `pillar <id>` — passed=12/12 failed=[]
  [PASS] W5-29 All 18 Wave 3/4 Institutions & Living-World subsystems execute live via `pillar <id>` — passed=18/18 failed=[]
=== Wave 5 Summary: 36 passed, 0 failed (orphan_delta=0, codex=952, subsystems=79) ===
```

**test_plot_live** (rc=0, 151 s)
```
```

**test_road_days** (rc=0, 135 s)
```
ROAD DAYS: 8/8 passed
```

**test_sellsword_muster_journey** (rc=0, 365 s)
```
SUMMARY 36/36
```

**test_town_tables_live** (rc=0, 681 s)
```
SUMMARY 5/5
```

**test_w_craft_live** (rc=0, 232 s)
```
SUMMARY 39/39
```

**test_walked_siege_journey** (rc=0, 210 s)
```
SUMMARY 19/19
```

**test_we_country_e2e** (rc=0, 253 s)
```
WE COUNTRY: 14/14 passed
```

**test_we_road_ahead_e2e** (rc=0, 326 s)
```
WE ROAD AHEAD JOURNEY: 17/17 passed
```

**test_we_roads_e2e** (rc=0, 203 s)
```
WE ROADS: 21/21 passed
```

**test_we_sickness_journey** (rc=1, 420 s)
```
FAIL SJ4 they step back and say so  [[0, []]]
FAIL SJ5 after F9 he is as sick as he was  [["symptomatic", ""]]
FAIL SJ5 the same people sick, and no second telling  [[{ "baker": 2002, "dain_copper": 2004, "wendel_marsh": 2003 }, { "baker": 2002, "dain_copper": 2004, "wendel_marsh": 2003 }, { "216172782113783844": 2000 }]]
FAIL SJ6 the healer's draught cures him, at the price of the days  [0 paid, 10 on a plain day, card []]
WE SICKNESS JOURNEY: 26/30 passed
```

**test_we_sickness_journey_oldkey** (rc=1, 419 s)
```
FAIL SJ4 they step back and say so  [[0, []]]
FAIL SJ5 after F9 he is as sick as he was  [["symptomatic", ""]]
FAIL SJ5 the same people sick, and no second telling  [[{ "baker": 2002, "dain_copper": 2004, "wendel_marsh": 2003 }, { "baker": 2002, "dain_copper": 2004, "wendel_marsh": 2003 }, { "216172782113783844": 2000 }]]
FAIL SJ6 the healer's draught cures him, at the price of the days  [0 paid, 10 on a plain day, card []]
WE SICKNESS JOURNEY: 26/30 passed
```

**test_we_sight_journey** (rc=1, 170 s)
```
SCRIPT ERROR: Cannot call method 'get' on a null value.
  FAIL J2 the lamps burn in the gloom
  FAIL J4 asked about the weather, he says what truly comes  [overcast -> { "state": "rain", "in_hours": 4.0 }: Don't mind me, I'm only thinking. New boots, or new here? Maud of Nororias sits in our own hall and rules more towns than I could name. The bread costs the same, stranger.]
  FAIL J7 no script errors, no orphans  [["res://scenes/valley/tests/test_we_sight_journey.gd:158 _j1_theft: Cannot call method \'get\' on a null value. "] orphans 0 of 0]
```

**test_we_sight_journey_oldkey** (rc=1, 193 s)
```
SCRIPT ERROR: Cannot call method 'get' on a null value.
  FAIL J2 the lamps burn in the gloom
  FAIL J4 asked about the weather, he says what truly comes  [clear -> { "state": "overcast", "in_hours": 4.0 }: Don't mind me, I'm only thinking. New boots, or new here? Maud of Nororias sits in our own hall and rules more towns than I could name. The bread costs the same, stranger.]
  FAIL J7 no script errors, no orphans  [["res://scenes/valley/tests/test_we_sight_journey_oldkey.gd:159 _j1_theft: Cannot call method \'get\' on a null value. "] orphans 0 of 0]
```

**test_we_sight_journey_probe** (rc=1, 188 s)
```
SCRIPT ERROR: Cannot call method 'get' on a null value.
  FAIL J2 the lamps burn in the gloom
  FAIL J4 asked about the weather, he says what truly comes  [clear -> { "state": "overcast", "in_hours": 4.0 }: Don't mind me, I'm only thinking. New boots, or new here? Maud of Nororias sits in our own hall and rules more towns than I could name. The bread costs the same, stranger.]
  FAIL J7 no script errors, no orphans  [["res://scenes/valley/tests/test_we_sight_journey_probe.gd:165 _j1_theft: Cannot call method \'get\' on a null value. "] orphans 0 of 0]
```

**test_wild_hunt_journey** (rc=0, 526 s)
```
test_wild_hunt_journey: 13/13 passed
```

**Taken by GT8, 22:44 UTC, 40 suites: test_wild_hunt_journey, test_plot_live, test_we_road_ahead_e2e, test_n_land_e2e, test_n_needs_e2e, test_dg_bot_e2e, test_dg_hamlet_e2e, test_w_craft_live, test_walked_siege_journey, test_b5_second_theme_journey, test_dg_country_build_e2e, test_old_deeds_live, test_sellsword_muster_journey, test_config_live_defeat, test_dg_ways_cell_e2e, test_n_angling_e2e, test_modkit_pack_e2e, test_road_days, test_we_sickness_journey, test_camp_days_e2e, test_n_siege_look_e2e, test_dg_alive_walls_e2e, test_config_live_people, test_db_barrow_traps_e2e, test_play_log, test_accessibility_live_reach, test_controls_remap_journey, test_day_clock, test_journey_rules_page, test_town_tables_live, test_hall_pages_by_keys, test_config_live_camera, test_live_play_fixes_b, test_known_land_journey, test_playable_wave5_integrated, test_we_country_e2e, test_dg_earth_e2e, test_we_roads_e2e, test_we_sight_journey, test_lives_rules.** What is not named here is free.

The second part of GT8's idle work on SK's join 070e4a28, behind every request (the first: RES_0101_idle_sk-after-sweep_gt8). Played suites that no page of this join names, last run on 29 and 30 December.

**Reds, one by one:**

**test_dg_bot_e2e RED in HUT, SLEPT and SEASON: the same cause as test_dg_works_e2e (RES_0101_idle_sk-after-sweep_gt8), on which it is built.** The same wall at (24.48, -34.50) is refused, "Something stands there already": a plant of the country has grown on the test's plot; so no house, no bed, and the hut of 12 pieces after a season. That one is red on the named head too: older than the join. One cure for both: choose the plot by asking, not by fixed numbers. Ore, sale, tools and the season of his diggings are green.

**test_old_deeds_live RED in one row of 17, "the same marks after a save and load": the test's, proved; the save is right.** (Not the old cause of 29 December, which is mended: `s.sync_all()` stands there now.) The test greets the residents before the save and after the load, on the same day, and compares what they tell of his old deed. Before: "You'll not pay for bread at my table. Not after the grain, ten years ago." After: nothing. By a probe a second look right after the first, **without any save between**, hears nothing either: whoever has said it today does not say it again (the talk menu's rule). Cure: compare the second look before the save with the one after the load, or let a day pass. On the named head the row is red too, and with it "residents tell of it, nine years on" (nobody told it there at all; green here).

**test_modkit_pack_e2e RED in one row of 33, M5 "the settlement planner places the building in the heath's settlements": old, nothing of the join's.** Red in the same words on 580f8a80 and on its base 62c9a3d8 on 30 December. The mod's building is in the registry and is raised by its model; the planner places none of it in this country's settlements (0). Everything else of the mod (biome, culture, holidays, item, errand, spell, turning it off) is green.

**test_n_angling_e2e RED in five rows of eight (the strike lands no fish), green 8 of 8 on the named head: the join's new key rule and the test's haste; for a player it is a tenth of a second.** On this join E does what the words *on the screen* said when he pressed (`press_interact`, `_use_said`), and the screen asks for its words about ten times a second. The test reads what the world offers (`v.interact_prompt()`), sees "Strike!" and presses in the same instant; the screen still says "Draw the line in", so the press is dropped. With a copy that reads the screen (`v.hud.prompt_text()`) 7 of 8 are green, the fish is landed, the pond and the save are right; AN03 is left, which means to press before any words have changed, and wants a wait of its own. He has 0.95 s to strike, so at most a tenth of it is lost to him. (The same rule is behind TL9, RES_0101_131355.)

**For whoever keeps the tests' helpers: a hundred test files read `interact_prompt()`; where E follows at once they can fail on this join in the same way.** One cure for all: before the key goes down, the helper asks `v.hud.ask_prompt_now()` and lets a frame pass, or waits until the screen says what the world offers.

**test_we_sickness_journey: unsteady, no fault of the save.** Red in the same four rows (SJ4; SJ5 twice, "after F9 he is as sick as he was"; SJ6) twice here and once on the named head; then, on that head with nothing added but prints, 30 of 30. The prints show F5 writing the file and F9 bringing the camp pox back whole (symptomatic, 45 hours). How I read the red runs: `_loaded` waits 2400 *frames* for the new Chronicle, and a headless run beside another game goes through them before the load is done; the row then looks at the man the test has just cured, and SJ6 follows from it. SJ4 (they step back and say so, 0 or 1 of them) hangs on who stands near him. Cure: wait by the clock (60 s), not by frames. On 29 and 30 December it was green.

**test_dg_alive_walls_e2e RED in HITCH alone, a clock under load:** the longest of 20 later ways 19 ms, 8 allowed, with another game beside it; all else 22 of 23. I do not take it for more than that.

**test_db_barrow_traps_e2e: 17 of 17, but with two script errors, and they are the game's, in the barrow every journey has (for DUNGEONS).** `SiteReadings.places` lists for the map what he has read in each place. For Belorgard's own barrow it takes `DbBarrow.plan_in(...)`, and that plan is a small one (`hosted`, one empty level; its keys by a probe: site_id, kind, seed, tier, words, mission ..., no "rooms", no "entry"). While he has read nothing there, `texts` turns back at once. As soon as he has found the ninth man (`clues_read: ["the_ninth:words"]`), opening the map's page sends that plan to `SiteLive.site`, and `SiteSecrets.plan_secrets` (site_secrets.gd:168, 'rooms') and `SitePuzzles.generate` (site_puzzles.gd:85, 'entry') break off. The empty answer is kept, so it comes once a run and the map goes on; what he read there is missing from the map's list. The file is on the named head 66d7fd8655 as well, unchanged. Cure: in `texts` turn back (or read the barrow's own words) when the plan has no "rooms".

**test_camp_days_e2e RED in one row of 48, "W6: out to the Title and in by Continue", the same on the named head: the test does not get out of the journey; nothing of the camp is lost.** By a probe on 66d7fd8655: right after F5 a message stands on the screen; the first Esc takes that away and no menu comes (looked at for 5 s), the second Esc opens the pause menu; its main menu button then asks "Save and leave, Leave, Stay", and nobody answers. So he is still in the journey and there is no Continue to press. F5 and F9 in the same camp are green. Cure: Esc until the pause menu stands, then press `LeaveButton`. For INTERFACE to say: is it meant that a passing message swallows the first Esc?

**test_known_land_journey RED at its first row: parked on purpose, no finding.** The CI list says so itself ("waits: it plays cloud U's map sheet, which is not bound while the interface lane's chart is the one map"). GT8 should not have picked it.

**test_n_siege_look_e2e RED in one row of 24, LIFT "the siege is gone from the people's reasons; nobody hurries" (twice; green on the named head): the world has changed under the test, the people are right.** By a probe the Chronicle of this join lays a real siege to the test's town (Wilowyn: `besieged: true`, and a foreign host stands on the very spot). The test's `siege lift` at the console ends the game's own siege only; the Chronicle's goes on, `update_town_pressure` reads it, so "siege" stays among the town's reasons and whoever is out hurries (1.6). Flags, stalls, watch and market all come back. Cure: pick a seed whose town no host besieges, or lift the Chronicle's siege as well.

**test_playable_wave5_integrated RED in four rows of 36 (W5-19, 21, 22: he walks up to a thing, E, and nothing is written; W5-36 follows from them): again the join's key rule and a test's haste, proved.** The same suite with `LivingValley.planted_unsaid = true` (E acts by the world alone, as before) is 36 of 36. It presses in the same instant as he arrives, while the screen still shows the words of the place before. Cure as for the fishing: let the helper ask `v.hud.ask_prompt_now()` and wait a frame before E.

**test_we_sight_journey RED in three rows, three causes, none a fault of the game that I can see.**
- **J1 and J7 (the join's):** E at a stall opens the trade window now, at once; the test reads the old card (`interaction_card`, null by a probe) and breaks off with its only script error. So the hint "the fog is thick" before stealing is **not tested any more**: whoever mends the row should look whether the window's way to steal still says it. Green on the named head.
- **J2 "the lamps burn in the gloom" (the join's):** the row wants lamp hour 18.5 to the letter; since the day's length follows the season it is `DayLight.clock_hour(18.5)`. Cure: compare with that. Green on the named head.
- **J4 "asked about the weather" (red on the named head too):** the test looks for the question among the buttons of the first page; it stands behind "I have some questions" since the talk's menu. Cure: press `menu:questions` first (and `menu:more`), as for the teachers.

**The second part of GT8's sweep is through: 40 suites, 28 green; 12 not**, of them one real fault of the game (the barrow's readings on the map, above, on the named head too), two by the join's new E rule and the tests' haste (angling, wave5; TL9 was the first), the rest the tests' own, known, parked or the clock.

