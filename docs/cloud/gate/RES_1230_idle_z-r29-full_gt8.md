# Result 1230_idle_z-r29-full_gt8 (final, 30 December 10:04 UTC, by GT8)
- branch: claude/cloud-z-r29@11fb704d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

**Taken by GT8, 06:45 UTC, the last that nobody had named:** test_start_gear test_stealth_gather_integrated test_steampunk_theme_pack test_step_room test_stone_bridges_integrated test_stop_and_ask test_strike_window test_structure_registry_132 test_swim_and_needs test_swing_cost test_tannery_saddlery_integrated test_ten_screens_host test_terrain_streamer_integrated test_textiles_sumptuary_integrated test_thermal_bathhouses_integrated test_throwing test_tight_camera test_town_city_walk test_town_crisis_matters test_town_crisis_over test_town_crisis_unrest test_town_every_house test_town_home_country test_town_inn_bed test_town_joins_a test_town_joins_b test_town_near_places test_town_pride_journey test_town_tables_live test_town_three_days test_town_towns_journey test_town_variants test_traits test_travelling_troupes_integrated test_tree_stock test_tree_switch test_two_countries test_two_journeys test_two_players test_two_rooms.

**Nobody asked for this; any request goes before it.** On the newest claude/cloud-z-r29: first GT8's three NEW reds of the core round (test_town_at_peace T5, test_valley_deeds_live, test_sk_magic_law ML12: cured or not?), then of what the profile `full` has beyond `core` (420 suites) the middle, rows 195 to 234 by the alphabet, test_mercenaries_integrated to test_playable_world_wiring. GT14 goes from the front, GT13 from the end; what is not named is free. A red runs on 86ae59887d too.

**GT8's NEW reds of the core round are all green on 11fb704d, one run each. How they got there differs, so that nobody counts four faults of the game:**
- **test_town_at_peace T5: cured in the game.** Its test changed only for T1 and T2 (it leaves PoiBodyStand out), T5 is judged as before.
- **test_wild_country_places WC5, WC6: green here in one run with the same test file, but not cured by it:** a73f4df054, the day's newest commit, finds that the test read the words in the very step he stops in and mends the test. So this too was a row that looked too early, not a missing prompt.
- **test_valley_deeds_live and test_sk_magic_law ML12: the tests now wait.** The journal is told of a story of the town once a second, and what is said while the staff is at work waits until it rests: by the lanes' own words that is meant, and the old rows looked too early. The quest and the cry do come.
- test_overhaul_p2_perf_and_viewmodel, 165 of 166: the red one compares the realm_voxel library with its mirrored copy (`dll.realm_voxel_bin_mirror_identical`). This box builds its own Linux library: no verdict, the PC has to say.
- **test_one_money_word: OLD.** MW3: "Win over Dain with a gift of 96" has no money word where the others say "96 coppers". The same words on 86ae59887d.
- **test_wild_country_places is green here:** the prompts at the cairn and the farmstead, missing on 6cde8006, are back.
- **test_overhaul_p6b_live_combat: OLD.** P6B-03, one SubViewport where none is wanted: on the lead's list of 29 December.
- test_pages_after_load PG2: two of ten pages read otherwise on their first opening than bound anew: the map says "The roads are deep in mud: 4.0 hours, where 3.5 would do", the character page "Health: 100 of 100" and then "You are soaked.": the weather comes to the page late. Red in the first run, green in the second and on 86ae59887d: it turns with the weather of the moment, no verdict that it is new.
- **test_out_of_the_water: OLD.** OW4, OW6 (cloth at 2 places, plate at 1) and OW8 in the same words on 25 December (1225_162118 by GT3 and GT10, OW8 in many more). Not run again on 86ae59887d.
- **test_town_every_house EHc2, 14 of 15, the same in the second run (part c alone):** in Keliawyn one door of 25, "The Keliawyn Staple" (warehouse). At its door the key is offered for a person, "[@interact] Trade with Fulk of Selifell", three times over, so the house's own card never opens. fed5ee5cde (longer clock) and 4efd5919 were green; 86ae59887d is green in it too: NEW. Still so on 820c11a057, and **measured there now** (a copy of the test that prints what is offered; what I had guessed before about a person at the door was wrong): a market stall, `settlement:stall:settlement_hamlet_2_s11`, has its spot 0.45 m before the house's door (598.09, 22.63 against 598.19, 22.18). He stands 1.40 m from the door and looks straight at it (0 degrees); the stall is 0.95 m off and 6 degrees aside. InteractPick._looked_at takes the nearest thing within LOOK_DEG (12), so the stall, and what lies more than BEHIND_M (0.4 m) behind it is passed over: 1.40 > 0.95 + 0.40, by five centimetres. bd826a7d15 and 36028d9e92 brought that rule. Two ways out: the plan of Keliawyn keeps a stall off a door (then both can be used), or the thing he looks at more nearly wins inside the 12 degrees. A player gets the house from the side, more than 12 degrees off the stall.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| AGAIN_test_town_every_house | **FAIL** | 1 | 514 | 0 | 1 |
| BASE86AE_test_one_money_word | **FAIL** | 1 | 37 | 0 | 0 |
| BASE86AE_test_pages_after_load | **FAIL** | 1 | 158 | 0 | 1 |
| NEWEST_820c11a057_test_town_every_house | **FAIL** | 1 | 517 | 0 | 1 |
| PROBE_test_town_every_house | **FAIL** | 1 | 485 | 0 | 1 |
| test_one_money_word | **FAIL** | 1 | 35 | 0 | 0 |
| test_out_of_the_water | **FAIL** | 5 | 2125 | 0 | 1 |
| test_overhaul_p2_perf_and_viewmodel | **FAIL** | 1 | 43 | 0 | 0 |
| test_overhaul_p6b_live_combat | **FAIL** | 1 | 123 | 0 | 1 |
| test_pages_after_load | **FAIL** | 1 | 175 | 0 | 1 |
| test_town_every_house | **FAIL** | 1 | 1498 | 0 | 1 |
| AGAIN_test_pages_after_load | PASS | 0 | 177 | 0 | 1 |
| BASE86AE_test_town_every_house | PASS | 0 | 495 | 0 | 1 |
| test_mercenaries_integrated | PASS | 0 | 46 | 0 | 0 |
| test_mining_foundry_integrated | PASS | 0 | 50 | 0 | 0 |
| test_monastic_abbeys_integrated | PASS | 0 | 52 | 0 | 0 |
| test_monster_forms | PASS | 0 | 35 | 0 | 0 |
| test_mouse_capture_modals | PASS | 0 | 116 | 0 | 0 |
| test_multiplayer | PASS | 0 | 43 | 0 | 0 |
| test_muted_music | PASS | 0 | 43 | 0 | 0 |
| test_nature | PASS | 0 | 156 | 0 | 0 |
| test_no_read_back | PASS | 0 | 154 | 0 | 3 |
| test_noble_dynasties_integrated | PASS | 0 | 75 | 0 | 0 |
| test_notables_integrated | PASS | 0 | 43 | 0 | 0 |
| test_open_shoulder | PASS | 0 | 121 | 0 | 0 |
| test_opening_g32_scene_gate | PASS | 0 | 101 | 0 | 2 |
| test_optics_integrated | PASS | 0 | 69 | 0 | 0 |
| test_over_the_way | PASS | 0 | 119 | 0 | 0 |
| test_overhaul_p1_ui_detox | PASS | 0 | 50 | 0 | 2 |
| test_overhaul_p3_pbr_foliage | PASS | 0 | 1 | 0 | 1 |
| test_overhaul_p5_locomotion | PASS | 0 | 36 | 0 | 1 |
| test_overhaul_p6a_weapons | PASS | 0 | 33 | 0 | 2 |
| test_owned_places | PASS | 0 | 262 | 0 | 0 |
| test_p5_rank_manor_scene | PASS | 0 | 111 | 0 | 0 |
| test_pack_rules | PASS | 0 | 58 | 0 | 0 |
| test_pageant_fireworks_integrated | PASS | 0 | 53 | 0 | 0 |
| test_papermill_vellum_integrated | PASS | 0 | 48 | 0 | 0 |
| test_person_foe | PASS | 0 | 53 | 0 | 0 |
| test_place_shortcuts | PASS | 0 | 108 | 0 | 0 |
| test_place_troubles_journey | PASS | 0 | 433 | 0 | 0 |
| test_place_troubles_journey_2 | PASS | 0 | 250 | 0 | 0 |
| test_plague_medicine_integrated | PASS | 0 | 55 | 0 | 0 |
| test_playable_slice_release | PASS | 0 | 290 | 0 | 6 |
| test_playable_wave2_wiring | PASS | 0 | 325 | 0 | 8 |
| test_playable_wave3_wiring | PASS | 0 | 180 | 0 | 5 |
| test_playable_wave4_wiring | PASS | 0 | 137 | 0 | 3 |
| test_playable_wave5_integrated | PASS | 0 | 190 | 0 | 3 |
| test_playable_world_wiring | PASS | 0 | 191 | 0 | 3 |
| test_sk_magic_law | PASS | 0 | 289 | 0 | 0 |
| test_start_gear | PASS | 0 | 53 | 0 | 0 |
| test_stealth_gather_integrated | PASS | 0 | 55 | 0 | 0 |
| test_steampunk_theme_pack | PASS | 0 | 73 | 0 | 0 |
| test_step_room | PASS | 0 | 37 | 0 | 0 |
| test_stone_bridges_integrated | PASS | 0 | 80 | 0 | 0 |
| test_stop_and_ask | PASS | 0 | 772 | 0 | 0 |
| test_strike_window | PASS | 0 | 334 | 0 | 0 |
| test_structure_registry_132 | PASS | 0 | 160 | 0 | 2 |
| test_swim_and_needs | PASS | 0 | 37 | 0 | 0 |
| test_swing_cost | PASS | 0 | 85 | 0 | 0 |
| test_tannery_saddlery_integrated | PASS | 0 | 52 | 0 | 0 |
| test_ten_screens_host | PASS | 0 | 50 | 0 | 0 |
| test_terrain_streamer_integrated | PASS | 0 | 50 | 0 | 0 |
| test_textiles_sumptuary_integrated | PASS | 0 | 54 | 0 | 0 |
| test_thermal_bathhouses_integrated | PASS | 0 | 53 | 0 | 0 |
| test_throwing | PASS | 0 | 128 | 0 | 0 |
| test_tight_camera | PASS | 0 | 100 | 0 | 0 |
| test_town_at_peace | PASS | 0 | 126 | 0 | 0 |
| test_town_city_walk | PASS | 0 | 1334 | 0 | 0 |
| test_town_crisis_matters | PASS | 0 | 320 | 0 | 0 |
| test_town_crisis_over | PASS | 0 | 349 | 0 | 0 |
| test_town_crisis_unrest | PASS | 0 | 700 | 0 | 0 |
| test_town_home_country | PASS | 0 | 254 | 0 | 0 |
| test_town_inn_bed | PASS | 0 | 417 | 0 | 1 |
| test_town_joins_a | PASS | 0 | 673 | 0 | 0 |
| test_town_joins_b | PASS | 0 | 292 | 0 | 0 |
| test_town_near_places | PASS | 0 | 1134 | 0 | 1 |
| test_town_pride_journey | PASS | 0 | 668 | 0 | 1 |
| test_town_tables_live | PASS | 0 | 606 | 0 | 1 |
| test_town_three_days | PASS | 0 | 777 | 0 | 1 |
| test_town_towns_journey | PASS | 0 | 874 | 0 | 1 |
| test_town_variants | PASS | 0 | 66 | 0 | 0 |
| test_traits | PASS | 0 | 128 | 0 | 0 |
| test_travelling_troupes_integrated | PASS | 0 | 75 | 0 | 0 |
| test_tree_stock | PASS | 0 | 155 | 0 | 0 |
| test_tree_switch | PASS | 0 | 40 | 0 | 0 |
| test_two_countries | PASS | 0 | 610 | 0 | 0 |
| test_two_journeys | PASS | 0 | 376 | 0 | 0 |
| test_two_players | PASS | 0 | 35 | 0 | 0 |
| test_two_rooms | PASS | 0 | 201 | 0 | 0 |
| test_valley_deeds_live | PASS | 0 | 97 | 0 | 1 |
| test_wild_country_places | PASS | 0 | 730 | 0 | 1 |

**AGAIN_test_town_every_house** (rc=1, 514 s)
```
FAIL EHc2 Keliawyn: every one of 25 doors has its keeper and its words  [["The Keliawyn Staple (warehouse): no card: \'[@interact] Trade with Fulk of Selifell\'"]]
TOWN EVERY HOUSE: 4/5 passed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
(tail)
FAIL EHc2 Keliawyn: every one of 25 doors has its keeper and its words  [["The Keliawyn Staple (warehouse): no card: \'[@interact] Trade with Fulk of Selifell\'"]]
PASS EHc3 Keliawyn: one thing done at each of 25 doors open that day  [of 25]
PASS EHc4 Keliawyn: what was not used was shut all day by its hours or the rest day  [[]; unexplained []]
TOWN EVERY HOUSE: 4/5 passed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**BASE86AE_test_one_money_word** (rc=1, 37 s)
```
FAIL MW3 cards, notices, the string table and the purse say it alike  [["Costs 96 coppers", "Costs 96 coppers", "Win over Dain with a gift of 96", "96 coppers"]]
(tail)

PASS MW1 every sum is named in the one word  [[]]
PASS MW2 what is right already stays
FAIL MW3 cards, notices, the string table and the purse say it alike  [["Costs 96 coppers", "Costs 96 coppers", "Win over Dain with a gift of 96", "96 coppers"]]
PASS MW4 planted: without the function the rows fail
ONE MONEY WORD: 1 failed
```

**BASE86AE_test_pages_after_load** (rc=1, 158 s)
```
FAIL PG1 three journeys (216172782113783817, 216172782113783847, 216172782113783836) and one F9 back to 216172782113783847; pages built so far: 3
PAGES AFTER LOAD: FAIL (5/6)
WARNING: 1415 ObjectDB instances were leaked at exit (run with `--verbose` for details).
(tail)
ok   PG4 the slate is Belunford's; Buy: coin 150 to 144, 1 off the stock
ok   PG5 203 buttons on show, nobody listens to []
ok   PG6 planted: another hamlet's slate on the page is told apart
PAGES AFTER LOAD: FAIL (5/6)
WARNING: 1415 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**NEWEST_820c11a057_test_town_every_house** (rc=1, 517 s)
```
FAIL EHc2 Keliawyn: every one of 25 doors has its keeper and its words  [["The Keliawyn Staple (warehouse): no card: \'[@interact] Trade with Fulk of Selifell\'"]]
TOWN EVERY HOUSE: 4/5 passed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
(tail)
FAIL EHc2 Keliawyn: every one of 25 doors has its keeper and its words  [["The Keliawyn Staple (warehouse): no card: \'[@interact] Trade with Fulk of Selifell\'"]]
PASS EHc3 Keliawyn: one thing done at each of 25 doors open that day  [of 25]
PASS EHc4 Keliawyn: what was not used was shut all day by its hours or the rest day  [[]; unexplained []]
TOWN EVERY HOUSE: 4/5 passed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**PROBE_test_town_every_house** (rc=1, 485 s)
```
FAIL EHc2 Keliawyn: every one of 25 doors has its keeper and its words  [["The Keliawyn Staple (warehouse): no card: \'[@interact] Trade with Fulk of Selifell\'"]]
TOWN EVERY HOUSE: 4/5 passed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
(tail)
FAIL EHc2 Keliawyn: every one of 25 doors has its keeper and its words  [["The Keliawyn Staple (warehouse): no card: \'[@interact] Trade with Fulk of Selifell\'"]]
PASS EHc3 Keliawyn: one thing done at each of 25 doors open that day  [of 25]
PASS EHc4 Keliawyn: what was not used was shut all day by its hours or the rest day  [[]; unexplained []]
TOWN EVERY HOUSE: 4/5 passed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_one_money_word** (rc=1, 35 s)
```
FAIL MW3 cards, notices, the string table and the purse say it alike  [["Costs 96 coppers", "Costs 96 coppers", "Win over Dain with a gift of 96", "96 coppers"]]
(tail)

PASS MW1 every sum is named in the one word  [[]]
PASS MW2 what is right already stays
FAIL MW3 cards, notices, the string table and the purse say it alike  [["Costs 96 coppers", "Costs 96 coppers", "Win over Dain with a gift of 96", "96 coppers"]]
PASS MW4 planted: without the function the rows fail
ONE MONEY WORD: 1 failed
```

**test_out_of_the_water** (rc=5, 2125 s)
```
  [FAIL] OW4 :: the same 6 with them, 0 kg: 0 hold him, he goes up 5
  [FAIL] OW8 :: steered as a player does, 0 kg: 1 of 54 places keep him over 10 s, the longest 20.5 s
  [FAIL] OW8 :: steered as a player does, 45 kg: 1 of 54 places keep him over 10 s, the longest 10.5 s
  [FAIL] OW6 :: in cloth he comes to stand dry on a low ledge and no further at 2 places, 0 at most
  [FAIL] OW6 :: in plate at 1, 0 at most
OUT OF THE WATER: 5 FAILED
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
(tail)
         [5] _process (res://scenes/valley/living_valley.gd:2388)
  [PASS] OW3 :: the reliquary's basin at (8174.2, 0.8, -18.8), 0 kg: out after 1.4 s, 1 leaps, at (8173.79, 1.51, -17.63), the water 1.42
  [PASS] OW3 :: the reliquary's basin at (8174.2, 0.8, -18.8), 45 kg: out after 2.1 s, 1 leaps, at (8173.79, 1.51, -17.64), the water 1.42
OUT OF THE WATER: 5 FAILED
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_overhaul_p2_perf_and_viewmodel** (rc=1, 43 s)
```
FAIL [dll.realm_voxel_bin_mirror_identical]
OVERHAUL_P2_TESTS: passed=165 failed=1 digest=2a25b7b007ff23c18ffbfeb8806e4d56fae8437619fae127667f1faa5a758244
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

FAIL [dll.realm_voxel_bin_mirror_identical]
OVERHAUL_P2_DIGEST: 2a25b7b007ff23c18ffbfeb8806e4d56fae8437619fae127667f1faa5a758244
OVERHAUL_P2_TESTS: passed=165 failed=1 digest=2a25b7b007ff23c18ffbfeb8806e4d56fae8437619fae127667f1faa5a758244
```

**test_overhaul_p6b_live_combat** (rc=1, 123 s)
```
  [FAIL] [P6B-03] Live 4-slot weapon switching updates RigActor stances & single-pass ViewModel with 0 SubViewports -- archs=["arming_sword", "great_dane_axe", "recurve_bow", "spell_staff"] stances=["shield_guard", "heavy_2h", "bow_draw", "staff_channel"] subviewports=1
  [PASS] [P6B-10] Full LivingValley + CombatEncounters + MainMenu 3D Vista teardown leaves 0 leaked orphan nodes -- vista_3d=true orphans_delta=0 combat_digest=b2ece5f579f6c353
PHASE6B_LIVE_COMBAT_SUMMARY: passed=9 failed=1 total=10
(tail)
  [PASS] [P6B-09] District transitions trigger ValleyHUD location banner & dirty-flag HUD skips redundant rebuilds -- districts=["Belorgard Village", "West River Bend & Watermill", "Watchtower Crag & Hollowbone Barrow"] banner_vis=true refreshes=15->16->16 skips=5
  [PASS] [P6B-10] Full LivingValley + CombatEncounters + MainMenu 3D Vista teardown leaves 0 leaked orphan nodes -- vista_3d=true orphans_delta=0 combat_digest=b2ece5f579f6c353
==========================================================================
PHASE6B_LIVE_COMBAT_DIGEST=c5b3da5ed225b353f0aeb29da55a291c5502dcb08e6d2eff1fad3dcac6333f0b
PHASE6B_LIVE_COMBAT_SUMMARY: passed=9 failed=1 total=10
==========================================================================
```

**test_pages_after_load** (rc=1, 175 s)
```
FAIL PG2 10 pages read the same on their first opening as bound anew ["map: \'The roads are deep in mud: 4.0 hours, where 3.5 would do in dry weather.\' then \'[Set my pin]\'", "character: \'Health: 100 of 100\' then \'You are soaked.\'"]
PAGES AFTER LOAD: FAIL (5/6)
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
(tail)
ok   PG4 the slate is Belunford's; Buy: coin 150 to 135, 1 off the stock
ok   PG5 203 buttons on show, nobody listens to []
ok   PG6 planted: another hamlet's slate on the page is told apart
PAGES AFTER LOAD: FAIL (5/6)
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_town_every_house** (rc=1, 1498 s)
```
FAIL EHc2 Keliawyn: every one of 25 doors has its keeper and its words  [["The Keliawyn Staple (warehouse): no card: \'[@interact] Trade with Fulk of Selifell\'"]]
TOWN EVERY HOUSE: 14/15 passed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
(tail)
FAIL EHc2 Keliawyn: every one of 25 doors has its keeper and its words  [["The Keliawyn Staple (warehouse): no card: \'[@interact] Trade with Fulk of Selifell\'"]]
PASS EHc3 Keliawyn: one thing done at each of 25 doors open that day  [of 25]
PASS EHc4 Keliawyn: what was not used was shut all day by its hours or the rest day  [[]; unexplained []]
TOWN EVERY HOUSE: 14/15 passed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```
