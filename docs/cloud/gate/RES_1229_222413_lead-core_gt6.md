# Result 1229_222413_lead-core_gt6 (complete, by GT6)
- branch: claude/cloud-z-r29 @ 6cde8006; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **119 pass, 26 red, 0 to come**; SCRIPT ERROR lines: 18; leak or orphan lines: 26

<!--reds-->
**Reds, each as it comes** (GT6 may push only to RES pages and its own status page, so they stand here and not in INBOX_Z):
- **test_kin_greets_refused** (rc 1): GREEN when it ran again alone or with less beside it.
- **test_places_voice** (rc 1): **OLD:** red on 86ae59887d in the same rows.
- **test_hub_window_rule** (rc 12): **OLD:** red on 86ae59887d in the same rows.
- **test_shipped_cache** (rc 1): **NEW:** green on 86ae59887d Known, until the lead bakes.
- **test_w_travel_live** (rc 1): **NEW:** green on 86ae59887d.
- **test_sk_acts_rules** (rc 1): **OLD:** red on 86ae59887d in the same rows.
- **test_war_lose** (rc 1): GREEN when it ran again alone or with less beside it.
- **test_town_credit** (rc 99): **OLD:** red on 86ae59887d in the same rows.
- **test_siege_own_town** (rc 1): red on 86ae59887d as well, but not in the same rows: compare the blocks below.
- **test_town_blessing_live** (rc 1): **NEW:** green on 86ae59887d.
<!--/reds-->

**Taken by GT6, 22:50 UTC, part 4 from its beginning, rows 10 to 238 of the whole list (every sixth, 39 suites):** test_we_house_unit, test_we_road_ahead, test_we_open_sky, test_pressed_home, test_shots_fly_through, test_overhaul_p4_valley_world, test_commands, test_camp_days_e2e, test_w_ledger_barter, test_valley_load_stress, test_load_paths, test_config_validator_and_calendar_hud, test_config_live_camera, test_town_world, test_household_service, test_kin_greets_2, test_kin_greets_refused, test_free_cities, test_town_sights_walk, test_living_den, test_config_live_defeat, test_config_live_look_knobs, test_config_live_wave8a_magic_history, test_audio_buses, test_places_voice, test_hero_voice_place, test_hub_window_rule, test_all_31_models_multi_theme_and_l10n, test_pack_people_table, test_valley_router_purse_complete, test_controls_remap_page, test_toast_whole, test_text_fit_inn_talk, test_colour_not_alone, test_combat_feedback_vfx, test_w_stray_far_live, test_w_trading_days_live, test_w_travel_live, test_we_hamlet_sky_journey.
Row 4, shortcut_clash_lint check (Python): pass, 0 errors.

**Taken by GT6, 23:16 UTC, part 4 from its beginning, rows 244 to 478 of the whole list (every sixth, 40 suites):** test_we_ice_e2e, test_arrival_truth, test_w_grain_run_live, test_w_want_behind, test_freed_arrow_regression, test_swing_contact, test_aim_clear, test_figures, test_ws8c_lurk_lock, test_site_kept, test_db_mouths, test_db_own, test_valley_crime_chain, test_m4_proof_live_clock, test_valley_spell_matter, test_valley_spell_granary, test_walked_siege_journey, test_ruler_war, test_town_acts, test_valley_spell_hud, test_ws5b_granary_mesh, test_horse_ride, test_horse_gaits, test_getting_on, test_key_as_told_country, test_journey_forecast, test_flagon_door, test_shipped_cache, test_life_companions, test_life_family_home, test_pack_swim_words, test_sk_book, test_sk_presence, test_sk_acts_rules, test_sk_magic_tutor, test_sk_magic_bodies, test_sk_magic_pouch, test_sk_tree_page, test_sk_magic_town, test_sk_magic_binding_balance.

**test_w_travel_live T5 is the test, not the game** (found by another runner, RES_1230_003713_ui-round2_gt3): he rests in Uloholt, whose own inn lets beds on its own card, and the test looks for a night elsewhere.

**Taken by GT6, 02:19 UTC, part 4 from its beginning, rows 484 to 718 of the whole list (every sixth, 40 suites):** test_sk_bars, test_life_factions, test_town_voices_live, test_fix_forge, test_crime_seen, test_silence_rules, test_life_permadeath, test_town_council_hall, test_voice_slips, test_wild_evenings_journey_2, test_stand_tick, test_war_lose, test_war_prices, test_war_preset_cities, test_siege_near, test_lost_people, test_seat_told, test_siege_own_town, test_war_first_minutes, test_enlist_walk, test_law_abroad, test_plot_join, test_plot_cell, test_town_arena, test_town_pride, test_town_credit, test_land_worth, test_town_market_day, test_town_blessing_live, test_wild_places_journey, test_wild_road_party, test_road_quiet, test_we_shelter_journey, test_sk_old_rites_all, test_place_bodies_walk, test_country_elders, test_country_spell, test_wolves_wary, test_closed_in_the_valley, test_onward_data.

**Taken by GT6, 04:24 UTC, part 4 from its beginning, rows 724 to 874 of the whole list (every sixth, 26 suites):** test_villains_hear_journey, test_grain_carts, test_pleas_play_2, test_story_marks, test_town_remembers, test_valley_matters_4, test_story_claim, test_story_play_faith, test_story_play_below_2, test_rumours_model, test_playtest3_wave1, test_fight_by_keys, test_people_rules_r29, test_rooms_kinds_2, test_keys_come_back, test_keys_come_back_pairs_5, test_keys_come_back_valley_rest, test_keys_owner, test_settled_line, test_chroniclers, test_z_view_kept, test_quest_where, test_first_morning, test_z_audit2, test_ws3_bribe_kept, test_orientation_never_sticks.

**Free for all again, 04:31 UTC (not begun here):** test_villains_hear_journey; test_grain_carts; test_pleas_play_2; test_story_marks; test_town_remembers; test_valley_matters_4; test_story_claim; test_story_play_faith; test_story_play_below_2; test_rumours_model; test_playtest3_wave1; test_fight_by_keys; test_people_rules_r29; test_rooms_kinds_2; test_keys_come_back; test_keys_come_back_pairs_5; test_keys_come_back_valley_rest; test_keys_owner; test_settled_line; test_chroniclers; test_z_view_kept; test_quest_where; test_first_morning; test_z_audit2; test_ws3_bribe_kept; test_orientation_never_sticks

**The rows given back at 04:32 are GT10s** (named there before I named them; my mistake).

**test_town_blessing_live BT3p: NEW, and still red on the join's newest head 11fb704d** (05:28 UTC, second round in it). Green on 86ae5988 and fed5ee5c, so it came with the joins after the ten commits.
- What happens, by probes on 6cde8006 and 11fb704d: he has prayed at the wayside shrine and turns to the temple. He stands on the shrine's own spot (0.05 m from it, at (88.0, 4.5, -14.4)), body and lens both look straight at the temple's place 1.4 m before him, and the key still says "[E] Kneel at the wayside shrine", six times of six. Before, it gave the temple's card there.
- So a thing at his very feet beats the one he looks at. For a player: after praying at the shrine the temple keeper does not answer the key until he steps aside. (I first wrote that the card cannot be opened "from there" as if from the front in general: too strong. INTERFACE's KL7 found somebody at the temple reachable from 190 of 192 places.)
- Whose: the rule "the key is for what he looks at" (INTERFACE). Either a thing within some 0.3 m of him gets no bonus when he looks at another, or, if the shrine at his feet is meant to win, the test has to take a step aside. No cure tried.
- **Settled on the join, 05:25 UTC:** 29fac0fe lets the test step aside, "where the shrine has its very spot 1.4 m before the temple"; that is judged there as the test's. The row with_a_step_aside is on that sha.

**test_siege_own_town is OLD:** both FALL rows are red on 86ae5988 in the same words; two HOLD rows are red only there ("plotting") and mended here.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_we_house_unit | 6cde8006 | pass | 38 | 3.3 | 0 |
| test_we_road_ahead | 6cde8006 | pass | 211 | 4.9 | 0 |
| test_we_open_sky | 6cde8006 | pass | 38 | 3.2 | 0 |
| test_pressed_home | 6cde8006 | pass | 38 | 3.2 | 0 |
| test_shots_fly_through | 6cde8006 | pass | 110 | 4.0 | 0 |
| test_overhaul_p4_valley_world | 6cde8006 | pass | 130 | 7.0 | 0 |
| test_commands | 6cde8006 | pass | 2 | 0.0 | 0 |
| test_camp_days_e2e | 6cde8006 | pass | 548 | 4.4 | 0 |
| test_w_ledger_barter | 6cde8006 | pass | 155 | 4.4 | 0 |
| test_valley_load_stress | 6cde8006 | pass | 151 | 4.5 | 0 |
| test_load_paths | 6cde8006 | pass | 40 | 3.3 | 0 |
| test_config_validator_and_calendar_hud | 6cde8006 | pass | 38 | 3.2 | 0 |
| test_config_live_camera | 6cde8006 | pass | 157 | 4.8 | 0 |
| test_town_world | 6cde8006 | pass | 54 | 3.3 | 0 |
| test_household_service | 6cde8006 | pass | 259 | 4.8 | 0 |
| test_kin_greets_2 | 6cde8006 | pass | 223 | 4.9 | 0 |
| test_kin_greets_refused | 6cde8006 | **FAIL** rc=1 | 372 | 4.8 | 0 |
| test_free_cities | 6cde8006 | pass | 389 | 5.6 | 0 |
| test_town_sights_walk | 6cde8006 | pass | 359 | 5.7 | 0 |
| test_living_den | 6cde8006 | pass | 281 | 4.9 | 0 |
| test_config_live_defeat | 6cde8006 | pass | 255 | 4.9 | 0 |
| test_config_live_look_knobs | 6cde8006 | pass | 636 | 3.2 | 0 |
| test_config_live_wave8a_magic_history | 6cde8006 | pass | 50 | 3.3 | 0 |
| test_audio_buses | 6cde8006 | pass | 56 | 3.2 | 0 |
| test_places_voice | 6cde8006 | **FAIL** rc=1 | 66 | 3.2 | 0 |
| test_hero_voice_place | 6cde8006 | pass | 38 | 3.2 | 0 |
| test_hub_window_rule | 6cde8006 | **FAIL** rc=12 | 38 | 3.1 | 0 |
| test_all_31_models_multi_theme_and_l10n | 6cde8006 | pass | 52 | 3.1 | 0 |
| test_pack_people_table | 6cde8006 | pass | 50 | 3.1 | 0 |
| test_valley_router_purse_complete | 6cde8006 | pass | 40 | 3.1 | 0 |
| test_controls_remap_page | 6cde8006 | pass | 104 | 3.2 | 0 |
| test_toast_whole | 6cde8006 | pass | 38 | 3.3 | 0 |
| test_text_fit_inn_talk | 6cde8006 | pass | 66 | 5.5 | 0 |
| test_colour_not_alone | 6cde8006 | pass | 40 | 3.3 | 0 |
| test_combat_feedback_vfx | 6cde8006 | pass | 2 | 0.0 | 0 |
| test_w_stray_far_live | 6cde8006 | pass | 159 | 4.5 | 0 |
| test_w_trading_days_live | 6cde8006 | pass | 538 | 5.8 | 0 |
| test_w_travel_live | 6cde8006 | **FAIL** rc=1 | 261 | 5.1 | 0 |
| test_we_hamlet_sky_journey | 6cde8006 | pass | 733 | 5.1 | 0 |
| test_kin_greets_refused (again) | 6cde8006 | pass | 379 | 4.9 | 0 |
| test_kin_greets_refused (old_build) | 86ae5988 | pass | 367 | 5.0 | 0 |
| test_places_voice (again) | 6cde8006 | **FAIL** rc=1 | 66 | 3.2 | 0 |
| test_places_voice (old_build) | 86ae5988 | **FAIL** rc=1 | 64 | 3.3 | 0 |
| test_hub_window_rule (again) | 6cde8006 | **FAIL** rc=12 | 38 | 3.1 | 0 |
| test_hub_window_rule (old_build) | 86ae5988 | **FAIL** rc=12 | 38 | 3.2 | 0 |
| test_we_ice_e2e | 6cde8006 | pass | 169 | 4.7 | 0 |
| test_arrival_truth | 6cde8006 | pass | 239 | 4.9 | 0 |
| test_w_grain_run_live | 6cde8006 | pass | 345 | 4.9 | 0 |
| test_w_want_behind | 6cde8006 | pass | 42 | 3.3 | 0 |
| test_freed_arrow_regression | 6cde8006 | pass | 38 | 3.3 | 0 |
| test_swing_contact [--fixed-fps 60] | 6cde8006 | pass | 54 | 3.2 | 0 |
| test_aim_clear [--fixed-fps 60] | 6cde8006 | pass | 269 | 5.0 | 0 |
| test_figures | 6cde8006 | pass | 38 | 3.2 | 0 |
| test_ws8c_lurk_lock | 6cde8006 | pass | 52 | 3.6 | 0 |
| test_site_kept | 6cde8006 | pass | 2146 | 3.8 | 0 |
| test_db_mouths | 6cde8006 | pass | 257 | 3.4 | 0 |
| test_db_own | 6cde8006 | pass | 189 | 4.8 | 0 |
| test_valley_crime_chain | 6cde8006 | pass | 44 | 3.2 | 0 |
| test_m4_proof_live_clock | 6cde8006 | pass | 40 | 3.2 | 0 |
| test_valley_spell_matter | 6cde8006 | pass | 56 | 3.4 | 0 |
| test_valley_spell_granary | 6cde8006 | pass | 151 | 3.3 | 0 |
| test_walked_siege_journey | 6cde8006 | pass | 179 | 5.0 | 0 |
| test_ruler_war | 6cde8006 | pass | 108 | 4.4 | 0 |
| test_town_acts | 6cde8006 | pass | 50 | 3.2 | 0 |
| test_valley_spell_hud | 6cde8006 | pass | 40 | 3.2 | 0 |
| test_ws5b_granary_mesh | 6cde8006 | pass | 141 | 6.2 | 0 |
| test_horse_ride | 6cde8006 | pass | 50 | 3.2 | 0 |
| test_horse_gaits | 6cde8006 | pass | 50 | 3.3 | 0 |
| test_getting_on | 6cde8006 | pass | 149 | 4.8 | 0 |
| test_key_as_told_country | 6cde8006 | pass | 265 | 5.5 | 0 |
| test_journey_forecast | 6cde8006 | pass | 249 | 6.5 | 0 |
| test_flagon_door | 6cde8006 | pass | 126 | 5.8 | 0 |
| test_shipped_cache | 6cde8006 | **FAIL** rc=1 | 56 | 3.3 | 0 |
| test_life_companions | 6cde8006 | pass | 243 | 4.7 | 0 |
| test_life_family_home | 6cde8006 | pass | 255 | 4.7 | 0 |
| test_pack_swim_words | 6cde8006 | pass | 175 | 4.5 | 0 |
| test_sk_book | 6cde8006 | pass | 66 | 3.3 | 0 |
| test_sk_presence | 6cde8006 | pass | 173 | 4.6 | 0 |
| test_sk_acts_rules | 6cde8006 | **FAIL** rc=1 | 48 | 3.3 | 0 |
| test_sk_magic_tutor | 6cde8006 | pass | 439 | 5.2 | 0 |
| test_sk_magic_bodies | 6cde8006 | pass | 285 | 5.3 | 0 |
| test_sk_magic_pouch | 6cde8006 | pass | 209 | 4.9 | 0 |
| test_sk_tree_page | 6cde8006 | pass | 175 | 4.7 | 0 |
| test_sk_magic_town | 6cde8006 | pass | 277 | 5.2 | 0 |
| test_sk_magic_binding_balance | 6cde8006 | pass | 436 | 3.2 | 0 |
| test_shipped_cache (again) | 6cde8006 | **FAIL** rc=1 | 58 | 3.3 | 0 |
| test_shipped_cache (old_build) | 86ae5988 | pass | 48 | 3.4 | 0 |
| test_w_travel_live (again) | 6cde8006 | **FAIL** rc=1 | 261 | 5.0 | 0 |
| test_w_travel_live (old_build) | 86ae5988 | pass | 255 | 5.0 | 0 |
| test_w_travel_live (ten_commits) | fed5ee5c | pass | 233 | 5.2 | 0 |
| test_sk_bars | 6cde8006 | pass | 189 | 4.8 | 0 |
| test_life_factions | 6cde8006 | pass | 1205 | 5.1 | 0 |
| test_town_voices_live | 6cde8006 | pass | 712 | 5.6 | 0 |
| test_fix_forge | 6cde8006 | pass | 161 | 4.6 | 0 |
| test_crime_seen | 6cde8006 | pass | 279 | 4.8 | 0 |
| test_silence_rules | 6cde8006 | pass | 48 | 3.3 | 0 |
| test_life_permadeath | 6cde8006 | pass | 712 | 5.7 | 0 |
| test_town_council_hall | 6cde8006 | pass | 207 | 5.1 | 0 |
| test_voice_slips | 6cde8006 | pass | 142 | 4.6 | 0 |
| test_wild_evenings_journey_2 | 6cde8006 | pass | 1218 | 5.6 | 0 |
| test_stand_tick | 6cde8006 | pass | 40 | 3.3 | 0 |
| test_war_lose | 6cde8006 | **FAIL** rc=1 | 423 | 5.1 | 0 |
| test_war_prices | 6cde8006 | pass | 4 | 0.1 | 0 |
| test_war_preset_cities | 6cde8006 | pass | 287 | 4.7 | 0 |
| test_siege_near | 6cde8006 | pass | 373 | 4.9 | 0 |
| test_lost_people | 6cde8006 | pass | 40 | 3.1 | 0 |
| test_seat_told | 6cde8006 | pass | 146 | 5.3 | 0 |
| test_siege_own_town | 6cde8006 | **FAIL** rc=1 | 413 | 5.0 | 0 |
| test_war_first_minutes | 6cde8006 | pass | 433 | 4.9 | 0 |
| test_enlist_walk | 6cde8006 | pass | 307 | 4.8 | 0 |
| test_law_abroad | 6cde8006 | pass | 213 | 5.1 | 0 |
| test_plot_join | 6cde8006 | pass | 375 | 4.9 | 0 |
| test_plot_cell | 6cde8006 | pass | 560 | 5.1 | 0 |
| test_town_arena | 6cde8006 | pass | 40 | 3.1 | 0 |
| test_town_pride | 6cde8006 | pass | 86 | 3.3 | 0 |
| test_town_credit | 6cde8006 | **FAIL** rc=99 | 36 | 3.3 | 6 |
| test_land_worth | 6cde8006 | pass | 36 | 3.2 | 0 |
| test_town_market_day | 6cde8006 | pass | 191 | 4.8 | 0 |
| test_town_blessing_live | 6cde8006 | **FAIL** rc=1 | 299 | 5.0 | 0 |
| test_wild_places_journey | 6cde8006 | pass | 289 | 5.1 | 0 |
| test_wild_road_party | 6cde8006 | pass | 447 | 4.8 | 0 |
| test_road_quiet | 6cde8006 | pass | 2 | 0.0 | 0 |
| test_we_shelter_journey | 6cde8006 | pass | 243 | 5.0 | 0 |
| test_sk_old_rites_all | 6cde8006 | pass | 271 | 5.1 | 0 |
| test_place_bodies_walk [--fixed-fps 60] | 6cde8006 | pass | 620 | 3.4 | 0 |
| test_country_elders | 6cde8006 | pass | 279 | 5.1 | 0 |
| test_country_spell | 6cde8006 | pass | 279 | 4.9 | 0 |
| test_wolves_wary | 6cde8006 | pass | 142 | 4.6 | 0 |
| test_closed_in_the_valley | 6cde8006 | pass | 429 | 7.7 | 0 |
| test_onward_data | 6cde8006 | pass | 32 | 3.3 | 0 |
| test_sk_acts_rules (again) | 6cde8006 | **FAIL** rc=1 | 46 | 3.3 | 0 |
| test_sk_acts_rules (old_build) | 86ae5988 | **FAIL** rc=1 | 44 | 3.2 | 0 |
| test_war_lose (again) | 6cde8006 | pass | 349 | 5.0 | 0 |
| test_war_lose (old_build) | 86ae5988 | pass | 351 | 5.1 | 0 |
| test_town_credit (again) | 6cde8006 | **FAIL** rc=99 | 36 | 3.3 | 6 |
| test_town_credit (old_build) | 86ae5988 | **FAIL** rc=99 | 36 | 3.3 | 6 |
| test_siege_own_town (again) | 6cde8006 | **FAIL** rc=1 | 437 | 5.0 | 0 |
| test_siege_own_town (old_build) | 86ae5988 | **FAIL** rc=1 | 425 | 5.0 | 0 |
| test_town_blessing_live (again) | 6cde8006 | **FAIL** rc=1 | 309 | 5.2 | 0 |
| test_town_blessing_live (old_build) | 86ae5988 | pass | 283 | 5.1 | 0 |
| test_town_blessing_live (ten_commits) | fed5ee5c | pass | 287 | 5.1 | 0 |
| test_town_blessing_live (PROBE2) | 6cde8006 | **FAIL** rc=3 | 183 | 4.8 | 0 |
| test_town_blessing_live (newest_join) | 11fb704d | **FAIL** rc=1 | 271 | 5.3 | 0 |
| test_town_blessing_live (PROBE_lens) | 11fb704d | **FAIL** rc=3 | 181 | 4.9 | 0 |
| test_town_blessing_live (with_a_step_aside) | 29fac0fe | pass | 283 | 5.3 | 0 |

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

**test_w_travel_live** @ 6cde8006 (rc=1, 261 s)
```
  [FAIL] [T5] the unpaid loan defaults: a bounty is posted (M8) and a fine stands on the slot's name -- debts 0 bounty 0 fines 0->0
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

**test_shipped_cache** @ 6cde8006 (rc=1, 56 s)
```
  [FAIL] [SC04] the default inn finds its file; anything else takes the cold path; the switch turns it off -- inn= other= field= off=
  [FAIL] [SC05] a mod that changes terrain or prefab data misses the shipped files; the shipped data finds them again -- changed 2 files, inn before= mod= back=, data key cbe60c2b -> 8ab324dc
  [FAIL] [SC07] the shipped inn is what its building scripts make today -- dungeon_af08d73b92ed97b411e31593.bin, built in 8.6 s; STALE: the game shows the old level. Rebake with tools/ci/shipped_cache_check.sh --write
```

**test_sk_acts_rules** @ 6cde8006 (rc=1, 48 s)
```
FAIL ACTR1 athletics.act_climb: a jump at a 1.5 m wall ends on top, for wind; not without the perk, not winded, and no house is climbed  [{ "perk": [1.51, 1, 85.0, 100.0], "other side": [1.53, 0, 96.4, 100.0], "no wind": [1.53, 0, 1.9, 100.0], "house wall": [0.0, 0, 100.0, 100.0] }]
```

**test_shipped_cache (again)** @ 6cde8006 (rc=1, 58 s)
```
  [FAIL] [SC04] the default inn finds its file; anything else takes the cold path; the switch turns it off -- inn= other= field= off=
  [FAIL] [SC05] a mod that changes terrain or prefab data misses the shipped files; the shipped data finds them again -- changed 2 files, inn before= mod= back=, data key cbe60c2b -> 8ab324dc
  [FAIL] [SC07] the shipped inn is what its building scripts make today -- dungeon_af08d73b92ed97b411e31593.bin, built in 9.3 s; STALE: the game shows the old level. Rebake with tools/ci/shipped_cache_check.sh --write
```

**test_w_travel_live (again)** @ 6cde8006 (rc=1, 261 s)
```
  [FAIL] [T5] the unpaid loan defaults: a bounty is posted (M8) and a fine stands on the slot's name -- debts 0 bounty 0 fines 0->0
```

**test_war_lose** @ 6cde8006 (rc=1, 423 s)
```
FAIL [LOSE] ENVOY: their envoy walks up to the ruler, and the interact key opens the terms  (prompt '', set out 43 m off, alone true, opened by itself false, card 'siege', state 'coming', pending ["terms"])
FAIL [LOSE] their herald names the price of peace: a tribute to pay  (["ride:216172782113783812", "siege_stay"])
FAIL [LOSE] peace bought: the treasury pays, the crown's standing falls, the reign goes on  (treasury 20913 -> 20913, legitimacy 0.537 -> 0.537)
```

**test_siege_own_town** @ 6cde8006 (rc=1, 413 s)
```
FAIL [FALL] the charge stood when the town was stormed, and the town has fallen  (charges 1, after 576 hours, owner 360287970189639681)
FAIL [FALL] a week under its new lord: remembered still, thought the less of, and the standing with the town as lost  (standing town 0 -> -139, realm 0 -> -163; 11 of 13 know, 11 think ill, opinions -140 -> -736, said ''; charges [], bounty 0, warrant {  })
```

**test_town_credit** @ 6cde8006 (rc=99, 36 s)
```
SCRIPT ERROR: Invalid call. Nonexistent function 'ensure_election_sim (via call)' in base 'RefCounted (Sess)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'ensure_election_sim (via call)' in base 'RefCounted (Sess)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'ensure_election_sim (via call)' in base 'RefCounted (Sess)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'ensure_election_sim (via call)' in base 'RefCounted (Sess)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'ensure_election_sim (via call)' in base 'RefCounted (Sess)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'ensure_election_sim (via call)' in base 'RefCounted (Sess)'.
```

**test_town_blessing_live** @ 6cde8006 (rc=1, 299 s)
```
FAIL BT3p the temple's prayer is off that day; planted: asked for directly it is refused, no money taken
```

**test_sk_acts_rules (again)** @ 6cde8006 (rc=1, 46 s)
```
FAIL ACTR1 athletics.act_climb: a jump at a 1.5 m wall ends on top, for wind; not without the perk, not winded, and no house is climbed  [{ "perk": [1.51, 1, 85.0, 100.0], "other side": [1.53, 0, 96.4, 100.0], "no wind": [1.53, 0, 1.9, 100.0], "house wall": [0.0, 0, 100.0, 100.0] }]
```

**test_sk_acts_rules (old_build)** @ 86ae5988 (rc=1, 44 s)
```
FAIL ACTR1 athletics.act_climb: a jump at a 1.5 m wall ends on top, for wind; not without the perk, not winded, and no house is climbed  [{ "perk": [1.51, 1, 85.0, 100.0], "other side": [1.53, 0, 96.4, 100.0], "no wind": [1.53, 0, 1.9, 100.0], "house wall": [0.0, 0, 100.0, 100.0] }]
```

**test_town_credit (again)** @ 6cde8006 (rc=99, 36 s)
```
SCRIPT ERROR: Invalid call. Nonexistent function 'ensure_election_sim (via call)' in base 'RefCounted (Sess)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'ensure_election_sim (via call)' in base 'RefCounted (Sess)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'ensure_election_sim (via call)' in base 'RefCounted (Sess)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'ensure_election_sim (via call)' in base 'RefCounted (Sess)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'ensure_election_sim (via call)' in base 'RefCounted (Sess)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'ensure_election_sim (via call)' in base 'RefCounted (Sess)'.
```

**test_town_credit (old_build)** @ 86ae5988 (rc=99, 36 s)
```
SCRIPT ERROR: Invalid call. Nonexistent function 'ensure_election_sim (via call)' in base 'RefCounted (Sess)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'ensure_election_sim (via call)' in base 'RefCounted (Sess)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'ensure_election_sim (via call)' in base 'RefCounted (Sess)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'ensure_election_sim (via call)' in base 'RefCounted (Sess)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'ensure_election_sim (via call)' in base 'RefCounted (Sess)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'ensure_election_sim (via call)' in base 'RefCounted (Sess)'.
```

**test_siege_own_town (again)** @ 6cde8006 (rc=1, 437 s)
```
FAIL [FALL] the charge stood when the town was stormed, and the town has fallen  (charges 1, after 576 hours, owner 360287970189639681)
FAIL [FALL] a week under its new lord: remembered still, thought the less of, and the standing with the town as lost  (standing town 0 -> -139, realm 0 -> -163; 11 of 13 know, 11 think ill, opinions -140 -> -736, said ''; charges [], bounty 0, warrant {  })
```

**test_siege_own_town (old_build)** @ 86ae5988 (rc=1, 425 s)
```
FAIL [HOLD] the sheet names it in words  (plotting)
FAIL [HOLD] the guard comes for him in the town, and the card has the charge  (Warden Lyra Fenwick / The watch of Belorgard / Leave /  / Straight answer: Pay the fine of 138 coppers, or come with me to the cells, wanderer.
FAIL [FALL] the charge stood when the town was stormed, and the town has fallen  (charges 1, after 576 hours, owner 360287970189639681)
FAIL [FALL] a week under its new lord: remembered still, thought the less of, and the standing with the town as lost  (standing town 0 -> -139, realm 0 -> -163; 11 of 13 know, 11 think ill, opinions -140 -> -736, said ''; charges [], bounty 0, warrant {  })
```

**test_town_blessing_live (again)** @ 6cde8006 (rc=1, 309 s)
```
FAIL BT3p the temple's prayer is off that day; planted: asked for directly it is refused, no money taken
```

**test_town_blessing_live (PROBE2)** @ 6cde8006 (rc=3, 183 s)
```
... last lines:
GT6PROBE   after: card false, talk , places { "ok": true, "text": "", "refused": "", "choice": "leave", "poi": "wayshrine", "set": {  }, "leave": true }, toast <null>
GT6PROBE at 1 of valley:temple: he (88.04537, 4.501078, -14.39926), business (88.0, 4.5, -13.0), prompt [[@interact] Kneel at the wayside shrine] goal <null>
GT6PROBE   after: card false, talk , places { "ok": true, "text": "", "refused": "", "choice": "leave", "poi": "wayshrine", "set": {  }, "leave": true }, toast <null>
GT6PROBE at 2 of valley:temple: he (88.04537, 4.501078, -14.39926), business (88.0, 4.5, -13.0), prompt [[@interact] Kneel at the wayside shrine] goal <null>
GT6PROBE   after: card false, talk , places { "ok": true, "text": "", "refused": "", "choice": "leave", "poi": "wayshrine", "set": {  }, "leave": true }, toast <null>
GT6PROBE at 3 of valley:temple: he (88.04537, 4.501078, -14.39926), business (88.0, 4.5, -13.0), prompt [[@interact] Kneel at the wayside shrine] goal <null>
GT6PROBE   after: card false, talk , places { "ok": true, "text": "", "refused": "", "choice": "leave", "poi": "wayshrine", "set": {  }, "leave": true }, toast <null>
GT6PROBE at 4 of valley:temple: he (88.04537, 4.501078, -14.39926), business (88.0, 4.5, -13.0), prompt [[@interact] Kneel at the wayside shrine] goal <null>
GT6PROBE   after: card false, talk , places { "ok": true, "text": "", "refused": "", "choice": "leave", "poi": "wayshrine", "set": {  }, "leave": true }, toast <null>
GT6PROBE at 5 of valley:temple: he (88.04537, 4.501078, -14.39926), business (88.0, 4.5, -13.0), prompt [[@interact] Kneel at the wayside shrine] goal <null>
GT6PROBE   after: card false, talk , places { "ok": true, "text": "", "refused": "", "choice": "leave", "poi": "wayshrine", "set": {  }, "leave": true }, toast <null>
GT6PROBE opened false hint [] pressed false forced { "ok": false, "text": "" } purse 250 -> 250 at 15.27 h; card {"body":"The Harvest Home Fair is in 2 days: traders with things seen on no other day, arrows at the butts and wrestling in the ring.\n\n\"Half the shelf went up with the street. I sell what I saved.\"","choices":[{"enabled":true,"hint":"See what is for sale.","id":"buy","text":"Buy"},{"enabled":true,"hint":"Offer your goods.","id":"sell","text":"Sell"},{"enabled":true,"harm":false,"hint":"A game of nerve: win and the keeper knocks a tenth off all day; push too hard and they cool.",
```

test_town_blessing_live (PROBE2) @ 6cde8006, lines asked for:
```
GT6PROBE at 0 of valley:general_shop: he (0.658559, 3.250195, -21.60901), business (0.5, 3.25, -23.0), prompt [[@interact] Shop at Cobb and Daughters] goal <null>
GT6PROBE   after: card true, talk valley:general_shop, places {  }, toast <null>
GT6PROBE at 0 of valley:temple: he (88.04537, 4.501078, -14.39926), business (88.0, 4.5, -13.0), prompt [[@interact] Kneel at the wayside shrine] goal <null>
GT6PROBE   after: card false, talk , places { "ok": true, "text": "", "refused": "", "choice": "leave", "poi": "wayshrine", "set": {  }, "leave": true }, toast <null>
GT6PROBE at 1 of valley:temple: he (88.04537, 4.501078, -14.39926), business (88.0, 4.5, -13.0), prompt [[@interact] Kneel at the wayside shrine] goal <null>
GT6PROBE   after: card false, talk , places { "ok": true, "text": "", "refused": "", "choice": "leave", "poi": "wayshrine", "set": {  }, "leave": true }, toast <null>
GT6PROBE at 2 of valley:temple: he (88.04537, 4.501078, -14.39926), business (88.0, 4.5, -13.0), prompt [[@interact] Kneel at the wayside shrine] goal <null>
GT6PROBE   after: card false, talk , places { "ok": true, "text": "", "refused": "", "choice": "leave", "poi": "wayshrine", "set": {  }, "leave": true }, toast <null>
GT6PROBE at 3 of valley:temple: he (88.04537, 4.501078, -14.39926), business (88.0, 4.5, -13.0), prompt [[@interact] Kneel at the wayside shrine] goal <null>
GT6PROBE   after: card false, talk , places { "ok": true, "text": "", "refused": "", "choice": "leave", "poi": "wayshrine", "set": {  }, "leave": true }, toast <null>
GT6PROBE at 4 of valley:temple: he (88.04537, 4.501078, -14.39926), business (88.0, 4.5, -13.0), prompt [[@interact] Kneel at the wayside shrine] goal <null>
GT6PROBE   after: card false, talk , places { "ok": true, "text": "", "refused": "", "choice": "leave", "poi": "wayshrine", "set": {  }, "leave": true }, toast <null>
GT6PROBE at 5 of valley:temple: he (88.04537, 4.501078, -14.39926), business (88.0, 4.5, -13.0), prompt [[@interact] Kneel at the wayside shrine] goal <null>
GT6PROBE   after: card false, talk , places { "ok": true, "text": "", "refused": "", "choice": "leave", "poi": "wayshrine", "set": {  }, "leave": true }, toast <null>
GT6PROBE opened false hint [] pressed false forced { "ok": false, "text": "" } purse 250 -> 250 at 15.27 h; card {"body":"The Harvest Home Fair is in 2 days: traders with things seen on no other day, arrows at the butts and wrestling in the ring.\n\n\"Half the shelf went up with the street. I sell what I saved.\"","choices":[{"enabled":true,"hint":"See what is for sale.","id":"buy","text":"Buy"},{"enabled":true,"hint":"Offer your goods.","id":"sell","text":"Sell"},{"enabled":true,"harm":false,"hint":"A game of nerve: win and the keeper knocks a tenth off all day; push too hard and they cool.","id":"act:haggle","text":"Haggle over the price of salt"},{"enabled":true,"harm":false,"hint":"The shop hears everything that comes up the road.","id":"act:gossip","text":"Lean on the counter and listen"},{"enabled":true,"harm":false,"hint":"Sweep, carry, stack. A few coppers and a better name. Takes an hour.","id":"act:odd_job","text":"Ask for an odd job (an hour's carrying)"},{"enabled":true,"harm":true,"hint":"Easier when the shop is busy. Get caught and the whole town hears.","id":"act:lift","text":"Pocket something from the shelf"},{"enabled":true,"hint":"What is cheap here, and who wants it.","id":"board:trade","text":"What sells where"},{"enabled":false,"hint":"Hard times: Kenric Cobb would part with it cheaply.","id":"own:buy:valley:general_shop","text":"Ask to buy the business (903 coppers)"},{"enabled":true,"hint":"Kenric Cobb keeps the walls, you keep the takings. 4 weeks paid now, then 19 a week out of the till.","id":"own:lease:valley:general_shop","text":"Ask to run it on lease (76 co
```

**test_town_blessing_live (newest_join)** @ 11fb704d (rc=1, 271 s)
```
FAIL BT3p the temple's prayer is off that day; planted: asked for directly it is refused, no money taken
```

**test_town_blessing_live (PROBE_lens)** @ 11fb704d (rc=3, 181 s)
```
... last lines:
GT6PROBE2 lens looks (-0.031763, -0.198669, 0.979552) from (88.0797, 6.076651, -15.45807); to the temple's place (-0.032409, -0.00077, 0.999474)
GT6PROBE2   near: wp:wayshrine wayshrine at (88.0, 4.5, -14.4), 0.05 m, direction (-0.999587, -0.023742, -0.016199)
GT6PROBE 2 of valley:temple: he (88.04537, 4.501078, -14.39926) looks (0.032408, 0.0, -0.99947), place (88.0, 4.5, -13.0), prompt [[@interact] Kneel at the wayside shrine], card false, places { "ok": true, "text": "", "refused": "", "choice": "leave", "poi": "wayshrine", "set": {  }, "leave": true }
GT6PROBE2 lens looks (-0.031763, -0.198669, 0.979552) from (88.0797, 6.07807, -15.45807); to the temple's place (-0.032409, -0.00077, 0.999474)
GT6PROBE2   near: wp:wayshrine wayshrine at (88.0, 4.5, -14.4), 0.05 m, direction (-0.999587, -0.023742, -0.016199)
GT6PROBE 3 of valley:temple: he (88.04537, 4.501078, -14.39926) looks (0.032408, 0.0, -0.99947), place (88.0, 4.5, -13.0), prompt [[@interact] Kneel at the wayside shrine], card false, places { "ok": true, "text": "", "refused": "", "choice": "leave", "poi": "wayshrine", "set": {  }, "leave": true }
GT6PROBE2 lens looks (-0.031763, -0.198669, 0.979552) from (88.0797, 6.08546, -15.45807); to the temple's place (-0.032409, -0.00077, 0.999474)
GT6PROBE2   near: wp:wayshrine wayshrine at (88.0, 4.5, -14.4), 0.05 m, direction (-0.999587, -0.023742, -0.016199)
GT6PROBE 4 of valley:temple: he (88.04537, 4.501078, -14.39926) looks (0.032408, 0.0, -0.99947), place (88.0, 4.5, -13.0), prompt [[@interact] Kneel at the wayside shrine], card false, places { "ok": true, "text": "", "refused": "", "choice": "leave", "poi": "wayshrine", "set": {  }, "leave": true }
GT6PROBE2 lens looks (-0.031763, -0.198669, 0.979552) from (88.0797, 6.086194, -15.45807); to the temple's place (-0.032409, -0.00077, 0.999474)
GT6PROBE2   near: wp:wayshrine wayshrine at (88.0, 4.5, -14.4), 0.05 m, direction (-0.999587, -0.023742, -0.016199)
GT6PROBE 5 of valley:temple: he (88.04537, 4.501078, -14.39926) looks (0.032408, 0.0, -0.99947), place (88.0, 4.5, -13.0), prompt [[@interact] Kneel at the wayside shrine], card false, places { "ok": true, "text": "", "refused": "", "choice": "leave", "poi": "wayshrine", "set": {  }, "leave": true }
```

test_town_blessing_live (PROBE_lens) @ 11fb704d, lines asked for:
```
GT6PROBE2 lens looks (-0.112148, -0.139543, -0.983845) from (1.102772, 5.778875, -17.71205); to the temple's place (-0.113256, -0.000139, -0.993566)
GT6PROBE 0 of valley:general_shop: he (0.658559, 3.250195, -21.60901) looks (0.113256, 0.0, 0.993566), place (0.5, 3.25, -23.0), prompt [[@interact] Shop at Cobb and Daughters], card true, places {  }
GT6PROBE2 lens looks (-0.031763, -0.198669, 0.979552) from (88.06663, 6.088205, -15.05461); to the temple's place (-0.032409, -0.00077, 0.999474)
GT6PROBE2   near: wp:wayshrine wayshrine at (88.0, 4.5, -14.4), 0.05 m, direction (-0.999587, -0.023742, -0.016199)
GT6PROBE 0 of valley:temple: he (88.04537, 4.501078, -14.39926) looks (0.032408, 0.0, -0.99947), place (88.0, 4.5, -13.0), prompt [[@interact] Kneel at the wayside shrine], card false, places { "ok": true, "text": "", "refused": "", "choice": "leave", "poi": "wayshrine", "set": {  }, "leave": true }
GT6PROBE2 lens looks (-0.031763, -0.198669, 0.979552) from (88.07912, 6.075116, -15.44024); to the temple's place (-0.032409, -0.00077, 0.999474)
GT6PROBE2   near: wp:wayshrine wayshrine at (88.0, 4.5, -14.4), 0.05 m, direction (-0.999587, -0.023742, -0.016199)
GT6PROBE 1 of valley:temple: he (88.04537, 4.501078, -14.39926) looks (0.032408, 0.0, -0.99947), place (88.0, 4.5, -13.0), prompt [[@interact] Kneel at the wayside shrine], card false, places { "ok": true, "text": "", "refused": "", "choice": "leave", "poi": "wayshrine", "set": {  }, "leave": true }
GT6PROBE2 lens looks (-0.031763, -0.198669, 0.979552) from (88.0797, 6.076651, -15.45807); to the temple's place (-0.032409, -0.00077, 0.999474)
GT6PROBE2   near: wp:wayshrine wayshrine at (88.0, 4.5, -14.4), 0.05 m, direction (-0.999587, -0.023742, -0.016199)
GT6PROBE 2 of valley:temple: he (88.04537, 4.501078, -14.39926) looks (0.032408, 0.0, -0.99947), place (88.0, 4.5, -13.0), prompt [[@interact] Kneel at the wayside shrine], card false, places { "ok": true, "text": "", "refused": "", "choice": "leave", "poi": "wayshrine", "set": {  }, "leave": true }
GT6PROBE2 lens looks (-0.031763, -0.198669, 0.979552) from (88.0797, 6.07807, -15.45807); to the temple's place (-0.032409, -0.00077, 0.999474)
GT6PROBE2   near: wp:wayshrine wayshrine at (88.0, 4.5, -14.4), 0.05 m, direction (-0.999587, -0.023742, -0.016199)
GT6PROBE 3 of valley:temple: he (88.04537, 4.501078, -14.39926) looks (0.032408, 0.0, -0.99947), place (88.0, 4.5, -13.0), prompt [[@interact] Kneel at the wayside shrine], card false, places { "ok": true, "text": "", "refused": "", "choice": "leave", "poi": "wayshrine", "set": {  }, "leave": true }
GT6PROBE2 lens looks (-0.031763, -0.198669, 0.979552) from (88.0797, 6.08546, -15.45807); to the temple's place (-0.032409, -0.00077, 0.999474)
GT6PROBE2   near: wp:wayshrine wayshrine at (88.0, 4.5, -14.4), 0.05 m, direction (-0.999587, -0.023742, -0.016199)
GT6PROBE 4 of valley:temple: he (88.04537, 4.501078, -14.39926) looks (0.032408, 0.0, -0.99947), place (88.0, 4.5, -13.0), prompt [[@interact] Kneel at the wayside shrine], card false, places { "ok": true, "text": "", "refused": "", "choice": "leave", "poi": "wayshrine", "set": {  }, "leave": true }
GT6PROBE2 lens looks (-0.031763, -0.198669, 0.979552) from (88.0797, 6.086194, -15.45807); to the temple's place (-0.032409, -0.00077, 0.999474)
GT6PROBE2   near: wp:wayshrine wayshrine at (88.0, 4.5, -14.4), 0.05 m, direction (-0.999587, -0.023742, -0.016199)
GT6PROBE 5 of valley:temple: he (88.04537, 4.501078, -14.39926) looks (0.032408, 0.0, -0.99947), place (88.0, 4.5, -13.0), prompt [[@interact] Kneel at the wayside shrine], card false, places { "ok": true, "text": "", "refused": "", "choice": "leave", "poi": "wayshrine", "set": {  }, "leave": true }
```
