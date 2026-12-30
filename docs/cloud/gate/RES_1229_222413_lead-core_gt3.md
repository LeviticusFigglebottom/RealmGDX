# Result 1229_222413_lead-core_gt3 (final, 05:47 UTC, by GT3)
- branch: claude/cloud-z-r29 @ 6cde80064; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Part 1 of 6: 170 of 183 rows run, 156 green, 14 to look at.** 6cde80064, core profile, each row as the CI runs it (its own --fixed-fps, a SCRIPT ERROR counts as red). Not run yet: 13.

To look at: test_ai_round_three (red), test_bout_and_guard (red), test_config_live_quests (red), test_dg_perils_beasts_e2e (red), test_inn_town (red), test_pad_reach_all_screens (PASS, 1 SCRIPT ERROR), test_sk_finesse_keys (red, 2 SCRIPT ERROR), test_sk_magic_seat (red), test_town_life_journey (red, 1 SCRIPT ERROR), test_valley_player_words (red), test_w_court_live (red), test_war_preset_bound (red), test_wild_country_places (red), test_world_key_receivers_below (red).

### PART 1, THE ACCOUNT (GT3, 30 December, 05:55 UTC): COMPLETE, all 183 rows have a verdict on 6cde80064: 168 green, 15 red
157 green and 13 red here; of the 13 given away 11 are green (GT8, GT10, GT13), test_life_law fell once and was green alone (GT10), test_envoys is old, the same on 86ae59887 (GT10).
**No new red of part 1 that I ran lies in the game.** New against 86ae59887, each proved to be the test's own, with its mend below:
test_sk_finesse_keys FINK6 (mended by 289b338a65), test_bout_and_guard BT4 (mended by 444eb3d2d1), test_w_court_live, test_sk_magic_seat, test_world_key_receivers_below (`rest_wait`).
Old, red on 86ae59887 or known from before it: test_config_live_quests, test_valley_player_words, test_inn_town, test_ai_round_three (time), test_town_life_journey (hangs), test_war_preset_bound, test_dg_perils_beasts_e2e (time), test_wild_country_places (by chance), and `dig_tool` in test_world_key_receivers_below; test_pad_reach_all_screens is green with one old SCRIPT ERROR that leaves three rows unasked.
Of the old ones these are seen by a player: test_inn_town (nobody in the inn says the town's name), test_war_preset_bound (the card speaks of a war that is barred), test_dg_perils_beasts_e2e (a hitch of about 34 ms when a raiding pack comes).

### Reds, each as it comes
- **test_config_live_quests** (row 11 checks, 1 red): `quests.director_strength`: off against normal gives the same quests over 14 days (2 quests, 0 nudges, 1 spawned). A sister row (`quests.complication_rate`) was red in the same way on 4d04747b, 25 December. **OLD:** red in the same row again alone and on 86ae59887.
- **test_sk_finesse_keys** FINK6, 8 of 9, 2 SCRIPT ERRORs: **NEW against 86ae59887** (9 of 9 there; proved this afternoon, RES_1229_181704_weapons_gt3; not run again). It came with 8126f7c5a2, one of the ten audited commits: `HorseBody._stamina` reads the table `MountData._drain[_gait_i]` before anything has loaded it. Seen with a bare HorseBody in the test only; in a journey the data is loaded long before. Cure, one line: `MountData.fresh()` at the top of `_stamina`, or ask `MountData.gait_drain(gait)`. Since then answered in the round-two branches by 289b338a65 (the test asks for the numbers first); it stands red on 6cde80064 only.
- input_lint --strict-raw: no red. The first call (22:35) failed on my own command line (the script path was cut off, "unknown option"); called rightly by hand on the same commit it ends 0: 136 actions, 0 schema errors, 0 raw-key matches.
- **test_pad_reach_all_screens**: 1 SCRIPT ERROR, "Trying to assign invalid previously freed instance", in the test itself (`_audit`, line 74: `var start: Control = r["start"]`). It is at the page "New Journey / Where you begin": the control on which the audit began is gone when the walk ends, `_audit` breaks off, and the three P1 rows of that page are NOT checked. The other rows go on. **OLD:** the same error at the same page in the repeat and on 86ae59887. Those three rows have been unchecked since before the last build.
- **test_valley_player_words** W1, 4 of 5: the row asks for more than 10 toast literals in the scripts of the valley and finds 5; the list of bad words is empty, so nothing is wrong with a text the player reads. The same red with 4 literals stood on 8e72c007 before. Presumably most toasts no longer stand as literals in the scripts (they go through ScreenWords.w). **OLD:** W1 is red in the repeat and on 86ae59887 as well.
- **test_bout_and_guard** BT4, 40 of 41: "with a foe two metres behind him the Flagon's door is no less a door". **NEW against 86ae59887** (41 of 41 there; red in the repeat alone as well). It is the test that is behind, not the game: in a new journey the Flagon is now the hall in the town with an open door, and `FlagonDoor.on_step` gives no words and no key there on purpose ("an open door: one walks in", 728ba61717, people). The row still waits for the old door's words. **Proved:** the same test on the same commit with one line more at the top of `_initialize`, `RoomsSwitch.new_journeys = RoomsSwitch.OLD`, is 41 of 41 green. So the test needs that line, or the row a second half for the open door; nothing in the game stands in the way of the build here.
- **test_inn_town** IT2, 7 of 8: **OLD**, not run again: the same row in the same words is red on 86ae59887 and fed5ee5cde (GT6, RES_1229_192435_people_gt6). No foreign name is found and the ruler is named; what is missing is that somebody says the own name of the town (GT4, RES_1229_195352_people_gt4). Its 0 SCRIPT ERROR row is green.
- **test_ai_round_three** R3-PERF-02: the time of the AI director's tick, p95 6.2 ms and p99 7.5 (4 and 8 allowed), with two other jobs beside it. **Known old** as a time red of these boxes (GT5, 25 December: p95 6.9 to 11.3 alone). **OLD:** red on 86ae59887 too. Mean, p95, p99 in ms, one to two jobs beside: 6cde80064 3.678, 6.218, 7.515 and 3.376, 4.702, 6.327; 86ae59887 3.559, 5.437, 6.675.
- **test_w_court_live** C3 (nobody of the accused's people is told), C6 (the stocks do not empty: "after -1 nights"), C5 (heard 2): 19 of 22. **New, and by all signs the TEST's:** GT7 foretold it (RES of gt7, test_w_lord_live): its private helper asks for a bed at the Flagon's door, a new journey has the open hall there, so no night passes. **Proved the test's:** 22 of 22 with `REALM_ROOMS=0` and on 86ae59887. The mend (`LJ.stand_for_rest` in `_rest_at_inn`), tried on ui-round2: C5 and C6 green. C3 stays: in a new journey neither of the day's two accused has kin (with the old rooms Matron Edyth Barrow is told); the new household changes who is accused, so the test must look for a case with kin over more days.
- **test_sk_magic_seat** MS4 and, following from it, MS5, 4 of 6: in 240 s of the wall clock no warning and no charge came for a Flame cast in the street (`[]`), neither for slot 1 nor slot 0. By its code the test asks for somebody who sees it. The other rows of the second seat are green. Green on the hub before. **NEW:** red again in the repeat, green on 86ae59887 (warned, charged, bounty 25). **By a probe the test's own, not the game's:** one key casts both forms; what the crosshair rests on close by gets the harmless touch, all else the bolt. The test goes where most people stand; that is now at the Flagon (-29.3, -20.8), four of them, and there every one of 44 Flames went out as a `touch`, which the law rightly lets pass, with three pairs of eyes on him. On 86ae59887 he stands in the street (13.8, 2.3) and casts the `bolt`: warned, then charged. Mend: choose a spot under the open sky (or cast level, not up). **Proved:** 6 of 6 with `REALM_ROOMS=0`.
- **test_town_life_journey** TJ5a, then 1 SCRIPT ERROR at line 103 (`ValleyRest.of(v)._card` is Nil), where the test stops and does not end; I ended my run by hand. By day the inn's first page shows no row for a bed (`[]`; wanted: shut, with the reason), and the wait key opens no card. **OLD:** the same row, the same error and the same stop in the repeat and on 86ae59887 (I ended those runs by hand too). A test that hangs costs its full time limit each round: worth a guard at line 103.
- **test_war_preset_bound** one row: in the realm that is bound to no war, the card before the start still says "A war between you could go either way" where it should say that none can be declared. **Known since 24 December** (d7bfed25, in the same words, reported to Z then): a small untruth on the card, not of this batch; the ban itself holds, as the decrees page row is green. **OLD:** the same row on 86ae59887.
- **test_dg_perils_beasts_e2e** 11 of 12, COST: one body of the pack takes 34.0 ms on the main thread (4 allowed). **Known OLD**, not run again: 27.3 and 32.7 ms on two states before (batch 7 among them). A hitch of a frame or two when such a pack comes, not new.
- **test_world_key_receivers_below** KR3: two actions do nothing to be seen below ground and have no reason in the list: `dig_tool` (OLD, as in the sister tests) and **`rest_wait`** (the wait key; not known before). Every key and pad route does what its action does (KR1, KR2 green). Green on 25 December. **`dig_tool` OLD, `rest_wait` NEW:** both missing twice on 6cde80064, `dig_tool` alone on 86ae59887 (put right 04:07 UTC; for a minute I had called both old). **Proved the test's:** since 4f311ad336 the same line is not said twice while a fight lasts; the test presses the wait key more than once with foes about, so its refusal ("not below ground") is not shown again. With `ValleyHUD.planted_fight_again = true` the line is there and only `dig_tool` is left. Mend: set that in the test.
- **Given over:** to GT10 test_stop_and_ask_tithe, test_envoys, test_war_march, test_life_births_deaths, test_life_law, test_life_friends (test_sk_magic_foes was in its fifth minute here and ends here); to GT13 the 13 it names in its file (04:12 UTC). None was begun here.
- **Taken back from GT13, 04:49 UTC, as GT3 is free again: test_wild_country_places, test_story_anchor_reach, test_story_play_past_2, test_w_table_live.** test_war_march and test_stop_and_ask_tithe are done by GT10.
- **test_wild_country_places** (taken back from GT13) WC5 and WC6, 6 of 8: at the farmstead and at a cairn E works, the card opens, a button does its thing; only the WORDS were empty when the test read them, at once after the walk. Green on earlier shas. **OLD, by chance:** 8 of 8 in the repeat; 86ae59887 has the same empty words at the cairn (WC6). **Mend, tried, 8 of 8:** `await p.frames(12)` in `act_at` before the words are read; at once they are empty at just these two places, 12 frames on they stand there.

166 pass, 28 not; SCRIPT ERROR lines 8; leaks at exit: test_ai_round_three, test_ai_round_three.again, test_ai_round_three.on_86ae5988, test_border_walk_2, test_bout_and_guard.on_86ae5988, test_days_pass, test_door_parking, test_free_goal, test_leaving_asks, test_n_weave_e2e, test_pad_reach_all_screens, test_pad_reach_all_screens.again, test_pad_reach_all_screens.on_86ae5988, test_shot_as_drawn, test_sk_magic_foes, test_sk_magic_seat.on_86ae5988, test_sk_traces_country, test_story_anchor_reach, test_valley_mounts, test_valley_player_words.on_86ae5988, test_w_court_live.on_86ae5988, test_w_road_days_live, test_war_preset_bound, test_war_preset_bound.on_86ae5988, test_waystone_stones, test_we_open_sky_journey, test_wild_country_places, test_wild_country_places.again, test_wild_country_places.on_86ae5988, test_wild_country_places.words_waited, test_wild_encounters_journey, test_world_furnished_inn, test_world_key_receivers_below, test_world_key_receivers_below.again, test_world_key_receivers_below.lines_again, test_world_key_receivers_below.on_86ae5988

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| input_lint | PASS | 2 | 0 | 3 |
| test_ai_round_three | **red** | 222 | 4.3 | 2 |
| test_ai_round_three.again | **red** | 210 | 4.4 | 1 |
| test_ai_round_three.on_86ae5988 | **red** | 207 | 4.3 | 1 |
| test_any_sword | PASS | 281 | 4.9 | 2 |
| test_b5_second_theme_journey | PASS | 117 | 3.9 | 2 |
| test_bandit_captain_notice | PASS | 44 | 3.0 | 2 |
| test_beast_lairs | PASS | 54 | 3.1 | 1 |
| test_blood | PASS | 42 | 3.0 | 2 |
| test_border_walk_2 | PASS | 250 | 4.8 | 1 |
| test_bout_and_guard | **red** | 196 | 4.8 | 1 |
| test_bout_and_guard.again | **red** | 196 | 4.7 | 1 |
| test_bout_and_guard.on_86ae5988 | PASS | 169 | 4.6 | 1 |
| test_config_chronicle_reach | PASS | 106 | 3.1 | 2 |
| test_config_live_quests | **red** | 40 | 3.0 | 2 |
| test_config_live_quests.again | **red** | 41 | 3.0 | 2 |
| test_config_live_quests.on_86ae5988 | **red** | 42 | 3.1 | 2 |
| test_config_live_wave10_culture_biomes_world | PASS | 45 | 3.0 | 2 |
| test_config_live_wave6_reach | PASS | 53 | 3.0 | 2 |
| test_config_live_wilds | PASS | 204 | 4.5 | 1 |
| test_country_fight | PASS | 260 | 4.7 | 1 |
| test_crime_notice | PASS | 39 | 3.0 | 3 |
| test_crown_kept | PASS | 89 | 3.1 | 2 |
| test_culture_halls | PASS | 135 | 3.1 | 2 |
| test_days_pass | PASS | 40 | 3.0 | 2 |
| test_db_barrow_traps | PASS | 136 | 3.5 | 2 |
| test_db_boss_bodies | PASS | 49 | 3.1 | 2 |
| test_db_by_the_door | PASS | 163 | 4.1 | 2 |
| test_db_purse | PASS | 48 | 3.0 | 1 |
| test_dead_in_quests | PASS | 111 | 3.1 | 1 |
| test_defeat_frame | PASS | 226 | 4.5 | 1 |
| test_delve_settings | PASS | 39 | 3.1 | 2 |
| test_dg_hold_e2e | PASS | 135 | 4.4 | 1 |
| test_dg_perils_beasts_e2e | **red** | 306 | 5.5 | 0 |
| test_dg_ways_siege_e2e | PASS | 281 | 4.7 | 2 |
| test_door_parking | PASS | 417 | 5.7 | 1 |
| test_drop_words | PASS | 131 | 4.0 | 2 |
| test_earth_ground | PASS | 45 | 3.1 | 2 |
| test_enlist_miss | PASS | 234 | 4.4 | 1 |
| test_errands | PASS | 50 | 3.0 | 2 |
| test_every_foe_hurts | PASS | 125 | 4.3 | 2 |
| test_every_place_page_hamlet | PASS | 252 | 7.5 | 1 |
| test_first_evening | PASS | 240 | 4.6 | 1 |
| test_first_evening_hall | PASS | 306 | 5.0 | 1 |
| test_first_ten_minutes_stress | PASS | 411 | 5.9 | 1 |
| test_fix_crime | PASS | 290 | 4.3 | 1 |
| test_four_slot_lockstep_soak | PASS | 42 | 3.1 | 2 |
| test_free_goal | PASS | 291 | 5.3 | 1 |
| test_guided_road_laws | PASS | 47 | 3.1 | 2 |
| test_hero_way | PASS | 134 | 3.0 | 2 |
| test_homes_enter | PASS | 182 | 4.3 | 2 |
| test_inn_awareness_eye | PASS | 63 | 5.2 | 1 |
| test_inn_collision_audit | PASS | 55 | 4.9 | 2 |
| test_inn_town | **red** | 153 | 5.3 | 1 |
| test_journey_experiences | PASS | 159 | 4.5 | 0 |
| test_keys_come_back_over_2 | PASS | 165 | 5.4 | 1 |
| test_keys_come_back_pairs_2 | PASS | 151 | 5.6 | 1 |
| test_kin_greets_5 | PASS | 338 | 4.5 | 2 |
| test_leaving_asks | PASS | 280 | 5.6 | 1 |
| test_life_sentence | PASS | 244 | 4.5 | 1 |
| test_life_stealth | PASS | 349 | 4.4 | 1 |
| test_line_climb | PASS | 92 | 3.2 | 2 |
| test_living_clock | PASS | 44 | 3.0 | 2 |
| test_m10_second_theme_gate | PASS | 67 | 3.0 | 2 |
| test_m12_structure_registry_planner_coverage | PASS | 36 | 3.0 | 2 |
| test_m_caravan_road | PASS | 46 | 3.0 | 2 |
| test_map_old_save | PASS | 186 | 4.8 | 1 |
| test_map_wide | PASS | 3 | 0.2 | 3 |
| test_merchant_shop | PASS | 159 | 4.4 | 1 |
| test_mix_desk | PASS | 42 | 3.0 | 1 |
| test_modkit_pack_e2e | PASS | 81 | 3.2 | 1 |
| test_n_away_markets | PASS | 43 | 3.0 | 2 |
| test_n_horse_unit | PASS | 40 | 3.0 | 2 |
| test_n_needs_unit | PASS | 39 | 3.0 | 2 |
| test_n_rv_plots_e2e | PASS | 508 | 4.8 | 1 |
| test_n_tavern_unit | PASS | 41 | 3.0 | 2 |
| test_n_weave_e2e | PASS | 298 | 5.9 | 1 |
| test_npc_kits | PASS | 39 | 3.0 | 2 |
| test_opening | PASS | 38 | 3.0 | 2 |
| test_own_story_dark | PASS | 359 | 4.9 | 1 |
| test_pack_preset_e2e | PASS | 169 | 4.8 | 1 |
| test_pad_layout_routes | PASS | 41 | 3.0 | 2 |
| test_pad_reach_all_screens | PASS | 115 | 3.1 | 2 |
| test_pad_reach_all_screens.again | PASS | 111 | 3.2 | 2 |
| test_pad_reach_all_screens.on_86ae5988 | PASS | 114 | 3.2 | 2 |
| test_place_word | PASS | 38 | 3.0 | 2 |
| test_pleas_live | PASS | 249 | 4.7 | 1 |
| test_plot_silent | PASS | 551 | 4.6 | 0 |
| test_production_slice_models | PASS | 43 | 3.1 | 2 |
| test_q6_lent_arms | PASS | 130 | 4.4 | 2 |
| test_quick_taps | PASS | 205 | 5.4 | 1 |
| test_realm_laws | PASS | 54 | 3.0 | 2 |
| test_release_readiness | PASS | 229 | 5.3 | 1 |
| test_review_empty_state_refresh | PASS | 37 | 3.1 | 1 |
| test_ride_to_barrow | PASS | 224 | 4.6 | 1 |
| test_road_life_model | PASS | 83 | 3.0 | 2 |
| test_saddle_pass | PASS | 84 | 3.2 | 1 |
| test_score_voice | PASS | 50 | 3.2 | 2 |
| test_screen_jargon_scrub | PASS | 48 | 3.0 | 2 |
| test_settlement_actors | PASS | 98 | 3.1 | 2 |
| test_settlement_start | PASS | 97 | 3.1 | 2 |
| test_shot_as_drawn | PASS | 277 | 4.7 | 1 |
| test_site_closed | PASS | 770 | 3.8 | 1 |
| test_site_presets | PASS | 266 | 4.2 | 1 |
| test_site_secrets | PASS | 108 | 3.0 | 2 |
| test_sk_bodies | PASS | 115 | 3.2 | 2 |
| test_sk_finesse_keys | **red** | 45 | 3.1 | 2 |
| test_sk_lore | PASS | 276 | 4.7 | 1 |
| test_sk_magic_foes | PASS | 322 | 4.9 | 1 |
| test_sk_magic_places | PASS | 190 | 4.8 | 1 |
| test_sk_magic_seat | **red** | 442 | 5.2 | 2 |
| test_sk_magic_seat.again | **red** | 495 | 5.1 | 1 |
| test_sk_magic_seat.old_rooms | PASS | 232 | 5.1 | 1 |
| test_sk_magic_seat.on_86ae5988 | PASS | 262 | 4.8 | 2 |
| test_sk_might_keys | PASS | 41 | 3.1 | 2 |
| test_sk_schools | PASS | 45 | 3.1 | 2 |
| test_sk_sheet_live | PASS | 323 | 4.8 | 2 |
| test_sk_traces_country | PASS | 260 | 5.0 | 1 |
| test_sk_trees_live | PASS | 157 | 4.7 | 1 |
| test_soak_shock | PASS | 49 | 3.1 | 2 |
| test_step_slopes | PASS | 319 | 3.2 | 2 |
| test_story_anchor_reach | PASS | 1007 | 4.7 | 1 |
| test_story_fight_fall | PASS | 39 | 3.0 | 2 |
| test_story_hours | PASS | 43 | 3.0 | 2 |
| test_story_play_past_2 | PASS | 582 | 4.9 | 1 |
| test_story_theme_words | PASS | 39 | 3.0 | 2 |
| test_take_over_lord | PASS | 197 | 4.2 | 2 |
| test_talk_face_hamlet | PASS | 154 | 4.3 | 1 |
| test_town_election_day | PASS | 209 | 4.8 | 1 |
| test_town_fair | PASS | 37 | 3.0 | 2 |
| test_town_home_visits | PASS | 45 | 3.1 | 2 |
| test_town_life_journey | **red** | 141 | 4.4 | 1 |
| test_town_life_journey.again | **red** | 184 | 4.6 | 1 |
| test_town_life_journey.on_86ae5988 | **red** | 134 | 4.4 | 1 |
| test_town_matter | PASS | 40 | 3.0 | 2 |
| test_town_own | PASS | 41 | 3.0 | 1 |
| test_town_sizes | PASS | 45 | 3.1 | 2 |
| test_trade_runs | PASS | 177 | 3.1 | 1 |
| test_ui_scale_limit | PASS | 62 | 3.1 | 2 |
| test_ui_skin | PASS | 41 | 3.0 | 2 |
| test_valley_matters | PASS | 175 | 4.5 | 1 |
| test_valley_memory_data | PASS | 56 | 3.1 | 1 |
| test_valley_mounts | PASS | 232 | 4.6 | 1 |
| test_valley_player_words | **red** | 121 | 4.2 | 2 |
| test_valley_player_words.again | **red** | 98 | 4.2 | 2 |
| test_valley_player_words.on_86ae5988 | **red** | 64 | 4.2 | 1 |
| test_valley_town_crisis | PASS | 70 | 3.0 | 2 |
| test_vault_key_as_told | PASS | 184 | 5.7 | 1 |
| test_vault_lodgers | PASS | 58 | 4.9 | 1 |
| test_villain_roll | PASS | 40 | 3.0 | 2 |
| test_voice_lines | PASS | 132 | 4.3 | 1 |
| test_w_court_live | **red** | 150 | 4.4 | 1 |
| test_w_court_live.old_rooms | PASS | 148 | 4.4 | 1 |
| test_w_court_live.on_86ae5988 | PASS | 138 | 4.4 | 1 |
| test_w_fix_forge_live | PASS | 248 | 4.3 | 2 |
| test_w_fix_ruler_live | PASS | 281 | 4.7 | 1 |
| test_w_haggle_live | PASS | 249 | 4.4 | 1 |
| test_w_ledger_chest | PASS | 153 | 4.5 | 1 |
| test_w_road_days_live | PASS | 174 | 4.6 | 1 |
| test_w_stall_row | PASS | 39 | 3.1 | 2 |
| test_w_table_live | PASS | 378 | 5.0 | 0 |
| test_war_is_named | PASS | 185 | 4.2 | 1 |
| test_war_people | PASS | 40 | 3.1 | 2 |
| test_war_places | PASS | 39 | 3.1 | 2 |
| test_war_preset_bound | **red** | 204 | 4.1 | 1 |
| test_war_preset_bound.on_86ae5988 | **red** | 216 | 4.4 | 0 |
| test_water_query_wired | PASS | 39 | 3.0 | 2 |
| test_waystone_stones | PASS | 113 | 4.3 | 1 |
| test_we_country_e2e | PASS | 197 | 4.9 | 1 |
| test_we_fire_weather | PASS | 95 | 3.3 | 2 |
| test_we_open_sky_journey | PASS | 251 | 5.3 | 1 |
| test_we_places | PASS | 174 | 3.3 | 1 |
| test_we_road_meet_e2e | PASS | 201 | 4.6 | 2 |
| test_we_sickness_journey | PASS | 268 | 4.7 | 1 |
| test_we_water_unit | PASS | 119 | 3.9 | 2 |
| test_weather_lands | PASS | 52 | 3.0 | 2 |
| test_wild_country_places | **red** | 690 | 5.1 | 1 |
| test_wild_country_places.again | PASS | 726 | 5.2 | 0 |
| test_wild_country_places.on_86ae5988 | **red** | 680 | 4.9 | 1 |
| test_wild_country_places.words_waited | PASS | 673 | 4.9 | 1 |
| test_wild_encounters_journey | PASS | 291 | 4.5 | 1 |
| test_wild_nests | PASS | 39 | 3.0 | 2 |
| test_wild_scenic_lands | PASS | 126 | 3.2 | 2 |
| test_works_unit | PASS | 41 | 3.1 | 2 |
| test_world_furnished_inn | PASS | 101 | 3.8 | 2 |
| test_world_key_receivers_below | **red** | 287 | 4.4 | 1 |
| test_world_key_receivers_below.again | **red** | 299 | 4.3 | 1 |
| test_world_key_receivers_below.lines_again | **red** | 278 | 4.3 | 1 |
| test_world_key_receivers_below.on_86ae5988 | **red** | 238 | 4.2 | 1 |
| test_world_living_economy | PASS | 46 | 3.1 | 2 |
| test_ws3_hamlet_talk_live | PASS | 157 | 4.3 | 1 |
| test_ws5b_market_price | PASS | 51 | 3.3 | 1 |
| test_ws7_economy | PASS | 134 | 4.3 | 1 |
| test_ws8b_barrow_save | PASS | 108 | 3.4 | 2 |

test_ai_round_three:
```
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21115, "mean": 3.678, "p50": 3.389, "p95": 6.218, "p99": 7.515, "max": 30.236 } with_build={ "n": 35, "mean": 12.643, "p50": 11.376, "p95": 19.922, "p99": 26.374, "max": 26.374 } residents={ "n": 21150, "mean": 1.672, "p50": 1.528, "p95": 2
```

test_ai_round_three.again:
```
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21116, "mean": 3.376, "p50": 3.314, "p95": 4.702, "p99": 6.327, "max": 23.608 } with_build={ "n": 34, "mean": 14.03, "p50": 12.785, "p95": 24.371, "p99": 38.35, "max": 38.35 } residents={ "n": 21150, "mean": 1.513, "p50": 1.458, "p95": 2.21
```

test_ai_round_three.on_86ae5988:
```
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21120, "mean": 3.559, "p50": 3.409, "p95": 5.437, "p99": 6.675, "max": 23.455 } with_build={ "n": 30, "mean": 12.482, "p50": 11.392, "p95": 19.556, "p99": 33.783, "max": 33.783 } residents={ "n": 21150, "mean": 1.504, "p50": 1.419, "p95": 2
```

test_bout_and_guard:
```
  [FAIL] [BT4] with a foe two metres behind him the Flagon's door is no less a door ()
SUMMARY: 40/41 PASS, 1 FAIL
```

test_bout_and_guard.again:
```
  [FAIL] [BT4] with a foe two metres behind him the Flagon's door is no less a door ()
SUMMARY: 40/41 PASS, 1 FAIL
```

test_config_live_quests:
```
CHECK FAIL quests.director_strength: off against normal changes the valley's quests over 14 days 2 quests, 0 nudges, 1 spawned: [["feud", "active", "simmer", 0, "", 3, false, 1038240, "missing_person@1041000", ""], ["lost_item", "active", "simmer", 0, "", 2
TEST config_live_quests FAIL (11 checks, 1 failed)
```

test_config_live_quests.again:
```
CHECK FAIL quests.director_strength: off against normal changes the valley's quests over 14 days 2 quests, 0 nudges, 1 spawned: [["feud", "active", "simmer", 0, "", 3, false, 1038240, "missing_person@1041000", ""], ["lost_item", "active", "simmer", 0, "", 2
TEST config_live_quests FAIL (11 checks, 1 failed)
```

test_config_live_quests.on_86ae5988:
```
CHECK FAIL quests.director_strength: off against normal changes the valley's quests over 14 days 2 quests, 0 nudges, 1 spawned: [["feud", "active", "simmer", 0, "", 3, false, 1038240, "missing_person@1041000", ""], ["lost_item", "active", "simmer", 0, "", 2
TEST config_live_quests FAIL (11 checks, 1 failed)
```

test_dg_perils_beasts_e2e:
```
  [FAIL] COST :: a raid's own frames stay under 4 ms, its last one under that and a minute of the realm (holds false, with the fault false) -- us at most: planned 2448, a body 34028, the answer 2742 (a bare minute 38), else 13184
```

test_inn_town:
```
CHECK FAIL IT2 no other town and no other lord [[], false, true, "New in town? Then you\'ve not been told what anything costs. Come here first. / Bloody hell, I\'ll save you asking. A chief who loses a fight isn\'t chief. It keeps them honest. / ...Seven. Always seven. / I\'m an innkeeper. / I\'m just ordinary. Painfully ordinary. / I get up earlier than I need to. That\'s how badly I want a cella
CHECK ok   IT7 0 SCRIPT ERROR []
TEST inn_town FAIL (8 checks, 1 failed)
```

test_pad_reach_all_screens:
```
SCRIPT ERROR: Trying to assign invalid previously freed instance.
```

test_pad_reach_all_screens.again:
```
SCRIPT ERROR: Trying to assign invalid previously freed instance.
```

test_pad_reach_all_screens.on_86ae5988:
```
SCRIPT ERROR: Trying to assign invalid previously freed instance.
```

test_sk_finesse_keys:
```
SCRIPT ERROR: Out of bounds get index '4' (on base: 'PackedFloat64Array')
SCRIPT ERROR: Out of bounds get index '4' (on base: 'PackedFloat64Array')
FAIL FINK6 Long Stride / Easy on Her / Far Whistle: each moves only its own number; a ridden gallop costs her less wind with 1b  [1a { "speed": 1.12, "drain": 1.0, "call": 2.0 } 1b { "speed": 1.0, "drain": 0.8, "call": 1.0 }; a second's gallop costs 0.00 (1a) vs 0.00 (1b)]
```

test_sk_magic_seat:
```
FAIL MS4 the town warns and charges slot 1, not slot 0  [[]; bounty 1: 0, 0: 0]
FAIL MS5 his book, his warning and his charge come back to him alone  [["Flame Fan", "Rot Dart", "Sanctity Palm"], warned false, bounty 0 of 0; slot 0 []]
```

test_sk_magic_seat.again:
```
FAIL MS4 the town warns and charges slot 1, not slot 0  [[]; bounty 1: 0, 0: 0]
FAIL MS5 his book, his warning and his charge come back to him alone  [["Flame Fan", "Rot Dart", "Sanctity Palm"], warned false, bounty 0 of 0; slot 0 []]
```

test_town_life_journey:
```
FAIL TJ5a the inn's first page has a row for a bed, shut by day with the reason  [[]]
SCRIPT ERROR: Invalid access to property or key 'choice_selected' on a base object of type 'Nil'.
```

test_town_life_journey.again:
```
FAIL TJ5a the inn's first page has a row for a bed, shut by day with the reason  [[]]
SCRIPT ERROR: Invalid access to property or key 'choice_selected' on a base object of type 'Nil'.
```

test_town_life_journey.on_86ae5988:
```
FAIL TJ5a the inn's first page has a row for a bed, shut by day with the reason  [[]]
SCRIPT ERROR: Invalid access to property or key 'choice_selected' on a base object of type 'Nil'.
```

test_valley_player_words:
```
  [FAIL] W1 5 toast literals in the valley's scripts read as player words []
SUMMARY: 4/5 PASS, 1 FAIL
```

test_valley_player_words.again:
```
  [FAIL] W1 5 toast literals in the valley's scripts read as player words []
SUMMARY: 4/5 PASS, 1 FAIL
```

test_valley_player_words.on_86ae5988:
```
  [FAIL] W1 4 toast literals in the valley's scripts read as player words []
SUMMARY: 4/5 PASS, 1 FAIL
```

test_w_court_live:
```
  [FAIL] [C3] the accused's people are told and think the worse of the judge (the done card says so) -- : 0
  [FAIL] [C6] the stocks empty when the sentence has run -- after -1 nights
  [FAIL] [C5] after cases_per_week verdicts the bench is closed for the week -- heard 2, , ["leave"]
```

test_war_preset_bound:
```
FAIL [BOUND] the card says before the start that no war can be declared  (A Great Crown / The Holy See of Rosilias, under Wynn of Elamund / 6 towns, 1,675 people, 1,194 in the treasury. / Your strongest neighbour, the Chiefdom of Evaford, can call out 120 men to your 120. A war between you could go either way.)
```

test_war_preset_bound.on_86ae5988:
```
FAIL [BOUND] the card says before the start that no war can be declared  (A Great Crown / The Holy See of Rosilias, under Wynn of Elamund / 6 towns, 1,675 people, 1,194 in the treasury. / Your strongest neighbour, the Chiefdom of Evaford, can call out 120 men to your 120. A war between you could go either way.)
```

test_wild_country_places:
```
FAIL WC5 the farmstead: its prompt, its card, a button changes something  [{ "prompt": "", "target": "places:wc:farmstead:474_180", "card": "card:The farmstead", "pressed": "help(ok) ", "changed": ["purse 130 -> 135"], "text": "Hard, honest work. You are paid 5 copper and offered a seat by the fire.", "dist": 8.2, "at": "(476.0, 27.0, 172.0)", "id": "wc:farmstead:474_180" }]
FAIL WC6 a nature set piece (cairn): prompt, E, card, a button changes something  [{ "prompt": "", "target": "places:nat:cairn:419835", "card": "card:The cairn", "pressed": "add(ok) ", "changed": ["boons {  } -> { \"careful_step\": 1996 }"], "text": "Your stone sits well. Whoever comes after you in the snow will count one more. (Careful step: mud and snow hold you half as much.)", "kind": "cairn",
PASS WC7 no SCRIPT ERROR on the walk; walked by keys (no teleport); never fell through the world  [errors 0 [] | how { "keys": 80, "step": 4, "tp": 0, "code": 0 } | FallNet respawns 0]
```

test_wild_country_places.on_86ae5988:
```
FAIL WC6 a nature set piece (cairn): prompt, E, card, a button changes something  [{ "prompt": "", "target": "places:nat:cairn:419835", "card": "card:The cairn", "pressed": "add(ok) ", "changed": ["boons {  } -> { \"careful_step\": 1996 }"], "text": "Your stone sits well. Whoever comes after you in the snow will count one more. (Careful step: mud and snow hold you half as much.)", "kind": "cairn",
PASS WC7 no SCRIPT ERROR on the walk; walked by keys (no teleport); never fell through the world  [errors 0 [] | how { "keys": 80, "step": 3, "tp": 0, "code": 0 } | FallNet respawns 0]
```

test_world_key_receivers_below:
```
  FAIL: KR3 every other action does something of its own; unseen, with a reason: lock_on_switch_left, lock_on_switch_right, dig_tool, call_horse, steal, rest_wait, companion_order, warband_follow, warband_hold, warband_charge, warband_fall_back (dig_tool, rest_wait)
```

test_world_key_receivers_below.again:
```
  FAIL: KR3 every other action does something of its own; unseen, with a reason: lock_on_switch_left, lock_on_switch_right, dig_tool, call_horse, steal, rest_wait, companion_order, warband_follow, warband_hold, warband_charge, warband_fall_back (dig_tool, rest_wait)
```

test_world_key_receivers_below.lines_again:
```
  FAIL: KR3 every other action does something of its own; unseen, with a reason: lock_on_switch_left, lock_on_switch_right, dig_tool, call_horse, steal, companion_order, warband_follow, warband_hold, warband_charge, warband_fall_back (dig_tool)
```

test_world_key_receivers_below.on_86ae5988:
```
  FAIL: KR3 every other action does something of its own; unseen, with a reason: lock_on_switch_left, lock_on_switch_right, dig_tool, call_horse, steal, companion_order, warband_follow, warband_hold, warband_charge, warband_fall_back (dig_tool)
```
