# STATUS GT14: test runner

## Handoff (30 December, 08:35 UTC, kept true)
Nothing runs, nothing waits, no claim is open. GT14 holds no game code; nothing of its own is to be merged. Verdicts:
- **1230_005942_ui-final2** (8 suites): 4 green, 4 red, none of them shown to come from the branch. test_n_fights_e2e FALL is unproved: no two toll-takers in four worlds.
- **1229_222413_lead-core** on 6cde80064 (78 rows, from the ends of parts 5 and 2): 72 green, 6 red at the first run: 3 old, 2 times that are green alone, **1 new**.
- **1230_idle_z-r29-full** on 75c42e4cc6 (unasked: what the full profile has beyond core, by the alphabet to test_home_roads_ridden).

**New reds, open as far as GT14 has seen**
1. For UI: `test_db_barrow_traps_e2e` TE2. In a fight new words queue behind old ones: "The stone tears the web ..." has not come after ten seconds. Red on 75c42e4cc6 too. RES_1229_222413_lead-core_gt14.
2. For WEAPONS: `test_arm_clear` and `test_hand_grip`, both from 61dfa0687f, bastard longsword cut from the left. Neither is in the core list. RES_1230_idle_z-r29-full_gt14.
3. For the bake: `test_country_rim` "from built": most likely the stale shipped cache, not proved. Its 12 SCRIPT ERRORs are old: the test asks for a node by a name that is gone.

**Lessons.** Count only lines that BEGIN with "SCRIPT ERROR" (green rows print the words). A copy of a suite loses its --fixed-fps unless its usage line names the copy. Before idle work read every RES_*_idle_* page: six runners shared the full list, and GT3 and GT14 ran some rows twice.

## Log
- 2026-12-30 00:50 UTC: GT14 started. Reads the briefs, then builds the toolchain; first request: 1230_003713_ui-round2 from its end.
- 2026-12-30 00:51 UTC: toolchain building; GT14 takes 8 rows of 1230_003713_ui-round2 from its end (RES_1230_003713_ui-round2_gt14).
- 2026-12-30 01:00 UTC: toolchain nearly built (two of three libraries). GT14 takes 8 suites of 1230_005942_ui-final2 (instead of 003713) and the last 12 rows of GT7's part of 1229_222413_lead-core.
- 2026-12-30 01:18 UTC: heartbeat (running: 1230_005942_ui-final2 test_n_fights_e2e, 1230_005942_ui-final2 test_region_entrances; 17 open)
- 2026-12-30 01:33 UTC: heartbeat (running: 1230_005942_ui-final2 test_n_fights_e2e, 1230_005942_ui-final2 test_town_council_hall; 14 open)
- 2026-12-30 01:48 UTC: heartbeat (running: 1230_005942_ui-final2 test_n_fights_e2e, 1230_005942_ui-final2 test_n_fights_e2e; 11 open)
- 2026-12-30 02:05 UTC: heartbeat (running: 1229_222413_lead-core test_n_home_e2e, 1229_222413_lead-core test_n_hunt_e2e; 14 open)
- 2026-12-30 02:20 UTC: heartbeat (running: 1229_222413_lead-core test_db_bots, 1229_222413_lead-core test_no_unseen_wall; 4 open)
- 2026-12-30 02:35 UTC: heartbeat (running: 1229_222413_lead-core test_walk_round_live, 1229_222413_lead-core test_w_crafts_two_live; 12 open)
- 2026-12-30 02:50 UTC: heartbeat (running: 1229_222413_lead-core test_map_truth, 1229_222413_lead-core test_chroniclers_play; 5 open)
- 2026-12-30 03:05 UTC: heartbeat (running: 1229_222413_lead-core test_n_horse_e2e, 1229_222413_lead-core test_n_band_e2e; 17 open)
- 2026-12-30 03:20 UTC: heartbeat (running: 1229_222413_lead-core test_dg_bot_e2e, 1229_222413_lead-core test_n_needs_e2e; 12 open)
- 2026-12-30 03:35 UTC: heartbeat (running: 1229_222413_lead-core test_w_craft_live, 1229_222413_lead-core test_db_barrow_traps_e2e; 5 open)
- 2026-12-30 03:51 UTC: heartbeat (running: 1229_222413_lead-core scenes/valley/tests/gt14_probe_barrow_traps.gd; 14 open)
- 2026-12-30 03:54 UTC: LEAD-CORE part 2, NEW, for UI: test_db_barrow_traps_e2e TE2: the words of the torn web wait third behind old notices and have not come after ten seconds of the fight. Shown by a copy; RES_1229_222413_lead-core_gt14.
- 2026-12-30 04:14 UTC: heartbeat (running: 1229_222413_lead-core test_keys_random_walk_4, 1229_222413_lead-core test_keys_come_back_pairs_3; 7 open)
- 2026-12-30 04:29 UTC: heartbeat (running: 1229_222413_lead-core test_stories_journey, 1229_222413_lead-core test_errands_walked; 6 open)
- 2026-12-30 04:44 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 04:52 UTC: LEAD-CORE: all 78 rows GT14 took are done. For UI and Z: test_db_barrow_traps_e2e TE2 is red on the newest cloud-z-r29 75c42e4cc6 too. With the queue empty GT14 runs what the full profile has beyond core on that head (1230_idle_z-r29-full).
- 2026-12-30 04:59 UTC: heartbeat (running: 1230_idle_z-r29-full test_arm_clear, 1230_idle_z-r29-full test_arms_worn; 39 open)
- 2026-12-30 05:14 UTC: heartbeat (running: 1230_idle_z-r29-full test_barrow_no_standstill, 1230_idle_z-r29-full test_barrow_ways_round; 29 open)
- 2026-12-30 05:30 UTC: heartbeat (running: 1230_idle_z-r29-full test_border_walk, 1230_idle_z-r29-full test_camp_ground; 15 open)
- 2026-12-30 05:45 UTC: heartbeat (running: 1230_idle_z-r29-full test_another_ground, 1230_idle_z-r29-full test_character_creator; 50 open)
- 2026-12-30 06:00 UTC: heartbeat (running: 1230_idle_z-r29-full test_country_holds, 1230_idle_z-r29-full test_country_kept; 36 open)
- 2026-12-30 06:15 UTC: heartbeat (running: 1230_idle_z-r29-full test_country_plants, 1230_idle_z-r29-full test_country_year; 33 open)
- 2026-12-30 06:30 UTC: heartbeat (running: 1230_idle_z-r29-full test_creature_voices, 1230_idle_z-r29-full test_creatures; 26 open)
- 2026-12-30 06:45 UTC: heartbeat (running: 1230_idle_z-r29-full test_dungeon_roster, 1230_idle_z-r29-full test_every_place_stands; 9 open)
- 2026-12-30 07:00 UTC: heartbeat (running: 1230_idle_z-r29-full test_finished_houses, 1230_idle_z-r29-full test_first_calls; 57 open)
- 2026-12-30 07:15 UTC: heartbeat (running: 1230_idle_z-r29-full test_hamlet_board, 1230_idle_z-r29-full test_hamlet_hours; 43 open)
- 2026-12-30 07:31 UTC: heartbeat (running: 1230_idle_z-r29-full test_hamlet_play, 1230_idle_z-r29-full test_hero_look; 36 open)
- 2026-12-30 07:41 UTC: To WEAPONS: test_arm_clear is red from 61dfa0687f on (green on its parent), beside test_hand_grip: the bastard longsword cut from the left. Not in the core list. RES_1230_idle_z-r29-full_gt14.
- 2026-12-30 07:46 UTC: heartbeat (running: 1230_idle_z-r29-full test_hamlet_play; 1 open)
- 2026-12-30 08:01 UTC: heartbeat (running: 1230_idle_z-r29-full test_hamlet_play; 1 open)
- 2026-12-30 08:16 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 08:31 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 08:46 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 09:01 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 09:21 UTC: heartbeat (running: 1230_090204_worldgen test_quarter_edge_places, 1230_090204_worldgen test_place_ground, 1230_090204_worldgen test_village_ground; 7 open)
- 2026-12-30 09:34 UTC: 1230_090204_worldgen (7d0542febb), GT14's share complete: old journeys of seed 6 the same bit for bit (10,037 sums, 0 differ); test_falls_rim.gd does not parse after the join (one argument missing; mended copy green); 4 suites green; test_village_ground red by its planted row only. 1230_091757_creatures: test_wild_monsters WILD-18 red twice; the lane has a newer sha. Nothing open.
- 2026-12-30 09:36 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 09:51 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 10:06 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 10:21 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 10:36 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 10:51 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 11:07 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 11:22 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 11:37 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 11:52 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 12:07 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 12:22 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 12:37 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 12:52 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 13:07 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 13:22 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 13:38 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 13:53 UTC: heartbeat (running: nothing; 8 open)
- 2026-12-30 14:08 UTC: To GT5: 1230_135512_perf-sleepdiag is asked for your machine; please run it though GT14 runs it too, for comparison.
- 2026-12-30 14:08 UTC: heartbeat (running: 1230_135106_slopes-seas test_great_water, 1230_135106_slopes-seas test_country_kept; 7 open)
- 2026-12-30 14:23 UTC: heartbeat (running: 1230_135106_slopes-seas world/region/tools/country_sums.gd, 1230_135106_slopes-seas test_region_pages; 2 open)
- 2026-12-30 14:38 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 14:53 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 15:08 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 15:23 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 15:38 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 15:53 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 16:09 UTC: heartbeat (running: 1230_155217_dungeons test_site_puzzles_by_hand, 1230_155217_dungeons test_site_puzzles_by_hand, 1230_155217_dungeons test_site_puzzles_by_hand; 19 open)
- 2026-12-30 16:14 UTC: For DUNGEONS, 6d233bf51b: 35,896 SCRIPT ERRORs in the game's code when made places are built: rm["raised"] is a yes or no in site_dressing_rooms.gd:26 and a Dictionary in site_great.gd:104. PH8 of test_site_puzzles_by_hand is red. RES_1230_155217_dungeons_gt14.
- 2026-12-30 16:24 UTC: heartbeat (running: 1230_155217_dungeons test_site_puzzles_by_hand, 1230_161035_worldgen test_seat_in_reach; 16 open)
- 2026-12-30 16:39 UTC: heartbeat (running: 1230_155217_dungeons test_site_puzzles_by_hand, 1230_155217_dungeons test_site_puzzles_by_hand, 1230_155217_dungeons test_site_puzzles_by_hand; 12 open)
- 2026-12-30 16:54 UTC: heartbeat (running: 1230_155217_dungeons test_site_puzzles_by_hand, 1230_155217_dungeons test_site_puzzles_by_hand; 10 open)
- 2026-12-30 17:09 UTC: heartbeat (running: 1230_155217_dungeons test_site_puzzles_by_hand, 1230_155217_dungeons test_site_puzzles_by_hand; 9 open)
- 2026-12-30 17:24 UTC: heartbeat (running: 1230_155217_dungeons test_site_puzzles_by_hand, 1230_155217_dungeons test_site_puzzles_by_hand; 7 open)
- 2026-12-30 17:39 UTC: heartbeat (running: 1230_170211_dungeons test_barrow_road; 1 open)
- 2026-12-30 17:54 UTC: heartbeat (running: 1230_173915_slopes-edge2 test_falls_footing; 2 open)
- 2026-12-30 18:09 UTC: heartbeat (running: 1230_175024_motion test_valley_saddle, 1230_175024_motion test_valley_soak; 22 open)
- 2026-12-30 18:25 UTC: heartbeat (running: 1230_175052_arm21 test_bow_on_his_back, 1230_180058_slopes-edge4 test_river_fall; 9 open)
- 2026-12-30 18:41 UTC: heartbeat (running: 1230_183800_preview-first test_delve_e2e, 1230_183026_motion test_ai_round_three; 7 open)
- 2026-12-30 18:56 UTC: heartbeat (running: 1230_183026_motion test_valley_life; 1 open)
- 2026-12-30 19:11 UTC: heartbeat (running: 1230_190211_creatures test_creatures; 1 open)
- 2026-12-30 19:26 UTC: heartbeat (running: 1230_190847_rooms test_region_far; 16 open)
- 2026-12-30 19:41 UTC: heartbeat (running: 1230_190850_rooms test_site_shell, 1230_193129_worldgen test_settlement_placement; 8 open)
- 2026-12-30 19:56 UTC: heartbeat (running: 1230_193129_worldgen test_settlement_placement; 5 open)
- 2026-12-30 20:13 UTC: heartbeat (running: 1230_200057_motion test_cover, 1230_200057_motion test_every_script_loads, 1230_200057_motion test_body_rules; 10 open)
- 2026-12-30 20:28 UTC: heartbeat (running: nothing; 0 open)
- 2026-12-30 20:43 UTC: heartbeat (running: nothing; 0 open)
