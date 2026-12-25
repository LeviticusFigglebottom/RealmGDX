# The rehearsal of the switch (T, for the lead)

Tree since 00:08 UTC: `claude/pc-country-on` 4d04747b0 (yours, with this switch in it); T's test repairs go on on `claude/cloud-t-switch`, which holds it.

## For the word GO (02:25 UTC)
**Proved with the country ON:** a new journey, its first hour, morning and evening; saved, F9, opened again; two slots and four in step; the saves of 18, 21, 23 December and seed 7, from the title, saved again, and by F9 inside a journey of the country; the vault and home; the barrow; the horse's yard; the keys at every kind of place; compass and map.
**Real faults the switch showed:**
| Fault | Where it is mended |
|---|---|
| An old journey opened by F9 over one of the country kept its towns and its country | in your tree |
| New Journey left while the country is planned could crash the game as it closes | in your tree |
| Grain and the granary's fire: arson paid | W, `cloud-w-pt3-fire` 45838b0a6 |
| A tree's crown was a roof: no snow, mud or lightning under a branch | WE, `cloud-we-ice` b2555545f |
| A ruler is offered a ride to a besieged town no road leads to | U, `cloud-u-country` 7ceb1fe86 |
| The walked siege of a town of the country put its camp, lines and storm at Belorgard's board, not round the besieged town | U, `cloud-u-country` 7ceb1fe86, 18 of 18 with the country. **U asks: together with the switch** |
| In a country town the road post took "here" from the home counter and named goods no stall there sells; after a load a country market forgot its town | W, `cloud-w-pt3-stalls` 12afa509c, with `test_w_country_run_live` 9 of 9 |
| A site of the country let go after a load: script error, the rest of it stays | Y, **b903d0e64** on `cloud-y-bodies`, in no named tree yet; picked into `cloud-t-switch` |
| Under the loading card spells ran on, **and foes struck at a man who could not move** | SK-B 3237f6f4d, joined into `cloud-t-switch` |
| Nobody met Y's elders and their troubles in the country's towns; three dens stood in thickets | Y, `cloud-y-bodies88` |
| Three lands without a sound | asked of AU |
**Open, asked first:** the story of the wild. At the den at dusk its driver finds no key and does not get on; T's own probe finds the key there with the country on, so the driver's course is being run and read now. Nothing else of the kind "the switch" is left without a cure or a reason.

**The country's own suites** (they always ran with it on) are in the count below; 7 rows of all are still to come.

## The switch as it is turned here
`region_switch.gd` was on no pushed branch, so T wrote it: `game/world/region/region_switch.gd` (RegionSwitch). If you have one of your own, compare these points:
- **`NEW_JOURNEYS := NEAR` is the one line to turn** (`NONE` = off again).
- **A journey's country is decided when it begins and saved: `TRVL.country_rev`** (-1 the old valley, 0 the near country, 1 will be FC's). FC's field, one meaning.
- **A save without the number stays in the old valley for good**, unless it carries a `region_lay` record (begun by the developer's switch).
- `REALM_REGION` =1 or =0 still wins over everything, for tools and tests; unset is what a player has.
- At the title the next journey's country counts, not the last one's.

## What turning it showed so far
| What | State |
|---|---|
| Every script loads (20efa2eb9) | green |
| A new journey stands in the country, is saved, opened again, the hero where he stood | green |
| Saves of 18, 21 and 23 December and the seed 7 one: old valley, old hamlets, hero on the ground, saved by today's game and opened again | green on 20efa2eb9 |
| Such a save opened by F9 inside a running journey of the country | **two faults, mended:** the roster kept the country's towns (f07de5b2e), and a save without a record inherited the running journey's and so its country (1e647ee25). `test_region_switch` green |
| Lists of lands kept for the whole run (nests, the sound of a land) stayed those of the journey before | mended by reading (c3420d92c); no test of its own |

## Seen on the way
- **Memory.** A game with the country takes 3.8 to 5.4 GB headless (2.5 to 3 without). Changing the scene peaks far higher: hamlet and inn 8.1 GB, `test_n_upland_e2e` 7.2 GB. Alone on the box the vault journey (home, vault, home, load, title) is green, 15 of 15, and stays under 5.5 GB. Hamlet to inn is still to be measured alone.
- **Weather.** The home land has weather of its own now, so wet thatch refuses fire and rain packs up camps more often than in the old valley. By rule, but new to the player.
- **A tree's crown was a roof** (found by `test_we_sickness_journey`, mended by WE on `cloud-we-ice` b2555545f): under every branch no snow, no mud and no lightning reached him.
- **F9** holds him under the loading card until the ground is live; a key pressed under it is not taken. Several tests pressed on after 8 frames; the shared driver waits now.

## Suites, 02:57 UTC
**539 asked of the runners, on d7bfed25c and since 00:08 UTC on `claude/pc-country-on` 4d04747b0, REALM_REGION unset: 450 green, 78 not green, 7 to come.** "Without the country" is the same suite with REALM_REGION=0.

| not green | by | without the country | whose | why |
|---|---|---|---|---|
| test_ai_round_three | GT5 | not asked yet | perf | a timing: the people's tick p95 9.6 ms of 4 on a full box; a number for the PC, not a verdict |
| test_ai_round_three_alone | GT5 | not asked yet | perf | as test_ai_round_three: a timing, alone 11.3 ms of 4 at p95 on four slow cores; a number for the PC |
| test_camp_days_e2e | GT8 | red | T | the tree's own: mended in ade0b6197, comes with the join (no country in the second theme) |
| test_camp_mod_e2e | GT3 | red | T | the tree's own, red without the country too; the mod kit's fixture is mended in ade0b6197, comes with the join |
| test_camp_pay_e2e | GT8 | red | T | the tree's own, red without the country too (F1's page in the second theme, P6; mended in ade0b6197 or to be, with the join) |
| test_config_live_people | GT6 | red | PR, MQ | the tree's own, red without the country too: `dialogue.quirk_tics` changes nothing in the talk; 13 script errors from the test's bare session |
| test_config_live_quests | GT6 | red | PR | the tree's own, red without the country too: `quests.complication_rate` at 2.0 gives the same quests as at 1.0 |
| test_config_menu_offer | GT3 | green | T | two things: the test wanted the country's rules hidden (it asks now whether the country is on); and a real fault, New Journey left while it plans the country could crash the game as it closes (mended cab59817b) |
| test_data_packs | GT5 | not asked yet | T | the test compared the list of lands with the bare folder; the country puts three on top. It asks for exactly those now |
| test_db_loot_reach | GT4 | not asked yet | DB | DL5: no site with a keepsake among those this world drew; one row of seven, asked of DB |
| test_defeat_frame | GT4 | red | perf | the tree's own: alone 120 ms with the country, 108 without, limit 100; the country adds about 12 ms |
| test_enlist_absent | GT9 | not asked yet | T | the card says coppers now where the tests read copper or coin; found and mended by GT9, joined. Not the switch |
| test_enlist_fell | GT9 | not asked yet | T | the card says coppers now where the tests read copper or coin; found and mended by GT9, joined. Not the switch |
| test_enlist_field | GT9 | red | T | the card says coppers now where the tests read copper or coin; found and mended by GT9, joined. Not the switch |
| test_enlist_frontier | GT9 | not asked yet | T | the card says coppers now where the tests read copper or coin; found and mended by GT9, joined. Not the switch |
| test_enlist_miss | GT9 | not asked yet | T | the card says coppers now where the tests read copper or coin; found and mended by GT9, joined. Not the switch |
| test_enlist_peace | GT9 | not asked yet | T | the card says coppers now where the tests read copper or coin; found and mended by GT9, joined. Not the switch |
| test_enlist_walk | GT9 | not asked yet | T | the card says coppers now where the tests read copper or coin; found and mended by GT9, joined. Not the switch |
| test_envoys | GT9 | red | T | the card says coppers now where the tests read copper or coin; found and mended by GT9, joined. Not the switch |
| test_every_card | GT10 | green | T | 4006 of 4007, and the one does not come again (GT10 ran it alone, green); a full box |
| test_fix_companions | GT8 | red | N | the tree's own, red without the country too: FC8, a night at the Flagon |
| test_journey_continuity | GT5 | not asked yet | X, Z | the tree's own, the same two hashes without the country: to the inn by F7 and back, the Chronicle's hash is another |
| test_live_play_fixes_b | GT4 | red | look, perf | the tree's own, red without the country too (139 surfaces of 120; 132 with it) |
| test_living_clock | GT5 | not asked yet | W | the test's: that realm has a guild charter, which lies over the board; green on `cloud-w-pt3-fire` 8d43c7194 |
| test_living_den | GT5 | not asked yet | T | the tree's own, red without the country too: LD10 is mended with T's words branch; LD06, the wolves with no dens, asked of U |
| test_living_valley_integrated | GT5 | not asked yet | T | the test asked the world, not the journey, in which town he is; mended |
| test_measured_ride | GT4 | not asked yet | worldgen | one world of the sets, one way: 4.0 places a km where 4.0 are asked, short by rounding; its run without the country to come |
| test_n_band_e2e | GT6 | green | Y | the three country nests had no ground of their own: mended by Y (`cloud-y-bodies88`); the row turns green with that branch, all else in it is green |
| test_n_water_e2e | GT6 | red | weapons | known red SADDLE (the sword on the rider's right), not the switch |
| test_onward_villages | GT10 | green | Y | the suite plays the trip that builds the valley anew, which the country replaces; pinned to a journey without it. **Behind it a real gap, mended by Y** (`cloud-y-bodies88`, `test_country_elders`): the elders and their troubles are met in the country's towns now |
| test_overhaul_p4_valley_world | GT5 | not asked yet | T | the test asked for a world of 512 m; it asks now for the basin in the country's middle |
| test_places_voice | GT5 | not asked yet | AU | **a real gap the switch opens:** cactus scrub, laurel cloudwood and olive terraces have no sound recipe of their own, so those lands are silent or borrow; asked of AU |
| test_prop_collision | GT7 | not asked yet | Y / L | the tree's own, red without the country too |
| test_ruler_save | GT8 | red | U | the tree's own, red without the country too: no heir is found big enough |
| test_save_long_war | GT4 | red | the tree's own | red without the country too: the save is 3.7 MB |
| test_sellsword_muster_journey | GT5 | not asked yet | U | no war comes in that world: as war_band_journey, which is red without the country too |
| test_siege_host | GT9 | green | U | **the switch's, mended by U** (`cloud-u-country` 7ceb1fe86): no ride to a town no road leads to; the test's row still wants a war on a neighbour within reach |
| test_site_kept | GT7 | not asked yet | DB | the tree's own: cut by the clock after 1800 s with and without the country; no failing line |
| test_sk_balance | GT8 | red | SK | the tree's own, red without the country too: BL4, BL5, BL6 |
| test_sk_finesse | GT8 | red | SK | the tree's own, red without the country too: nine rows, the first of them that no arrow is loosed at the post |
| test_sk_magic_lich | GT4 | not asked yet | SK | ML0: no place in seed 1 where the bone lich lives, so nothing was tested; the test wants a seed that has one |
| test_sk_magic_marks | GT8 | red | SK | the tree's own, red without the country too: MK11 |
| test_story_anchor_reach | GT8 | red | MQ | the same warden of the bridge toll (GT3); the tree's own, the same without the country (T looked) |
| test_story_play_crown | GT8 | not asked yet | MQ | **the test's, found by GT3:** the bridge's toll warden opens his card on the way to the mill after dark, and the driver does not answer him. A player pays, talks or goes round |
| test_story_play_faith | GT8 | not asked yet | MQ | counted with the page above; its rows are read by GT8 |
| test_story_play_past | GT8 | red | MQ | the tree's own, red without the country too: PP4, a meeting on the stone bridge |
| test_story_play_wild | GT9 | not asked yet | T, MQ | **asked first:** the den at dusk offers no key at its pin, so the story does not go on; green on 24 December without the country. T probes it with and without |
| test_town_every_house | GT7 | not asked yet | CT | one house of the town, the House of Winilda, stood shut all day without a reason; and the suite needs more than its 1800 s. Asked of CT |
| test_valley_memory_journey | GT10 | not asked yet | T | the test counted the country's places as the valley's; mended |
| test_valley_mounts | GT7 | red | perf | the ride is mended (she takes the open heading). Left: the ridden tick, 137 to 307 us of 100 on full boxes; a number for the PC, not a verdict |
| test_valley_polish | GT7 | not asked yet | T, N | the tree's own, red without the country too: E at the granary takes nothing in the test (0->0) |
| test_valley_saddle | ? | red | weapons | the tree's own, known SADDLE, red without the country too |
| test_valley_save_behind_play | GT4 | red | perf | the tree's own, red without the country too (V1, ECON written after the moment asked) |
| test_w_fix_luxury_live | GT7 | not asked yet | W | the test's (Wilimere is no town of the country). **Two real faults seen on the way, mended by W** (`cloud-w-pt3-stalls` 12afa509c): in a country town the post took its "here" from the home counter and named goods no stall there sells; after a load a country market did not know its town. `test_w_country_run_live` 9 of 9 |
| test_w_grain_run_live | GT9 | red | W | **a real fault, mended by W** (`cloud-w-pt3-fire` 45838b0a6): arson paid +396, now -169 |
| test_walked_siege_journey | GT5 | not asked yet | U | **a real fault, mended by U** (`cloud-u-country` 7ceb1fe86, 18 of 18 with the country): the camp, lines and storm of any siege stood at Belorgard's board. **U asks that this goes in together with the switch** |
| test_war_band_journey | GT5 | not asked yet | U | the tree's own, red without the country too: seed 7's realm finds no war in 240 days |
| test_war_march | GT9 | red | T | the card says coppers now where the tests read copper or coin; found and mended by GT9, joined. Not the switch |
| test_war_preset_bound | GT9 | red | U | known red of next6, not the switch |
| test_war_preset_frontier | GT9 | red | U | known red of next6, not the switch |
| test_war_preset_wide | GT9 | red | U | known red of next6, not the switch |
| test_we_horse_keys | GT7 | red | WE | the way out from the rail is green now. The hollow's two rows are the tree's own (as test_we_poaching_e2e, red without the country) |
| test_we_open_sky_journey | GT10 | not asked yet | WE | OJ10, one row: slower in the gale (x0.96 in 9 m/s); asked of WE |
| test_we_poaching_e2e | GT5 | not asked yet | WE | the tree's own, the same eight rows red without the country too |
| test_wild_country_places | GT6 | not asked yet | U, Y | 7 of 8; WC0: the plan counts 0 m of country road where it was 4631 m, so two places by the road for three, and it plans in 2 to 4.5 s instead of 0.2 s, once for a world (GT10's find) |
| test_wild_evenings_journey | GT10 | green | T | the same cause as _2, whose rows are green now; runs again |
| test_wild_evenings_journey_2 | GT10 | not asked yet | T | all answers, F5 and F9 green in the first world with the driver that waits, the second green as far as it came; cut by the 1500 s clock on a full box |
| test_wild_evenings_journey_3 | GT10 | not asked yet | T | the same cause as _2, whose rows are green now; runs again |
| test_wild_hunt_journey | GT10 | not asked yet | T | three deer lay there, the test wanted exactly two; mended |
| test_wild_road_party | GT9 | not asked yet | Y | **a real fault, its cure ready:** a site of the country let go after a load hits a node already freed, the rest is not let go (`region_pager.gd` `_drop_site_out`); **b903d0e64** on `claude/cloud-y-bodies`, one function with its test; in no named tree yet |
| test_wild_scenic_stand | GT10 | not asked yet | Y | the same rows GT6 found on Y's own branch before the switch (81 of 91); the suite always has the country |
| test_world_key_receivers | GT10 | red | T | the tree's own; found by GT10: the sweep casts in the town, that is unlawful, and the watch arrests him again and again. The test wants a place where nobody arrests him |
| test_ws3_talk | GT4 | red | MQ / CT | the tree's own, red without the country too: the clerk has an errand of his own to give first |
| test_ws5b_granary_mesh | GT5 | not asked yet | perf | one slice of the burning 34.08 ms of 33, on a full box; runs once more alone |
| test_ws9_census_hamlet | GT4 | red | look | the tree's own, red without the country too: 10 materials of 9 |
| test_ws9_census_inn | GT7 | not asked yet | people | the tree's own, red without the country too: 176 of 170, 17 materials of 15 |
| test_ws9_census_valley | GT4 | red | perf, lead | counted meshes in view: 66 of 35 at the start, 81 of 48 at worst, surfaces 73 of 50. The budget was made for the valley alone; the country needs one of its own, from the PC's frame times |
| test_z_belorgard_fit | GT3 | not asked yet | CT / W | the tree's own, red before the switch: loom and villains' board 0.99 m apart, limit 1.0 |

**Not run, not touched by the switch (4; the lead allowed it):** config_chronicle_reach, config_live_look_knobs, shipped_cache, world_audio_bridge

**Green (450):** accessibility_live_reach, all_31_models_multi_theme_and_l10n, arrival_truth, arrival_view, awareness_eye, b5_second_theme_journey, bandit_captain_notice, barrow_end, barrow_keeps_him, barrow_mouth, border_walk_1, border_walk_2, border_walk_3, border_walk_4, camp_e2e, cards_keep_their_word, compass_goal, config_live_camera, config_live_combat, config_live_defeat, config_live_magic, config_live_phase_b_reach, config_live_wave12_rng_salts, config_live_wave6_reach, config_live_wave7b_gameplay_rules, config_live_wave8a_magic_history, config_live_wave9_society_factions, config_live_world, config_region_reach, config_seed_worlds, controls_remap_journey, controls_remap_page, core_init_counts, creator_journey, crime_seen, db_after_reach, db_barrow_king, db_barrow_traps, db_boss_bodies, db_bosses_e2e, db_bots, db_first_room, db_kinds_e2e, db_loot_ten, db_own, db_posts_e2e, db_secret_search, db_site_after, db_trophy, deed_sounds, delve_e2e, directive_desk_live, door_in_a_fight, door_parking, drop_words, enlist_serve, esc_hamlet_inn, esc_takes_the_top, every_place_page, every_place_page_hamlet, every_place_page_inn, every_place_page_vault, extended_panel_models, failed_quick_load_keeps_band, fallen_ruler_told, first_evening, first_morning, first_rules, first_ten_minutes, first_ten_minutes_stress, fix_crime, fix_defeat, fix_forge, fix_lessons, flagon_door, flagon_night_counts, foes_come, four_slot_lockstep_soak, full_production_slice_skeleton_e2e, gauge_depth, groom_bound, grounded_props, health_and_minute, heard_gauge, hoard_wakes, home_land, household_service, hub_bridge_ridden, inn_hour, inn_purse, inn_town, input_prompt_words, institutional_realm_hub, journey_clash, journey_experiences, journey_forecast, journey_rules_page, key_as_told, l10n_locale_pack_override, l10n_runtime_leak_audit, landmarks_dry, laws_journey, leaving_asks, ledger_as_player, ledger_pursuits_and_mods, life_bond, life_companions, life_factions, life_family_home, life_inheritance, life_law, life_property, life_regard, life_regard_station, life_silence, life_skills, live_play_fixes_a, living_clock_valley, m10_prehistoric_session_e2e, m12_hub_world_ripples_e2e, m13_sdk_scaffold_roundtrip, m4_proof, m4_proof_live_clock, m6_integrated, m_caravan_road, m_collectors_live, m_realm_watch, m_valley_homes_rules, map_stall, map_truth, martas_room, merchant_shop, modkit_pack_e2e, n_angling_e2e, n_audit2_e2e, n_away_markets, n_battle_rest_e2e, n_bread_eases_e2e, n_cards_e2e, n_cold_e2e, n_family_e2e, n_family_unit, n_fast_road_e2e, n_fights_e2e, n_fix_barrel_dog, n_hands_e2e, n_healer_e2e, n_home_e2e, n_home_inside_e2e, n_horse_e2e, n_hunt_e2e, n_land_e2e, n_mixed_week_e2e, n_month_e2e, n_needs_e2e, n_orders_e2e, n_roles_e2e, n_rv_plots_e2e, n_rv_words_e2e, n_share_e2e, n_share_unit, n_siege_look_e2e, n_tavern_e2e, n_time_e2e, n_upland_e2e, n_upland_unit, n_wading_e2e, n_waking_e2e, n_water_rules, n_weave_e2e, n_week_e2e, no_unseen_wall, old_deeds_live, onward_journey, orientation_card_moves_on, orientation_line, orientation_live, orientation_never_sticks, orientation_save_and_multislot, overhaul_p1_ui_detox, overhaul_p6b_live_combat, pack_dungeon_e2e, pack_preset_e2e, pack_preset_off_e2e, pack_refs, pack_story_play, pad_creator, pad_first_hour, pad_pages, pad_reach_all_screens, pad_reach_in_world, pages_after_load, panel_models, place_troubles_journey, place_troubles_journey_2, play_log, plot_live, preset_rules_by_rule, preset_rules_reach, press_every_button, production_slice_models, q6_lent_arms, q6_morning_errand, qa_first_hour_and_save_fuzz_bot, quest_old_history, quickload_lets_go, realm_agrarian_hub, realm_artisans_hub, realm_civic_martial_hub, realm_court_spectacle_hub, realm_enterprise_hub, realm_law_book, realm_ledger, region_defeat_wake, region_switch, region_switch_released, release_dev_gate, release_flow_probe, release_readiness, review_loot_rebuild, review_props_travel, review_spell_refusal_text, review_spells_rebuild, road_life_journey, ruler_war, rumours_journey, s_site_dungeon_reach, save_behind_play, save_memory, save_released_formats, score_voice, settings_dead_no_more, settlement_start, shots_fly_through, siege_town, silence_rules, site_puzzles_by_hand, sk_acts_keys, sk_acts_rules, sk_bars, sk_grit, sk_lore, sk_lore_keys, sk_magic_bodies, sk_magic_bodies_keys, sk_magic_core, sk_magic_foes, sk_magic_foes_keys, sk_magic_law, sk_magic_places, sk_magic_rain, sk_magic_saves, sk_magic_seat, sk_magic_town, sk_magic_wilds, sk_might, sk_might_keys, sk_points, sk_presence, sk_reach_player, sk_river, sk_river_keys, sk_trees_live, sk_wits, sleep_frame, small_crown, snow_rule, stop_and_ask_tithe, stop_and_ask_toll, stories_journey, story_bots, story_claim, story_engine, story_fight, story_fight_fall, story_hours, story_play_below, story_play_guilds, story_play_war, takeover_anyone, talk_face_valley, tavern_interior, text_fit_in_world, text_fit_inn_talk, text_fit_largest, text_fit_world_cards, three_crowns, three_difficulties, toll_takers_strike, torch_at_brazier, town_at_peace, town_blessing_live, town_brew_live, town_city_walk, town_council_hall, town_council_session, town_crisis_matters, town_crisis_over, town_crisis_unrest, town_election_day, town_election_session, town_fair_day, town_feast, town_givers, town_home_country, town_home_journey, town_joins_a, town_life_journey, town_market_day, town_own_week, town_trade_rooms, town_work_time, town_world, two_slot_valley_soak, ui_safe_zone, ui_scale_limit, ui_skin, valley_causal_ripples, valley_crime_chain, valley_deeds_live, valley_extended_wiring_save, valley_life, valley_life_hook, valley_load_stress, valley_load_stress_long, valley_matters, valley_matters_2, valley_memory_data, valley_quest_board, valley_router_purse_complete, valley_site_draw, valley_site_dungeon_mount, valley_site_dungeons_live_backend, valley_soak, valley_spell_barrow, valley_spell_deed, valley_spell_granary, valley_town_crisis, valley_town_voices, vault_fight, vault_hero, vault_journey, villain_ears, villain_roll, villains_hear_journey, villains_journey, voice_lines, voice_names, voice_slips, w_brew_pays, w_collector_live, w_court_live, w_craft_live, w_crafts_two_live, w_crafts_two_pays, w_dear_morning, w_duties_live, w_far_haggle_live, w_feared_roads, w_fix_forge_live, w_fix_ruler_live, w_fix_trade_live, w_forge_game_live, w_haggle_live, w_ledger_barter, w_ledger_chest, w_ledger_herbs, w_ledger_land, w_ledger_law, w_lord_live, w_manor_dues_live, w_mend_live, w_no_money_loop, w_one_ledger_journey, w_own_trade_live, w_place_trade, w_place_trade_live, w_prices_move, w_smith_order_live, w_table_live, w_trade_felt, w_travel_live, w_want_behind, w_watch_comes, walk_round_live, walked_valley_soak, war_brought, war_is_named, war_lose, war_preset_cities, war_preset_dark, war_preset_old, war_recall, war_stay, war_walls, watch_and_century, water_query_wired, wayside_journey, waystone_stones, we_country_e2e, we_fire_journey, we_horse_e2e, we_house_e2e, we_ice_e2e, we_roads_e2e, we_roads_unit, we_sickness_journey, we_sight_journey, we_start_season, we_water_e2e, wild_country_encounters, wild_country_nests, wild_director, wild_encounter_save, wild_encounters_journey, wild_places_change, wild_places_journey, wild_places_reach, wild_scenic_reach, world_days_follow, world_furnished_inn, world_key_receivers_below, world_key_receivers_saddle, world_living_economy, world_living_politics, world_opening, world_sound, ws3_valley_talk_live, ws5b_granary_mesh_alone, ws5b_market_price, ws5b_people_save, ws5b_watch_pursuit, ws5c_granary_lights, ws5c_one_purse, ws7_economy, ws8_dungeon_occupants, ws8_valley_dungeon_combat, ws8b_barrow_save, ws8b_ranged_spells, ws8b_species_hooks, ws8b_valley_barrow, ws8c_barrow_fire_save, ws8c_lurk_lock, ws9_census_dungeon, your_place, z_e_rule, z_first_hour, z_one_on_the_way, z_one_teacher, z_view_kept

**To come (7):** config_live_road_sims, config_live_wilds, shot_as_drawn, sk_acts, town_joins_b, town_three_days, town_towns_journey
