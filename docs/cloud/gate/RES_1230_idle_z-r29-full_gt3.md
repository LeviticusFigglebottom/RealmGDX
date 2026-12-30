# Result 1230_idle_z-r29-full_gt3 (final, 07:50 UTC, by GT3)
- branch: claude/cloud-z-r29 @ fe6863b68; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**DONE, 07:50 UTC: 54 suites, 52 green, 2 red.** One NEW red, in the game: test_hand_grip (61dfa0687f, below); one old, the test's: test_input_and_prefs_wiring.

**Nobody asked for this; any request goes before it.** Of what the profile full has beyond core (420 suites): rows 96 to 149 by the alphabet, which GT11b named as free, on claude/cloud-z-r29 fe6863b68. A red runs once more alone, then on 86ae59887d. Taken: test_feelings, test_festivals_integrated, test_figure_bones, test_figure_sculpt, test_finished_houses, test_first_calls, test_first_look, test_flagon_first_minute, test_followups, test_forestry_glassworks_integrated, test_fp_ribbon, test_full_world_integration, test_gate_roads_clear, test_gauge_depth, test_goldsmith_lapidary_integrated, test_grand_tournament_integrated, test_ground_shortcuts, test_hamlet_board, test_hamlet_day_e2e, test_hamlet_hours, test_hamlet_integration, test_hamlet_place_name, test_hamlet_play, test_hand_grip, test_headgear, test_heraldry_atlas_integrated, test_herds_unseen, test_hero_look, test_home_land, test_home_land_climate, test_home_roads_ridden, test_horology_bells_integrated, test_horsemanship_stables_integrated, test_house_back, test_house_entries, test_house_room, test_houses_ahead, test_hydropower_mills_integrated, test_inn_captions_prose, test_inn_interact_pick, test_input_and_prefs_wiring, test_institutional_realm_hub, test_interact_pick, test_interior_kits_integrated, test_intrigue_integrated, test_item_loop, test_items_valley_live, test_kept_ground, test_key_by_the_look, test_knobs, test_l10n_runtime_bridge, test_l10n_string_table, test_ladder_in_play, test_land_haze.

- **test_hand_grip: NEW against 86ae59887** (818 of 818 there; red twice on fe6863b68), 817 of 818: in the light cut from the left with the bastard longsword his right wrist bends to **118 degrees** in the middle of the blow (0.37 of its active part; 80 allowed). Green on 29dd8411c9 (motion). Not in the core list, so the gate did not see it. **The commit is 61dfa0687f** (weapons, "A two-edged blade no longer turns over in a cut"): its parent has 0 faults of 818, it has this one, to the degree; 29dd8411, e3ef681b, ad7c0774 and 4c674955 of motion are clean. By its own text the roll of a two-edged blade is planned once now and "the grip gives what the wrist lacks"; here the grip does not give enough. **It lies in the game, not in the test**, and is small: one weapon, one cut, a few ticks, a wrist bent too far; nothing about hits. It is in 6cde80064 too.

- **test_input_and_prefs_wiring** 31 of 32: **OLD, the test's:** it has the number 133 written into it, there are 136 actions and all 136 are registered; the same on 86ae59887. Mend: count data/input/actions.json.

53 pass, 5 not; SCRIPT ERROR lines 0; leaks at exit: test_flagon_first_minute, test_hamlet_board, test_hamlet_day_e2e, test_hamlet_play, test_items_valley_live

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_feelings | PASS | 40 | 3.1 | 1 |
| test_festivals_integrated | PASS | 50 | 3.2 | 1 |
| test_figure_bones | PASS | 39 | 3.1 | 1 |
| test_figure_sculpt | PASS | 43 | 3.1 | 1 |
| test_finished_houses | PASS | 86 | 3.5 | 1 |
| test_first_calls | PASS | 49 | 4.0 | 1 |
| test_first_look | PASS | 145 | 4.6 | 1 |
| test_flagon_first_minute | PASS | 98 | 5.3 | 1 |
| test_followups | PASS | 55 | 4.8 | 1 |
| test_forestry_glassworks_integrated | PASS | 48 | 3.0 | 1 |
| test_fp_ribbon | PASS | 42 | 3.3 | 1 |
| test_full_world_integration | PASS | 46 | 3.2 | 1 |
| test_gate_roads_clear | PASS | 168 | 3.1 | 1 |
| test_gauge_depth | PASS | 308 | 4.5 | 1 |
| test_goldsmith_lapidary_integrated | PASS | 56 | 3.2 | 1 |
| test_grand_tournament_integrated | PASS | 52 | 3.2 | 1 |
| test_ground_shortcuts | PASS | 102 | 3.8 | 1 |
| test_hamlet_board | PASS | 928 | 5.7 | 1 |
| test_hamlet_day_e2e | PASS | 243 | 4.7 | 1 |
| test_hamlet_hours | PASS | 123 | 3.1 | 1 |
| test_hamlet_integration | PASS | 255 | 5.6 | 1 |
| test_hamlet_place_name | PASS | 150 | 4.4 | 1 |
| test_hamlet_play | PASS | 1049 | 5.1 | 1 |
| test_hand_grip | **red** | 59 | 3.3 | 1 |
| test_hand_grip.again | **red** | 64 | 3.3 | 1 |
| test_hand_grip.on_86ae5988 | PASS | 64 | 3.2 | 1 |
| test_headgear | PASS | 115 | 3.1 | 1 |
| test_heraldry_atlas_integrated | PASS | 42 | 3.1 | 1 |
| test_herds_unseen | PASS | 59 | 3.1 | 1 |
| test_hero_look | PASS | 44 | 3.1 | 1 |
| test_home_land | PASS | 672 | 4.9 | 1 |
| test_home_land_climate | PASS | 220 | 4.7 | 1 |
| test_home_roads_ridden | PASS | 76 | 3.9 | 1 |
| test_horology_bells_integrated | PASS | 53 | 3.2 | 1 |
| test_horsemanship_stables_integrated | PASS | 34 | 3.1 | 1 |
| test_house_back | PASS | 42 | 3.2 | 1 |
| test_house_entries | PASS | 228 | 3.9 | 1 |
| test_house_room | PASS | 514 | 3.1 | 1 |
| test_houses_ahead | PASS | 185 | 4.3 | 1 |
| test_hydropower_mills_integrated | PASS | 50 | 3.2 | 1 |
| test_inn_captions_prose | PASS | 36 | 3.1 | 1 |
| test_inn_interact_pick | PASS | 53 | 4.6 | 1 |
| test_input_and_prefs_wiring | **red** | 38 | 3.1 | 1 |
| test_input_and_prefs_wiring.again | **red** | 34 | 3.1 | 1 |
| test_input_and_prefs_wiring.on_86ae5988 | **red** | 36 | 3.2 | 2 |
| test_institutional_realm_hub | PASS | 37 | 3.2 | 1 |
| test_interact_pick | PASS | 34 | 3.1 | 1 |
| test_interior_kits_integrated | PASS | 65 | 3.1 | 1 |
| test_intrigue_integrated | PASS | 49 | 3.1 | 1 |
| test_item_loop | PASS | 38 | 3.0 | 2 |
| test_items_valley_live | PASS | 138 | 4.4 | 1 |
| test_kept_ground | PASS | 179 | 4.8 | 1 |
| test_key_by_the_look | PASS | 264 | 4.4 | 1 |
| test_knobs | PASS | 229 | 5.6 | 1 |
| test_l10n_runtime_bridge | PASS | 37 | 3.1 | 1 |
| test_l10n_string_table | PASS | 34 | 3.1 | 1 |
| test_ladder_in_play | PASS | 120 | 4.6 | 1 |
| test_land_haze | PASS | 33 | 3.1 | 1 |

test_hand_grip:
```
  FAILED wrist bastard_longsword light left r: 118 deg at ACTIVE 0.37 (limit 80)
```

test_hand_grip.again:
```
  FAILED wrist bastard_longsword light left r: 118 deg at ACTIVE 0.37 (limit 80)
```

test_input_and_prefs_wiring:
```
  [FAIL] PlayerController/InputBinder registers all 133 canonical actions into InputMap registered=136/136
INPUT & PREFS WIRING FAIL 31/32
```

test_input_and_prefs_wiring.again:
```
  [FAIL] PlayerController/InputBinder registers all 133 canonical actions into InputMap registered=136/136
INPUT & PREFS WIRING FAIL 31/32
```

test_input_and_prefs_wiring.on_86ae5988:
```
  [FAIL] PlayerController/InputBinder registers all 133 canonical actions into InputMap registered=136/136
INPUT & PREFS WIRING FAIL 31/32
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
ok   every world's word is a land the basin can wear: { "daggerfall_classic": "steppe", "dark_age": "", "free_cities": "", "frontier_colonies": "deepwood", "old_empire": "", "shattered_provinces": "highland_moor" }
ok   daggerfall_classic begins in steppe
ok   daggerfall_classic: a climate the player chose goes before it
ok   frontier_colonies begins in deepwood
ok   frontier_colonies: a climate the player chose goes before it
ok   shattered_provinces begins in highland_moor
ok   shattered_provinces: a climate the player chose goes before it
ok   deepwood is a land, without a coast
ok   highland_moor is a land, without a coast
ok   steppe is a land, without a coast
ok   taiga is a land, without a coast
ok   birch_hills is a land, without a coast
ok   olive_terraces is a land, without a coast
ok   laurel_forest is a land, without a coast
ok   savanna is a land, without a coast
ok   cactus_scrub is a land, without a coast
ok   deepwood wears what there is
ok   highland_moor wears what there is
ok   taiga wears what there is
ok   olive_terraces wears what there is
ok   laurel_forest wears what there is
ok   savanna wears what there is
ok   cactus_scrub wears what there is
ok   steppe wears what there is
ok   a temperate journey: no other land
ok   a hot journey of seed 7: savanna
ok   the valley was built in it
ok   the same ground and the same 35 houses
ok   it is taken along to other scenes
ERROR: Condition "ret.is_empty()" is true. Returning: ret
   at: raw_to_base64 (core/core_bind.cpp:1364)
   GDScript backtrace (most recent call first):
       [0] to_dict (res://world/mapknow/map_knowledge.gd:504)
       [1] _read_part (res://core/game_session.gd:484)
       [2] _collect_game_plan (res://core/game_session.gd:520)
       [3] take_for_save (res://core/game_session.gd:787)
       [4] save_to_file (res://core/game_session.gd:772)
       [5] save_valley (res://scenes/valley/valley_session.gd:3260)
       [6] action_quick_save (res://scenes/valley/living_valley.gd:4171)
       [7] _run (res://tests/saves/test_home_land_climate.gd:87)
       [8] open (res://tests/saves/home_land_lib.gd:18)
ok   it is saved
ok   the mountains round a frozen valley are drawn as its land, not as bare numbers
ok   a frozen journey: the mill's bay is ice (584 boxes)
ok   it bears where the water stands still (1260 places) and nowhere on the river (9221); wrong in 0
ok   loaded: savanna again
WARNING: DungeonBarrowSave: barrow state is for another barrow (layout 85647cfd1836); the barrow starts fresh
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] attach (res://world/dungeons/dungeon_barrow_save.gd:98)
         [1] bind (res://world/dungeons/dungeon_barrow_save.gd:58)
         [2] _build_embedded_dungeon (res://scenes/valley/valley_world.gd:2263)
         [3] build_valley (res://scenes/valley/valley_world.gd:522)
         [4] _ready (res://scenes/valley/living_valley.gd:654)
         [5] open (res://tests/saves/home_land_lib.gd:15)
         [6] _run (res://tests/saves/test_home_land_climate.gd:133)
         [7] close (res://tests/saves/home_land_lib.gd:24)
ok   a journey from before the word keeps its meadow, whatever the menu's rules say
SUMMARY PASS
```
