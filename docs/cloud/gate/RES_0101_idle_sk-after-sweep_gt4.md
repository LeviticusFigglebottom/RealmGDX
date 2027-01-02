# Result 0101_idle_sk-after-sweep_gt4 (FINAL)
- branch: claude/cloud-sk-after; run on 070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 295 pass, 48 not green; SCRIPT ERROR 776

FINAL

**12:25 UTC, 2 January: GT4's part of the sweep is through, 343 rows, 295 green, every red one read below; three more suites were stopped by hand and are told there too.**
**The game's own faults, with a cure that is tried (branch `claude/cloud-gt4-night-cures` c46c1d073d, on 070e4a28):** a chosen life at 4 to 7 frames a second (X, PEOPLE) · a load that can end the game by a place's moment (Y) · the key that does nothing when somebody steps between (PEOPLE, Z) (The branch's fourth commit, the map's pins, does no harm and shows nothing new: see test_region_places, a question for INTERFACE.)
**The game's, without a cure from me:** thin roofs of rock with holes, test_we_shelter (NATURE) · a seal whose clue the bot never reads, puzzles_by_hand seed 6 (DUNGEONS) · the dike hall's table, cured on a branch that is in no join, rooms_kinds_4 (ROOMS) · two signs at once, troll_signs (INTERFACE) · "rank" of the waterhole and the weir, place_materials (NATURE) · a missing word, panel_models (W) · what PEOPLE has to read: valley_matters_2, valley_habits.
**To be done once before a build:** bake the shipped caches.
**The rest is the suites' own,** mostly with the line that mends it.

**Taken by GT4, 18:37 UTC, from the far end of GT3's list, 45 suites: test_inn_captions_prose, test_institutional_realm_hub, test_interior_blueprints, test_intrigue_integrated, test_journey_continuity, test_land_haze, test_libraries_press_integrated, test_life_property, test_light_here, test_live_play_fixes_a, test_lockpick_trap_stealth_integrated, test_luthiers_pipe_organs_integrated, test_m11_livelihoods_integrated, test_m12_hub_world_ripples_e2e, test_m13_depth_integrated, test_m13_sdk_scaffold_roundtrip, test_m14_ship_quality, test_m5_dungeons_integrated, test_m7_craft_crime_integrated, test_m7_progression_integrated, test_m8_integrated, test_m9_magic_combat_integrated, test_m_battle_live, test_m_council_save, test_m_economy_live, test_m_manor_live, test_m_p5_day_slices, test_m_realm_watch_valley, test_manor_estates_integrated, test_maritime_shipping_integrated, test_market_auctions_integrated, test_measured_ride, test_mercenaries_integrated, test_mining_foundry_integrated, test_monastic_abbeys_integrated, test_muted_music, test_n_country_family_e2e, test_n_estate_home_e2e, test_n_hall_board, test_n_heirs, test_n_heirs_e2e, test_n_home_pen_e2e, test_n_horse_market, test_royal_apiaries_integrated, test_royal_armoury_integrated.** GT3: what of it has begun with you, name it and I drop it. Idle work, behind every request.


**Third helping, 22:17 UTC, 60 suites from the far end of GT3's list: test_onward_data, test_onward_journey, test_onward_start, test_opening_habits, test_own_story, test_own_story_dark, test_own_story_frontier, test_pack_country_e2e, test_pack_people_table, test_pack_swim_words, test_pad_creator, test_panel_models, test_phase_r0_ui_triage, test_place_materials, test_place_troubles, test_place_worth, test_places_voice, test_plot_crown, test_plot_expose, test_plot_join, test_plot_rope, test_plot_silent, test_plot_won, test_production_slice_models, test_q6_lent_arms, test_quest_old_history, test_quick_taps, test_quit_while_loading, test_region_defeat_wake, test_region_left_behind, test_release_flow_probe, test_resident_schedules, test_review_loot_provenance_text, test_review_props_travel, test_review_spell_refusal_text, test_review_spells_rebuild, test_ride_beats_running, test_road_ways, test_room_blueprints, test_ruler_war, test_score_voice, test_settled_line_valley, test_siege_host, test_siege_near, test_siege_own_town_faults, test_sink_chain, test_site_closed, test_site_content, test_site_secrets, test_sk_book, test_sk_bots, test_sk_finesse_keys, test_sk_lore, test_sk_magic_binding_balance, test_sk_magic_first_staff, test_sk_magic_knobs, test_sk_magic_knobs_live, test_sk_magic_lich, test_sk_magic_places, test_sk_magic_pouch.** GT3: what of it has begun with you, name it and I drop it.

**00:30 UTC: the 25 suites from test_review_spells_rebuild to test_sk_magic_pouch are GT6's, by GT6's page; thank you.**

**Fourth helping, 00:51 UTC, for GT3, from the far end of its list, 36 suites: test_waystone_stones, test_we_country_sky, test_we_horse_unit, test_we_roof_every_km, test_we_shelter, test_we_sight, test_we_snow_seen, test_wide_bodies, test_wide_journey, test_wild_country_data, test_wild_country_encounters, test_wild_country_nests, test_wild_director, test_wild_evenings, test_wild_monsters, test_wild_scenic_lands, test_wild_scenic_stand, test_wind_mercy_lock, test_witness_rule, test_work_free_notch, test_worker_readback, test_world_audio_bridge, test_world_furnished_inn, test_ws3_bribe_kept, test_ws3_dialogue_s09, test_ws5c_one_purse, test_ws7_economy, test_ws8_dungeon_occupants, test_ws8_valley_dungeon_combat, test_ws8b_barrow_save, test_ws8b_species_hooks, test_ws8c_barrow_fire_save, test_ws8c_lurk_lock, test_yard_animals, test_yard_dark_age, test_z_opening_hour.**

**Another helping, 02:51 UTC, for GT3, from the far end of its list, 30 suites: test_rooms_kinds_4, test_roost_beast, test_round_walls, test_ruler_save, test_s_site_dungeon_reach, test_saddle_pass, test_seat_told, test_seat_ways, test_settled_line, test_settlement_animals, test_settlement_places, test_settlement_services, test_settlement_start, test_settlement_voice, test_shipped_cache, test_shipped_cache_fresh, test_siege_sack, test_silence_rules, test_sit_full_house, test_site_dungeon_plan, test_site_dungeon_story, test_site_level_ahead, test_site_puzzles, test_site_puzzles_by_hand, test_sk_bars, test_sk_bodies, test_sk_heavy_word, test_sk_magic_binding, test_sk_magic_binding_rules, test_sk_magic_foes_keys.**

**Another helping, 03:39 UTC, for GT3, from the far end of its list, 30 suites: test_pleas_play_2, test_plot_cell, test_plot_thread, test_plot_warned, test_pointer_rule, test_post_rail, test_pressed_home, test_quarter_edge, test_quest_slice, test_quest_sync_place, test_quickload_lets_go, test_read_once, test_realm_laws, test_region_entrances, test_region_lay, test_region_plan, test_region_sites, test_region_switch, test_relaxed_no_cost, test_review_empty_state_refresh, test_ride_smooth_144, test_road_breaks, test_road_life_model, test_road_meet, test_road_quiet, test_rock_body, test_rock_in_country, test_room_sight, test_rooms_audit, test_rooms_kinds_3.**

**Another helping, 05:47 UTC, for GT3, from the far end of its list, 16 suites: test_town_home_country, test_town_life_journey, test_town_market_day, test_town_model, test_town_nav, test_town_sizes, test_town_towns_journey, test_town_trade_rooms, test_town_variants, test_trade_and_talk_small, test_trade_met, test_troll_signs, test_two_rooms, test_ui_review_kit, test_valley_deeds_live, test_valley_grounding.**

**Another helping, 07:09 UTC, for GT3, from the far end of its list, 16 suites: test_talk_after_a_farewell, test_talk_face_hamlet, test_talk_face_valley, test_talk_look, test_talk_named, test_talk_room, test_talk_stakes, test_task_card_live, test_task_record, test_text_fit_inn_talk, test_text_fit_largest, test_to_the_crag, test_toast_whole, test_told_once, test_town_dead, test_town_duties.**

**Another helping, 08:08 UTC, for GT3, from the far end of its list, 16 suites: test_sk_grit, test_sk_marks_rules, test_sk_might, test_sk_points, test_sk_sheet_live, test_sk_tree_page, test_sleep_frame, test_small_village, test_story_anchor_reach, test_story_bots, test_story_fight, test_story_lines, test_story_scene, test_story_theme_words, test_street_net, test_take_over_lord.**

**Another helping, 09:02 UTC, for GT3, from the far end of its list, 20 suites: test_pages_ahead, test_place_bodies_stand, test_place_moments_dens, test_place_shortcuts, test_place_works, test_plea_book, test_pleas_board, test_press_every_button, test_prompt_fits, test_quality_chosen, test_realm_law_book, test_region_close, test_region_places, test_release_dev_gate, test_release_readiness, test_roadside_clear, test_rock_bars, test_settings_dead_no_more, test_settlement_doors, test_sk_acts.**

**Another helping, 10:00 UTC, for GT3, from the far end of its list, 16 suites: test_lord_rooms, test_m7_screens, test_m_rank_verbs_live, test_m_warband_live, test_n_hall_keys, test_n_house_doors, test_no_template_words, test_noise_seams, test_old_ground, test_one_event_one_notice, test_one_mark, test_open_shoulder, test_overhaul_p4_valley_world, test_overhaul_p6b_live_combat, test_own_rooms, test_p5_rank_manor_scene.**

**Another helping, 10:59 UTC, for GT3, from the far end of its list, 24 suites: test_cartography_integrated, test_character_creator, test_colour_not_alone, test_combat_brains, test_combat_rules, test_config_live_combat, test_config_validator_and_calendar_hud, test_crime_chain, test_ct_bodies, test_data_packs, test_db_archer, test_db_barrow_traps, test_db_boss_bodies, test_db_by_the_door, test_db_loot_reach, test_db_loot_roller, test_db_low_foes, test_db_own, test_db_posts, test_db_posts_e2e, test_deed_sounds, test_dg_ways_ground_e2e, test_directional_hud, test_directional_live.**

(Of the last helping ten had been run by GT3 meanwhile; they are its.)

**Reds, one by one:**
- **The credit for the line below belongs to GT6 first:** it found the same cause on 1 January (RES_0101_094651_sk-after-c_gt6, which I had not read) and tried another cure: `OwnLifeFacts.rows` and `first_keys` kept for the Chronicle's minute; with it eight war suites lose their reds. The two go together: mine makes the look itself cheap, GT6's keeping of `rows` would also take away the half second when the talk opens. **11:50 UTC, with mine alone (`claude/cloud-gt4-night-cures`): test_siege_host 20 of 21 in 525 s (GT6's two: 20 of 21 in 604 s; as it stands 17 in 2160 s), test_siege_town 17 of 18 in 679 s, test_war_march 27 of 27 in 482 s.** What is red in the two sieges is the row AFTER alone, the price of bread, which is no matter of slowness (GT6 reads it as the row's: the council's relief takes an eighth off).
- **test_war_lose, red twice on 070e4a28: the game's, and not only in battle; proven, with a cure, for PEOPLE and X. In every chosen life the game runs at 4 to 7 frames a second from his waking until he has been spoken to.** `TalkScenes.first_words` is asked several times a second for everybody who might speak first, and each time it made the whole opening page (`_said`), though the scene gives its `call` itself. For `own_life` that page is ValleyOwnLife's facts: who he is, how the house stands, what presses, the matter; each reads the Chronicle's settlements, realms and all its notables anew (`Facts.rows`, about 90 ms once), twice over, since `own_life_after` has the same speaker. In the battle 1.05 s for every look, 1046 of 1050 ms of it these two scenes; the battle itself costs 0.13 ms a tick. Measured here, headless, in the eight seconds after waking (test_own_life): noble 3.9 frames a second, beggar 5.6, ruler 7.0. **Cure: branch `claude/cloud-gt4-first-words` 49383b25fe, one function: the page is made only when the scene gives no call.** With it: noble 27.4, beggar 38.1, ruler 20.8; `first_keys` in the battle 1046 -> 22 ms; the battle is lost in time and the peace bought (test_war_lose green to its end), test_talk_scenes PASS, test_own_life PASS for the three lives test_orientation_live PASS; test_own_life_unasked red in OU2 with and without the cure, see its own line. Left over, small: the page itself still costs about half a second once, when the talk opens; `Facts.rows` read once for all its sentences would take that away.
- **test_war_preset_cities, red twice on 070e4a28 in four rows: ENVOY and TERMS are the same slowness, proven:** with the cure of the line above both are green, and the peace after them too (the envoy was still on his way when the suite stopped waiting). Left are BEGIN and PACT, the suite's: the world of its seed gives this ruler a seat in the capital and no neighbour bound by a pact.
- **test_own_life_unasked OU2, for QUESTS and X: the suite's, by what it prints.** It waits beside Marta and counts any talk that opens as hers; what opened is the ruler's own caller ("Emeric, my liege, of your own court."), who has come to him since own_life. Count only talks whose speaker is the one asked for, or hear the caller first. The other six green.
- **test_panel_models, for W: one missing word.** The string table has no `directive.reason.nothing_to_mend`: the crown's refusal to mend roofs where no house stands open came with 1df4418195 and 1ffbbf62d7 (31 December); `directive_desk.gd:98` and the theme's `war_words.json:193` have the sentence ("No house there stands open."), `en_ui.json` beside 2013 has not. One line there cures it.
- **test_own_story_frontier: GT3's reading stands** (the walker of story_play_lib.gd does not get down the stair of the new hall; here too: STILL UPSTAIRS three times at (-28.0, 6.8, -19.7), ended by hand after 21 minutes). On the same tree the walker came down in test_own_story (twice) and test_own_story_dark, so it is no fixed wall.
- **test_place_materials MA2, for NATURE: a small one of the game's, by the code.** `w_draw.gd` `turf()` (f8c29e75c1, 1 January) asks every ground for its "rank" shades, and the waterhole and the fishing weir have no such role; what it gets instead is id 1, so the plain first material of the palette is counted as grass there and may be worn to bare earth by a path (`worn`). `if c.roles.has(role)` before the inner loop cures it, as `water_kit.gd:380` does. MA1, MA3, MA4, MA5 green.
- **test_plot_rope, 1 row of its many and a SCRIPT ERROR (it still ends with exit 0), for U: the suite's; printed.** Since 1 January it looks for its world itself and finds seed 10. There he asks the plot's candidates one after the other until the leader "dares"; six refuse, the seventh (Fulk of Draarmar, `tell` 0.138) betrays him, he is held and the plot is over, so its state has no `dares` any more and line 56 reads it before it looks at `in_plot`. The game does as it says it does. Without the asking it does not go on either (tried: the strike is "refused_by_rule", the leader does not dare yet), so he has to win somebody: `in_plot` first in line 56, and after a betrayal F9 and the same an hour later, as the suite does for its other throws; or simply the world of test_plot_join: **with U_PLOT_SEED=23 it is green to its end, 14 of 14.** And the suite should not end green with one row: a floor on the number of rows.
- **test_we_roof_every_km, RK1 in all ten countries, 30 of 40, for WORLDGEN and WE: old, no worse.** 29 to 1,745 m of road farther than half a kilometre from any roof (country number 3; seeds 31 and 1 the barest, 1,745 and 1,262 m, worst spots (-1330, 165) and (-860, -520)); on the base of 30 December it was 29 to 1,668 m, also in ten (GT3, 1230_015542). One to six more roofs a country would do by the suite's own count.
- **test_we_shelter SH3, 21 of 22, for NATURE (poi_crag) and WE: the game's, measured with rays. The rounded rock has holes where the recipe has a thin roof.** Green on 30 December (d0cadecd, fa7c85d3), red since 31 December (099aba2da) and here, in eight kinds of 46: oracle_cave, slot_canyon, tor, glass_garden and frozen_ship lose roof; spore_shrine, peat_cuttings and some of glass_garden and tor lose walls only (by rays two or more walls fewer than by voxels). At a spot in the cave of seed 3 that the voxels call roofed on all sides, rays up from his knees meet rock 2.0 to 2.6 m over him on one side and nothing at all a third of a metre beside it: (0.75, -1.25), (2.75, -3.75), (3.25, -3.75), (4.25, -4.75). What is left of the roof there is 0.2 to 1.0 m thick, 0.3 m in most places; so a roof thinner than that is rounded away (PoiCrag's faces; whether the drawn surface has the same holes I did not see, there is no picture here). For the player: in the oracle's cave and under the tor's overhang it rains on him at spots the game offers as dry ("wait here until it has gone by" goes by the voxels' promise). Cure to try: keep a roof at least 0.5 m thick before rounding, or let the dry spots be asked of the rounded faces. All else green (fires, wet and cold, waiting, cost 80 ms).
- **test_plot_won, for U: the suite's; proven, 28 of 28 with U_PLOT_SEED=23.** `town_where` tries the seed it is given (528) and then 1 to 20, and none of these has a plot with four sworn now, so it goes on with seed 0 and has no plot to play. I counted the Old Empire's worlds 1 to 60 on this tree: 7 have a plot against the newcomer's ruler that lasts two weeks (10, 18, 23, 26, 29, 30, 48), and one alone, 23, has four or more (six). So begin at 23, or let `town_where` look on to 60; and a search that finds nothing should say so and fail at once, not after 17 minutes. For WORLDGEN or PR to know: one world in nine has such a plot at the journey's beginning.
- **test_ws5c_one_purse, 23 of 24, for INTERFACE: the suite's, by what it prints.** The row wants the button's text to be "Pay the fine (160 coppers)" to the letter; a card's choices carry their number now: "1. Pay the fine (160 coppers)". `ends_with` instead of `==` in line 174. The fine, the purse, the warrant, the theft and the grain are all green. (Green on 30 December, 1230_154047_people.)
- **test_wild_scenic_stand, 85 of 93, for Y: the old, unsteady red (GT9 and GT10 know it); the key itself is sound.** Here answering_hollow (down false), then horse_poles, sky_drum and scarecrow_wedding (up false). These places alone (Y_SCENIC_ONLY), twice, all with the key's words and her pace printed: green every time, and each press did what the plate said (2.4 to 3.4 m/s: "Rein in", she stands, "Dismount", he is down). **A likely cause, by the code, not proven:** the row reads her pace (`going`, over 1.0 m/s) and presses a little later; she is running out, and if she falls under 1.0 between the two, the first E sets him down and the second puts him up again: "still up" though nothing is wrong. In both printed runs she came to the drum at 0.94 and 0.97, so the line is often near. Cure: wait until she stands, or press the second time only if he still sits. Why she did not take him at three places late in the long run I could not see; after eight nights and a hitch of 15.8 s there, not in the short one.
- **test_rooms_kinds_4, one kind (polder_hall, three seeds: the table stands in the wall and RoomFit leaves it out), for ROOMS and Z: not new, and the cure is made but not in the join.** `claude/prod-rooms-shell` 31fd151ebb (30 December, "The dike hall's table stands clear of its wall ...", 2 lines each in culture_halls.gd and room_fit.gd) is green in this very suite (GT14, 1230_190850_rooms), and that branch's seventeen last commits, the worked shell of caves and dungeons, the panes, who sits at a table, are not in 070e4a28 nor in prod-rooms-pieces. If that is meant, the dike hall goes without its table till then; if not, here is a branch that was left behind.
- **test_ruler_save RS9 to RS11, for N: the suite's, old (since the rule of AUDIT_5 that a child of a few days takes no seat); proven, 12 of 12 with one line.** In `_heir`, before `hand_on`, let the child have grown as test_n_family_unit does: `for c in vf._live_state(slot)["children"]: c["born_day"] = vf.day() - int(ValleyFamily.sec("children")["grown_after_days"])`. Then the heir rules by name, the annals have both names, and the save keeps it. **So the game's succession is sound**, which these rows could not say since December.
- **test_settlement_services, one row (the iron place of its second country), for W: the suite's, by its print.** It wants every ware of the stall at another price than in Belorgard; there iron costs 22 against 28 and the smith's tools the same 48. Since 142cfb434f (1 January) a second ware of his trade lies beside the first, and it may well cost the same as at home. (The same pair was red on WORLDGEN's line on 30 December.) Ask for it of the place's own ware, or of one of them. What he pays, the stock and the key are green in all six places.
- **test_shipped_cache (SC04, SC05, SC07) and test_shipped_cache_fresh (SF02), for the lead: the known one, the shipped caches wait for a bake.** They were last baked on the one build's head (9826e72a17, 1 January 03:04); the inn and the 17 craft meshes of this tip, 1,635 commits on, are no longer those. The terrain and the field still fit (SC06). Nothing wrong is shown: what does not fit is passed over and made anew (SC04 finds no file), so the player only waits longer for the inn (7.4 s to build here). **Once before a build goes out: `tools/ci/shipped_cache_check.sh --write` on its last head.**
- **test_site_puzzles_by_hand: no red, only longer than my hour.** Its PH6 plays every place of twelve seeds by keys. In the hour: PH1 to PH5, PH7 and PH8 green, and PH6 green for the places laid out by hand and seeds 1 to 3 whole, seed 4 to its eighth place; nothing failed. Seeds 4 to 12 followed one by one (rows "PH6, seed n"): all green but one place of seed 6, see its own line. So all twelve seeds are played.
- **test_pointer_rule, 14 of 17, for INTERFACE: the suite's; one cause, by its print and the code.** Since the join the stall is the trade window (pointer's reason `exchange`) and no card. The three rows (PT4 twice, PT6 the stall) ask `is_interaction_card_open()` and shut it with `close_interaction_card()`: the first says no, the second shuts nothing, so the window is still there ("both gone, the camera has it [page, exchange]"). The pointer's rule is kept in all three: free while the window stands. Let the rows ask for and shut the exchange; the other fourteen are green (Alt-Tab, the anvil, struck down at the boards, debt, bed, board).
- **test_plot_warned: no end on 070e4a28 (stopped by hand after 41 minutes, still before the first night had passed), 13 of 13 in 15 minutes with `claude/cloud-gt4-first-words`, run beside it on the same machine.** The same slowness as in test_war_lose: he rules, and his own caller waits to be heard.
- **test_region_sites, one row ("the same seed and plan give the same sites"), for WORLDGEN: the suite's; proven, and the seed does give the same.** Printed: the second design has the same digest as the first when it is set up (ae11592c6af0313b, all 62 sites alike). To take its time the row then calls `RegionSites.plan(d2)` once more on the design that is already planned, and only that changes it (e9823c1eb1b25a0d). Compare before the timing, or time a fresh one. All other rows green. (Planning twice is not the same as planning once; nobody in the game does it that I saw, `setup` plans.)
- **test_region_switch, every row green, but 3 SCRIPT ERRORs, for Y: the game's, and a player meets it by a load.** The error GT3 found in test_every_place_stands_c (`PlaceMoment.gone`, place_moment.gd:374, `var n: Node3D = _things[name]` on a freed node) comes here in a real journey: he loads a save of another country (`action_quick_load`, the world is built anew and takes the old things with it), and in the first look after it `again()` breaks off at line 374 and then at 515 (`folks.clear()` on a freed one), so `ready()` is never reached and that moment stays empty until he goes away and comes back; the second load does it again from `drop`. `PlaceMoments.drop` asks `is_instance_valid` for folks and node, `gone` and `again` do not. **Cure, tried: branch `claude/cloud-gt4-moments` 38aa8a1668, on 070e4a28, eight lines:** `gone` only forgets a thing that is freed already, and `tick` first drops every moment whose node or folk the world took along, so the next look sets it down anew. With it: test_region_switch without an error, **test_every_place_stands_c PASS (it ended the engine with signal 11 in both of GT3's runs)**, test_place_moments_stage PASS. Y's newest line (32fd1127a5) has the same fault.
- **test_site_puzzles_by_hand, seed 6: one place of the twelve, s6_site_7 (cult_shrine), for DUNGEONS; twice the same; printed.** The bot goes to the end with every lock open, but pz1, the seal of the builders in L2R05, stays unsolved: both its clues (age: 842 years; faction) lie in L2R00, and he never reads them (read: pz0/clue0, pz2/clue0, three lores, no pz1/clue0), so he waits for the answer for ever, and the two chests behind it (L2 reward 2 and 3, "the mechanism holds it") stay shut. Whether that clue stands where nobody gets at it, or only the bot passes it by, I have not seen; look at L2R00. Nobody is shut in: the way out is open and the old bolt is there. Its other eleven places and seeds 1 to 5 whole are green. (Seed 6 had been played to its fourth place only, on 30 December.)
- **test_town_life_journey, 13 of 24, for T: the suite's; proven, 24 of 24 with REALM_TEST_AS_BEFORE=1.** It sleeps by the card "inn", and the Flagon's beds have been Marta's in the new hall since 31 December (the same as test_town_own_week); without the night everything after TJ5 falls.
- **test_town_home_country HC3, 7 of 8, for CT: the first press of the key is sometimes lost; seen twice, the cause not found.** He stands in the room, the plate says "[@interact] Look round the room", he presses, and nothing is said; a moment later the same key says it at once. In the run two or three houses of five (b3, b4 and b23; the next time b3 and b24), so by the moment and not by the house. No card and no window is open then. Most likely by the rule of 30 December that the key does only what the words on the screen say (`_use_said`): the screen asks a piece a frame, and the suite presses six frames after he has moved. Not caught in the act: in three more runs with the screen's words printed they were up to date and all fifteen houses answered. A player would press again. Six frames more before the press would tell.
- **test_town_market_day MD3 and MD4a, 6 of 8, for T and CT: the same inn; 12 of 12 with REALM_TEST_AS_BEFORE=1.** The evening before the market the old inn's card said which traders come, and its bed brought the morning. Worth a look beside the test: does anybody in the new hall say who comes? If not, the player has lost that word. **So three suites wait for the new bed by now: test_town_own_week, test_town_life_journey, test_town_market_day.**
- **test_town_towns_journey TTcA, one row, for CT: one notice too many, none of them the town's.** At most two notices may come while he arrives; on the way into Varaholt three do: "You are warm again.", "From up here you can see far across the valley.", "Temperate Meadow.". In the other two places it is two and none. So no crowding by the town itself; count the town's own, or let the third wait if three in one arrival are too many for you. Two presses of business, the squares and the three places told apart are green. (The land's name stands there bare, without a word of weather as at other borders: "Grass Steppe. Grey and dry.".)
- **test_troll_signs TS4, one sign of the whole fight, for INTERFACE and DUNGEONS: two signs in the same instant.** At 50.03 s "The roof over it comes loose!" stands for 0.03 s, then "Get clear!" of his next stroke takes its place: `show_sign` lets the newest win at once. For the player it is no harm this time (both say: away from him), but of the two the roof is the rarer and the one he can use, and he never reads it. Cure to weigh: a sign keeps its place for its 0.8 s of reading unless the new blow lands sooner than that, or the roof's line goes to the column at the side. All other signs stand 0.73 to 1.27 s, each 0.03 s after its move begins; TS1 to TS3 and TS5 to TS9 green.
- **test_text_fit_inn_talk, 31 of 32 rows, for PEOPLE: by the talk it happens upon, not by the letters.** At text 1.50 the first answer it presses shuts the talk, so "0 things said and answered" where two are wanted; at 1.00 and 1.25 six are said, at 1.75 four. No word is cut anywhere, which is what the suite is for. It was red and then otherwise red on 31 December too (1231_192004_people-menu2, GT10). Since the talk's menu a page may end the talk with its first row: let it press a row that goes on, or open the next guest.
- **test_talk_named TN2 and TN5, 6 of 8, for PEOPLE and Z: the game's; cause printed, cure mostly.** He reads "Talk to Orin Hartley", presses, and in that moment somebody steps between: nothing happens, though it should still be Orin. Two rules undo each other in `LivingValley.action_context_interact`: the newer `_use_said` (7d37e0559c, 30 December: the key does only what the screen says) finds that the nearest is now somebody else and throws the press away, before PEOPLE's `_as_read`, which keeps whom he read, is asked. **Branch `claude/cloud-gt4-key` f530323f44, on 070e4a28, asks `_as_read` first:** Belorgard (TN2) green in six runs of six, the village (TN5) in four of six; in the two others the key still did nothing, and with everything printed it opened each time, so that rest I have not found. test_z_e_rule 8 of 8; test_key_as_told no worse than on the base (below).
- **test_key_as_told on 070e4a28 (run as the base for the above): KT5c and KT5d red with their planted faults, for AU or whoever keeps the bouts:** the sparring partner's bout no longer begins by the press ("bout false" in all four rows, the planted ones too), so the rows test nothing. KT11 once: "For sale: Eastgate Cottage" is missing when the words are asked a piece a frame; not seen in the other run.
- **test_sleep_frame SF1b and SF3, 16 of 18, for X: the night itself is the same (the Chronicle's hash, people, needs, purse, weather); by the texts it prints.** SF1b: in `notice_feed` only `last_toast_ms` and `shown_ms` part, by 10 ms: real seconds, which belong to the suite's list REAL_TIME (GT10 offered a cure for the test on 30 December, 1230_idle_z-r29-tip-48c5fc53). In `quest_log` the closed errand "orient_bed" keeps another last objective, "Find a bed for the night at the Sunken Flagon." behind the card, "Ask Marta what is wrong." in the one call: whichever of the two stood there when it was closed. Nobody sees more of it than that line in the journal's past. SF3: one frame of the wait to dusk took 151 and 181 ms of processor time in the two waits, where 100 are allowed (the sleep 71), beside another game: worth a look on a quiet machine.
- **test_take_over_lord TA09, for PR and PEOPLE: the row is older than the lines, by what they say to him.** It wants his given name ("Fulk") in everybody's first line. All four who are met know well who he is, but say it otherwise now: "You're shorter than on the coin. I beg your pardon.", "We say your name at the end of the prayers. It's strange to see it standing there.", "The roof held this winter. I thought you'd want to know that someone's did.", "I have nothing ready to say to you. I had something ready for years, too.". Nobody takes him for a stranger. Ask the service whether the line knows him (`regard` ruler, `by_name`) instead of the letters. **One thing for PEOPLE in the same print:** right after her prayer Marta says to her ruler: "You have an honest face. Can you ask a man for money without starting a fight?", an errand worded for a stranger.
- **test_place_bodies_stand, 88 of 110, for Y: eighteen old rows, the rest the suite's; by its print and the code.** Old: BS0 (11 of 77 kinds have a place in this country), BS11 nine times and BS9 seven (the saddle: the row does not wait till he is up; GT3, GT7, GT9, GT13), BS3 at the wayshrine (two things to do side by side, GT13). **New since the places have their moments, and nobody is missing:** BS4 at the witch's hut and the spire wants somebody at the usual spot, but the moment has them elsewhere just then (`PoiBodyStand.elsewhere`, set by witch_hut.gd:420 and resonance_spire.gd:351); `_shift` should leave those out. BS3 at the shepherd's hut wants "Help fold the flock (3 copper)" and the key says "Offer to bring the flock in", the moment's own. BS5 there compares a place's whole store, and `shelters` has come into it after the load.
- **test_region_places P4, for INTERFACE: a question to decide, and what I offered as a cure is not one (12:40 UTC; this is my third word on it and the one that counts).** Eight places in the game lay a pin of the journey (`SettlementReasons.pin` or `add_map_pin`: a proclamation taken, and the same one settled; an errand of a village; an escort; a town's trouble; the first evening). **Since b9eb40a850 (24 December) none of them is ever drawn:** `MapScreen._sync_canvas` leaves out every pin of kind "pin" if the chart has a list `pins`, and it always has one, mostly empty. The red row sees only the step before: the page's own list is filled when he changes place. `claude/cloud-gt4-map-pins` 271887ae8b fills it at every opening; that is right, does no harm, and **shows the player nothing new by itself.** I tried the drawing too: then the errand's pin stands on the sheet (test_region_places green with rows for it), but test_map_truth MT5 and MT7 turn red, for the first evening's "The Sunken Flagon" then stands there as well, and lies over the Flagon so that a click no longer chooses it. The reason behind both: **these pins are only ever laid, nobody takes one away when its matter is over.** So either they get an end and are drawn, or the eight calls may go; what leads him today is the goal's own mark and his own pin. Not for me to choose; the second half is not pushed.
- **test_overhaul_p6b_live_combat, 9 of 10: old.** P6B-03 alone, one SubViewport where none is wanted; on the lead's list of old reds since 29 December (GT5, 1231_202827_interface-trade-p4). Archetypes and stances, which the row is about, are right.
- **test_journey_continuity.** JC15: old (known since 24 December, red with the country off too, the same kind of hash). JC07: the test's: whom he is tied to is one of the town's own people now (Sister Odile Vane, Marta Quillfeather), told by `partner_key` with `partner_id` 0 on purpose (journey_start.gd:207); the row still asks for a number that is not 0. Let it ask for the key or the name.
- **test_m9_magic_combat_integrated: 89 of 89 green, then it dies at the end, "corrupted size vs. prev_size" (exit -6), every time. Cause proven, for AU:** `SoundBank.warm()` (called by `WorldAudioBridge.setup` for the deeds' sounds) starts a job on a worker, and only the bank's `_process` or `_exit_tree` fetches it. This test's bank never stands in the tree, so nobody does, and Godot leaves with a broken heap. With `_take_warm(true)` called, or the bank in the tree, it ends clean (a small script of mine, seven ways). **The game itself looks safe:** the valley's bank stands in the tree and waits on its way out. Cure for all cases: in SoundBank, `_notification(NOTIFICATION_PREDELETE)` waits for `_warm_task` too; or the test puts its bank in the tree. Besides, its line 399 frees the bank while it still calls: `queue_free()`.
- **test_m_economy_live E1, 7 of 8 (iron): the test's, by the printed row and the code.** Iron is dear on the Chronicle's raw board, which the row asks (`view().prices(hub)`), and not on the town's own (`session.price_board`, by what its land bears, LandWorth), by which the game chooses its words; so the market rightly gives no reason for it. Let the row ask `want_behind(session.price_board(hub).goods, gid)`. Green on 8622dc8d of December.

**Second helping, 20:16 UTC, from the far end of GT3's longer list, 60 suites: test_town_near_places, test_town_own, test_town_own_trade, test_town_own_week, test_town_plans, test_town_reasons, test_town_remembers, test_town_sights, test_town_sights_walk, test_town_world, test_trade_runs, test_two_slot_valley_soak, test_ui_skin, test_unseen_rest, test_valley_causal_ripples, test_valley_fire_crew, test_valley_habits, test_valley_load_stress, test_valley_matters_2, test_valley_memory_data, test_valley_player_words, test_valley_router_purse_complete, test_valley_s10_spell_wiring, test_valley_site_draw, test_valley_site_dungeons_live_backend, test_valley_spell_barrow, test_valley_spell_deed, test_valley_spell_granary, test_valley_spell_hud, test_valley_spell_matter, test_valley_town_crisis, test_villain_ears, test_villain_roll, test_voice_conductor, test_voice_slips, test_w_crafts_two_live, test_w_crafts_two_pays, test_w_day_enough_winter_live, test_w_dear_morning, test_w_duties_live, test_w_feared_roads, test_w_fix_forge_live, test_w_item_caps, test_w_ledger_chest, test_w_ledger_goods, test_w_manor_dues_live, test_w_mend_live, test_w_one_time_live, test_w_place_trade, test_w_road_days_live, test_w_stall_row, test_w_stray_far_live, test_w_want_behind, test_walked_valley_soak, test_war_first_minutes, test_war_is_named, test_war_lose, test_war_people, test_war_preset_bound, test_war_preset_cities.** GT3: what of it has begun with you, name it and I drop it.
- **test_measured_ride RR-daggerfall_classic: old.** On the ways of that world he meets 3.3 wayside things a kilometre where 4.0 are wanted (3.4 on 86ae5988 in December); the other five worlds have 4.3 to 4.5 and are green. It is the one world of the menu whose roadside is thinner; its first two runs here were killed for memory, by my own tries beside it.
- **test_town_own_week OW4a, OW7: the suite's, for T; proven.** It sleeps by the town's card of "valley:inn", and that is the Flagon, whose beds have been Marta's in the new hall since 31 December: E brings no such card there, no night passes, and the first week never ends (its last row then breaks off on an empty book). With `REALM_TEST_AS_BEFORE=1` (the old room) it is 14 of 14, so the week, the book and the money are right. Cure: `as_before()` first, or `LJ.stand_for_rest`.
- **test_town_near_places NPb2 (5 doors of 43 in Evebrook), by the code: the test's, for T and CT; the same cause as EHa2 and EHc2 of test_town_every_house (0101_131312_ct-recipe2).** A shop's door has two cards since c8f083d770 (30 December): the stall's trade and the house's own, each with a row that leads to the other. Where he stands nearer to the trade, E says "Trade with ..." and opens that first; the house's card is one press further. The tests take the first card for the only one. Let them go on by that row (test_two_cards_a_door has it). Not played by me that way.
- **test_town_remembers stops in its own line 45 and hangs (ended by hand), for MQ.** In the world of seed 11 it takes every task that is "active" and then reaches for the first active one again; on this join none is left, so the empty list breaks it off before a single row. Green on 6cde8006 of yesterday: fewer tasks lie open at a journey's beginning now, or all can be taken. Let it keep one of those it has taken. By the code; I have not looked which change it was.
- **test_valley_habits VH1, for N or PEOPLE: a small gap in the game's data.** Of the whole cast one has no habit of their own, "night_watch" (the night watchman); all the others have, in twelve kinds. VH2 and VH3 green. Either he gets a habit, or the row leaves him out as somebody who is an office and not a person.
- **test_valley_matters_2 VM9 and VM13, for PEOPLE and MQ: the game's, since the talk's menu (printed by the suite itself).** VM9: a week after the town's matter was settled against Wendel he should say so once ("paid my price"). He is met four times and never does: twice he says a greeting and "Would you carry something for me?", once a great line's word, once the road's news. His sentence is of the kind "matters", rank 24 in talk_menu.json `said_first`, behind errand 12, onward 16, stories 18, and a talk opens with one thing only; so the one whose loss it was hands the player an errand with a friendly face. What an errand or a village came to is marked "his" and said before all that (TalkMenu HIS); `after_line` wants the same mark. Dain's came ("You cost me a barnful"). VM13: of those asked while the two have it out none opens with the matter, for the same order; asked ("matters:folk"), they tell it whole and rightly.
  Both green on 6cde8006, without the menu. Cause by the code and the printed talks; the cure is not tried.
- **test_valley_player_words W1: the test's, old.** It wants to have read more than ten toasts written out in the scripts, to be sure that it reads at all; five are left, for the words have gone into the string table. None of the five is bad. Let it read the table's entries, or ask for one and more. Red on 86ae5988 and 8e72c007 already.
- **test_voice_slips VS1: the suite's; proven.** In a journey's first hour the town's new things come one at a time (ValleyFirstHour), so of its five spots the yard, the sellswords and the stable have no word yet. With the first line let go and the first hour behind him all five show the key and their words. Cure, before VS1: `ValleyOrientation.of(v).choose("skip")` and `ValleyFirstHour.of(v).start_min -= 60`.
- **test_w_dear_morning DM3, for W: the suite's; printed.** It looks for a text with "Deals in", the old card's; a stall opens the trade window now. What it asks is there: at 48 coppers the window of Marta's stall says "I know what I am asking for grain.", at 3 coppers "Look as long as you like. It costs nothing." Cure: take the window's words. It ends after this row, the others were not played.
- **test_walked_valley_soak, 48 of 49: the living town is sound in every band (three months, with and without a player); red is a planted town.** P-sim: with the people's schedules cut the town should stand "far stiller" than a living one, on at most half as many days; its mood moves on 13 of 19 days (68 %), the living town's on 78 of 90 (87 %). It still misses S1, as it should (mean -61.2). Green on 6cde8006: more of the world's news reaches the people now (the test's own comment says that this moves them). For N or U: another measure of stillness, or the news cut too.
- **test_onward_journey OJ2: the suite's (Y's); proven.** The first evening's own matter holds the roads' threads back, so none waits after the first night. With `ValleyOrientation.of(p.v).choose("skip")` before OJ1 it plays on to its end, 13 of 14. **OJ7 is red then, "a townsman speaks of it in an ordinary talk":** the next day nobody whom its player asks has the word of it; not looked into further. It is the third row of this kind today beside VM9 and VM13 (a word that has to wait behind another since the talk's menu).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_inn_captions_prose | - | PASS | 47 | 3.6 | 0 | - | 070e4a28 |
| test_institutional_realm_hub | - | PASS | 50 | 3.6 | 0 | - | 070e4a28 |
| test_interior_blueprints | - | PASS | 55 | 3.6 | 0 | - | 070e4a28 |
| test_intrigue_integrated | - | PASS | 64 | 3.6 | 0 | - | 070e4a28 |
| test_land_haze | - | PASS | 55 | 3.7 | 0 | - | 070e4a28 |
| test_libraries_press_integrated | - | PASS | 79 | 3.7 | 0 | - | 070e4a28 |
| test_journey_continuity | - | RED (exit 1) | 277 | 6.1 | 0 | - | 070e4a28 |
| test_light_here | - | PASS | 4 | 0 | 0 | - | 070e4a28 |
| test_life_property | - | PASS | 242 | 5.2 | 0 | - | 070e4a28 |
| test_lockpick_trap_stealth_integrated | - | PASS | 53 | 3.6 | 0 | - | 070e4a28 |
| test_live_play_fixes_a | --fixed-fps 60 | PASS | 138 | 4.7 | 0 | - | 070e4a28 |
| test_m11_livelihoods_integrated | --fixed-fps 60 | PASS | 52 | 3.6 | 0 | - | 070e4a28 |
| test_m12_hub_world_ripples_e2e | - | PASS | 55 | 3.5 | 0 | - | 070e4a28 |
| test_luthiers_pipe_organs_integrated | - | PASS | 70 | 3.7 | 0 | - | 070e4a28 |
| test_m13_depth_integrated | --fixed-fps 60 | PASS | 52 | 3.6 | 0 | - | 070e4a28 |
| test_m13_sdk_scaffold_roundtrip | - | PASS | 52 | 3.6 | 0 | - | 070e4a28 |
| test_m14_ship_quality | - | PASS | 55 | 3.6 | 0 | - | 070e4a28 |
| test_m7_craft_crime_integrated | - | PASS | 52 | 3.6 | 0 | - | 070e4a28 |
| test_m7_progression_integrated | - | PASS | 55 | 3.6 | 0 | - | 070e4a28 |
| test_m8_integrated | - | PASS | 55 | 3.6 | 0 | - | 070e4a28 |
| test_m9_magic_combat_integrated | --fixed-fps 60 | RED (exit -6) | 69 | 3.7 | 1 | 128 | 070e4a28 |
| test_m5_dungeons_integrated | --fixed-fps 60 | PASS | 152 | 4.1 | 0 | - | 070e4a28 |
| test_m_council_save | - | PASS | 52 | 3.5 | 0 | - | 070e4a28 |
| test_m_economy_live | - | RED (exit 1) | 134 | 4.8 | 0 | - | 070e4a28 |
| test_m_battle_live | - | PASS | 196 | 4.9 | 0 | - | 070e4a28 |
| test_m_manor_live | - | PASS | 162 | 3.6 | 0 | - | 070e4a28 |
| test_m_p5_day_slices | - | PASS | 162 | 3.6 | 0 | - | 070e4a28 |
| test_maritime_shipping_integrated | - | PASS | 386 | 3.6 | 0 | - | 070e4a28 |
| test_market_auctions_integrated | - | PASS | 69 | 3.7 | 0 | - | 070e4a28 |
| test_m_realm_watch_valley | - | PASS | 148 | 4.7 | 0 | - | 070e4a28 |
| test_manor_estates_integrated | - | PASS | 70 | 3.7 | 0 | - | 070e4a28 |
| test_mercenaries_integrated | - | PASS | 83 | 3.7 | 0 | - | 070e4a28 |
| test_mining_foundry_integrated | - | PASS | 86 | 3.7 | 0 | - | 070e4a28 |
| test_monastic_abbeys_integrated | - | PASS | 88 | 3.7 | 0 | - | 070e4a28 |
| test_muted_music | - | PASS | 65 | 3.6 | 0 | - | 070e4a28 |
| test_measured_ride | - | killed for memory, no verdict | 257 | 5.1 | 0 | - | 070e4a28 |
| test_n_hall_board | - | PASS | 55 | 3.7 | 0 | - | 070e4a28 |
| test_n_heirs | - | PASS | 49 | 3.6 | 0 | - | 070e4a28 |
| test_n_horse_market | - | PASS | 238 | 3.6 | 0 | - | 070e4a28 |
| test_n_home_pen_e2e | - | PASS | 393 | 5.0 | 0 | - | 070e4a28 |
| test_n_heirs_e2e | - | PASS | 478 | 5.2 | 0 | - | 070e4a28 |
| test_royal_apiaries_integrated | - | PASS | 64 | 3.7 | 0 | - | 070e4a28 |
| test_royal_armoury_integrated | - | PASS | 70 | 3.7 | 0 | - | 070e4a28 |
| test_n_country_family_e2e | - | PASS | 337 | 5.3 | 0 | - | 070e4a28 |
| test_measured_ride (again, with room) | - | RED (exit 1) | 1445 | 6.3 | 769 | 2 | 070e4a28 |
| test_n_estate_home_e2e | - | PASS | 209 | 5.1 | 0 | - | 070e4a28 |
| test_town_own | - | PASS | 48 | 3.6 | 0 | - | 070e4a28 |
| test_town_own_trade | - | PASS | 48 | 3.6 | 0 | - | 070e4a28 |
| test_town_own_week | - | RED (exit 1) | 257 | 5.0 | 1 | - | 070e4a28 |
| test_town_plans | - | PASS | 54 | 3.6 | 0 | - | 070e4a28 |
| test_town_reasons | - | PASS | 198 | 3.6 | 0 | - | 070e4a28 |
| test_town_near_places | - | RED (exit 1) | 1323 | 5.9 | 0 | 2 | 070e4a28 |
| test_town_sights | - | PASS | 75 | 3.7 | 0 | - | 070e4a28 |
| test_town_world | - | PASS | 71 | 3.5 | 0 | - | 070e4a28 |
| test_town_sights_walk | - | PASS | 401 | 5.7 | 0 | - | 070e4a28 |
| test_two_slot_valley_soak | - | PASS | 60 | 3.6 | 0 | - | 070e4a28 |
| test_ui_skin | - | PASS | 52 | 3.6 | 0 | - | 070e4a28 |
| test_trade_runs | - | PASS | 347 | 3.6 | 0 | - | 070e4a28 |
| test_unseen_rest | - | PASS | 117 | 3.6 | 0 | - | 070e4a28 |
| test_valley_causal_ripples | - | PASS | 50 | 3.6 | 0 | - | 070e4a28 |
| test_valley_fire_crew | - | PASS | 64 | 3.7 | 0 | - | 070e4a28 |
| test_valley_habits | - | RED (exit 1) | 184 | 4.8 | 0 | - | 070e4a28 |
| test_valley_load_stress | - | PASS | 177 | 4.9 | 0 | - | 070e4a28 |
| test_valley_memory_data | - | PASS | 62 | 3.6 | 0 | - | 070e4a28 |
| test_valley_matters_2 | - | RED (exit 1) | 200 | 4.7 | 0 | - | 070e4a28 |
| test_valley_player_words | - | RED (exit 1) | 145 | 4.8 | 0 | - | 070e4a28 |
| test_valley_router_purse_complete | - | PASS | 58 | 3.6 | 0 | - | 070e4a28 |
| test_valley_s10_spell_wiring | - | PASS | 122 | 4.8 | 0 | - | 070e4a28 |
| test_valley_site_dungeons_live_backend | - | PASS | 60 | 3.6 | 0 | - | 070e4a28 |
| test_valley_site_draw | - | PASS | 146 | 6.5 | 0 | - | 070e4a28 |
| test_valley_spell_deed | - | PASS | 55 | 3.7 | 0 | - | 070e4a28 |
| test_valley_spell_barrow | - | PASS | 69 | 4.0 | 0 | - | 070e4a28 |
| test_valley_spell_hud | - | PASS | 48 | 3.6 | 0 | - | 070e4a28 |
| test_valley_spell_granary | - | PASS | 133 | 3.7 | 0 | - | 070e4a28 |
| test_valley_spell_matter | - | PASS | 75 | 3.7 | 0 | - | 070e4a28 |
| test_villain_ears | - | PASS | 51 | 3.6 | 0 | - | 070e4a28 |
| test_valley_town_crisis | - | PASS | 104 | 3.6 | 0 | - | 070e4a28 |
| test_villain_roll | - | PASS | 59 | 3.6 | 0 | - | 070e4a28 |
| test_voice_conductor | - | PASS | 59 | 3.6 | 0 | - | 070e4a28 |
| test_voice_slips | - | RED (exit 1) | 258 | 5.1 | 0 | - | 070e4a28 |
| test_w_crafts_two_pays | - | PASS | 57 | 3.5 | 0 | - | 070e4a28 |
| test_w_crafts_two_live | - | PASS | 809 | 5.2 | 0 | - | 070e4a28 |
| test_w_day_enough_winter_live | - | PASS | 437 | 6.1 | 0 | 2 | 070e4a28 |
| test_w_dear_morning | - | RED (exit 1) | 127 | 4.9 | 0 | - | 070e4a28 |
| test_w_feared_roads | - | PASS | 51 | 3.6 | 0 | - | 070e4a28 |
| test_w_duties_live | - | PASS | 181 | 5.2 | 0 | - | 070e4a28 |
| test_w_item_caps | - | PASS | 49 | 3.6 | 0 | - | 070e4a28 |
| test_w_ledger_chest | - | PASS | 176 | 5.1 | 0 | - | 070e4a28 |
| test_w_ledger_goods | - | PASS | 52 | 3.6 | 0 | - | 070e4a28 |
| test_w_fix_forge_live | - | PASS | 537 | 5.0 | 0 | - | 070e4a28 |
| test_w_mend_live | - | PASS | 232 | 5.1 | 0 | - | 070e4a28 |
| test_w_manor_dues_live | - | PASS | 535 | 5.4 | 0 | - | 070e4a28 |
| test_w_place_trade | - | PASS | 48 | 3.6 | 0 | - | 070e4a28 |
| test_w_one_time_live | - | PASS | 201 | 5.1 | 0 | 2 | 070e4a28 |
| test_w_stall_row | - | PASS | 44 | 3.6 | 0 | - | 070e4a28 |
| test_w_road_days_live | - | PASS | 198 | 5.3 | 0 | - | 070e4a28 |
| test_w_stray_far_live | - | PASS | 148 | 5.1 | 0 | - | 070e4a28 |
| test_w_want_behind | - | PASS | 47 | 3.6 | 0 | - | 070e4a28 |
| test_walked_valley_soak | - | RED (exit 1) | 80 | 3.7 | 0 | - | 070e4a28 |
| test_war_is_named | - | PASS | 263 | 4.8 | 0 | - | 070e4a28 |
| test_war_first_minutes | - | PASS | 461 | 5.3 | 0 | - | 070e4a28 |
| test_war_people | - | PASS | 55 | 3.5 | 0 | - | 070e4a28 |
| test_war_preset_bound | - | PASS | 384 | 4.9 | 0 | - | 070e4a28 |
| test_war_lose | - | RED (exit 1) | 896 | 5.3 | 0 | - | 070e4a28 |
| test_onward_data | - | PASS | 53 | 3.6 | 0 | - | 070e4a28 |
| test_war_preset_cities | - | RED (exit 1) | 629 | 5.4 | 0 | - | 070e4a28 |
| test_onward_journey | - | RED (exit 1) | 166 | 4.7 | 0 | - | 070e4a28 |
| test_war_lose (again) | - | RED (exit 1) | 810 | 5.2 | 0 | - | 070e4a28 |
| test_war_preset_cities (again) | - | RED (exit 1) | 512 | 5.3 | 0 | - | 070e4a28 |
| test_onward_start | - | PASS | 60 | 3.6 | 0 | - | 070e4a28 |
| test_opening_habits | - | PASS | 59 | 3.6 | 0 | - | 070e4a28 |
| test_own_story | - | PASS | 487 | 5.8 | 0 | - | 070e4a28 |
| test_own_story_dark | - | PASS | 442 | 5.7 | 0 | - | 070e4a28 |
| test_pack_country_e2e | - | PASS | 266 | 5.2 | 0 | - | 070e4a28 |
| test_pack_people_table | - | PASS | 90 | 3.6 | 0 | - | 070e4a28 |
| test_pack_swim_words | - | PASS | 166 | 4.8 | 0 | - | 070e4a28 |
| test_pad_creator | - | PASS | 58 | 3.6 | 0 | - | 070e4a28 |
| test_panel_models | - | RED (exit 1) | 57 | 3.4 | 0 | - | 070e4a28 |
| test_phase_r0_ui_triage | - | PASS | 53 | 3.6 | 0 | - | 070e4a28 |
| test_place_troubles | - | PASS | 51 | 3.6 | 0 | - | 070e4a28 |
| test_place_materials | - | RED (exit 1) | 335 | 3.6 | 0 | - | 070e4a28 |
| test_place_worth | - | PASS | 260 | 5.3 | 0 | - | 070e4a28 |
| test_places_voice | - | PASS | 86 | 3.6 | 0 | - | 070e4a28 |
| test_plot_crown | - | PASS | 396 | 5.1 | 0 | - | 070e4a28 |
| test_plot_expose | - | PASS | 913 | 5.7 | 0 | - | 070e4a28 |
| test_plot_join | - | PASS | 663 | 5.5 | 0 | - | 070e4a28 |
| test_plot_rope | - | exit 0, but 1 SCRIPT ERROR | 156 | 4.6 | 1 | - | 070e4a28 |
| test_plot_silent | - | PASS | 830 | 5.5 | 0 | - | 070e4a28 |
| test_production_slice_models | - | PASS | 41 | 3.6 | 0 | - | 070e4a28 |
| test_q6_lent_arms | - | PASS | 151 | 5.0 | 0 | - | 070e4a28 |
| test_quest_old_history | - | PASS | 47 | 3.6 | 0 | - | 070e4a28 |
| test_quick_taps | - | PASS | 207 | 5.9 | 0 | - | 070e4a28 |
| test_quit_while_loading | - | PASS | 1123 | 9.6 | 0 | - | 070e4a28 |
| test_region_defeat_wake | - | PASS | 221 | 5.2 | 0 | 2 | 070e4a28 |
| test_region_left_behind | - | PASS | 420 | 6.7 | 0 | - | 070e4a28 |
| test_release_flow_probe | - | PASS | 161 | 5.1 | 0 | - | 070e4a28 |
| test_resident_schedules | - | PASS | 46 | 3.6 | 0 | - | 070e4a28 |
| test_review_loot_provenance_text | - | PASS | 42 | 3.6 | 0 | - | 070e4a28 |
| test_review_props_travel | - | PASS | 114 | 4.8 | 0 | - | 070e4a28 |
| test_plot_won | - | RED (exit 1) | 1035 | 5.5 | 1 | - | 070e4a28 |
| test_review_spell_refusal_text | - | PASS | 41 | 3.6 | 0 | - | 070e4a28 |
| test_waystone_stones | - | PASS | 134 | 4.8 | 0 | - | 070e4a28 |
| test_we_horse_unit | - | PASS | 45 | 3.6 | 0 | - | 070e4a28 |
| test_we_country_sky | - | PASS | 514 | 5.6 | 0 | 2 | 070e4a28 |
| test_we_roof_every_km | - | RED (exit 1) | 405 | 3.7 | 0 | - | 070e4a28 |
| test_we_shelter | - | RED (exit 1) | 212 | 3.6 | 0 | - | 070e4a28 |
| test_we_sight | - | PASS | 46 | 3.7 | 0 | - | 070e4a28 |
| test_we_snow_seen | - | PASS | 200 | 5.4 | 0 | - | 070e4a28 |
| test_wide_bodies | - | PASS | 528 | 4.1 | 0 | - | 070e4a28 |
| test_wide_journey | - | PASS | 450 | 5.6 | 0 | - | 070e4a28 |
| test_wild_country_data | - | PASS | 145 | 3.7 | 0 | - | 070e4a28 |
| test_wild_country_encounters | - | PASS | 407 | 5.2 | 0 | 2 | 070e4a28 |
| test_wild_director | - | PASS | 46 | 3.6 | 0 | - | 070e4a28 |
| test_wild_evenings | - | PASS | 63 | 3.6 | 0 | - | 070e4a28 |
| test_wild_monsters | - | PASS | 82 | 3.5 | 0 | - | 070e4a28 |
| test_wild_scenic_lands | - | PASS | 118 | 3.7 | 0 | - | 070e4a28 |
| test_wild_country_nests | - | PASS | 342 | 5.2 | 0 | - | 070e4a28 |
| test_wind_mercy_lock | --fixed-fps 60 | PASS | 91 | 3.6 | 0 | - | 070e4a28 |
| test_witness_rule | - | PASS | 43 | 3.6 | 0 | - | 070e4a28 |
| test_work_free_notch | --fixed-fps 60 | PASS | 88 | 3.7 | 0 | - | 070e4a28 |
| test_worker_readback | - | PASS | 48 | 3.7 | 0 | - | 070e4a28 |
| test_world_audio_bridge | --fixed-fps 60 | PASS | 54 | 3.8 | 0 | - | 070e4a28 |
| test_world_furnished_inn | - | PASS | 109 | 4.4 | 0 | 62 | 070e4a28 |
| test_ws3_bribe_kept | - | PASS | 51 | 3.5 | 0 | - | 070e4a28 |
| test_ws3_dialogue_s09 | - | PASS | 45 | 3.6 | 0 | - | 070e4a28 |
| test_ws5c_one_purse | - | RED (exit 1) | 137 | 4.8 | 0 | - | 070e4a28 |
| test_ws7_economy | - | PASS | 167 | 5.1 | 0 | - | 070e4a28 |
| test_ws8_dungeon_occupants | - | PASS | 107 | 4.2 | 0 | - | 070e4a28 |
| test_ws8_valley_dungeon_combat | - | PASS | 125 | 4.8 | 0 | - | 070e4a28 |
| test_ws8b_barrow_save | - | PASS | 116 | 4.1 | 0 | - | 070e4a28 |
| test_ws8b_species_hooks | - | PASS | 80 | 4.0 | 0 | - | 070e4a28 |
| test_ws8c_barrow_fire_save | - | PASS | 194 | 4.1 | 0 | - | 070e4a28 |
| test_wild_scenic_stand | - | RED (exit 1) | 1504 | 5.9 | 0 | 2 | 070e4a28 |
| test_ws8c_lurk_lock | - | PASS | 61 | 4.0 | 0 | - | 070e4a28 |
| test_yard_animals | - | PASS | 116 | 4.8 | 0 | - | 070e4a28 |
| test_z_opening_hour | - | PASS | 45 | 3.6 | 0 | - | 070e4a28 |
| test_yard_dark_age | --fixed-fps 60 | PASS | 160 | 5.0 | 0 | - | 070e4a28 |
| test_roost_beast | - | PASS | 86 | 4.2 | 0 | - | 070e4a28 |
| test_rooms_kinds_4 | - | RED (exit 1) | 203 | 3.7 | 0 | - | 070e4a28 |
| test_round_walls | - | PASS | 97 | 3.8 | 0 | - | 070e4a28 |
| test_ruler_save | - | RED (exit 1) | 241 | 5.2 | 0 | - | 070e4a28 |
| test_s_site_dungeon_reach | - | PASS | 280 | 6.9 | 0 | 2 | 070e4a28 |
| test_saddle_pass | --fixed-fps 60 | PASS | 100 | 3.6 | 0 | - | 070e4a28 |
| test_seat_told | - | PASS | 175 | 5.6 | 0 | 2 | 070e4a28 |
| test_seat_ways | - | PASS | 46 | 3.6 | 0 | - | 070e4a28 |
| test_settlement_animals | - | PASS | 93 | 4.2 | 0 | - | 070e4a28 |
| test_settled_line | - | PASS | 162 | 5.8 | 0 | - | 070e4a28 |
| test_settlement_places | - | PASS | 72 | 3.6 | 0 | - | 070e4a28 |
| test_settlement_services | - | RED (exit 1) | 113 | 3.6 | 0 | - | 070e4a28 |
| test_settlement_start | - | PASS | 112 | 3.6 | 0 | - | 070e4a28 |
| test_settlement_voice | - | PASS | 81 | 3.6 | 0 | - | 070e4a28 |
| test_shipped_cache | - | RED (exit 1) | 52 | 3.7 | 0 | - | 070e4a28 |
| test_siege_sack | - | PASS | 41 | 3.5 | 0 | - | 070e4a28 |
| test_silence_rules | - | PASS | 55 | 3.5 | 0 | - | 070e4a28 |
| test_shipped_cache_fresh | - | RED (exit 1) | 112 | 4.9 | 0 | - | 070e4a28 |
| test_sit_full_house | - | PASS | 374 | 5.4 | 0 | - | 070e4a28 |
| test_site_dungeon_story | - | PASS | 158 | 3.6 | 0 | - | 070e4a28 |
| test_site_level_ahead | - | PASS | 227 | 5.6 | 0 | - | 070e4a28 |
| test_site_puzzles | - | PASS | 238 | 3.6 | 0 | - | 070e4a28 |
| test_site_dungeon_plan | - | PASS | 1034 | 3.6 | 0 | - | 070e4a28 |
| test_sk_bars | - | PASS | 218 | 5.0 | 0 | - | 070e4a28 |
| test_sk_bodies | - | PASS | 191 | 3.7 | 0 | - | 070e4a28 |
| test_sk_heavy_word | - | PASS | 46 | 3.6 | 0 | - | 070e4a28 |
| test_sk_magic_binding | - | PASS | 586 | 5.7 | 0 | 2 | 070e4a28 |
| test_sk_magic_binding_rules | - | PASS | 48 | 3.7 | 0 | - | 070e4a28 |
| test_sk_magic_foes_keys | - | PASS | 58 | 4.0 | 0 | - | 070e4a28 |
| test_pleas_play_2 | - | PASS | 394 | 5.9 | 0 | - | 070e4a28 |
| test_plot_cell | - | PASS | 538 | 5.3 | 0 | - | 070e4a28 |
| test_plot_thread | - | PASS | 54 | 3.6 | 0 | - | 070e4a28 |
| test_site_puzzles_by_hand | - | TIME LIMIT | 3602 | 5.1 | 0 | - | 070e4a28 |
| test_pointer_rule | - | RED (exit 3) | 121 | 4.8 | 0 | - | 070e4a28 |
| test_pressed_home | - | PASS | 41 | 3.6 | 0 | - | 070e4a28 |
| test_post_rail | - | PASS | 93 | 4.4 | 0 | - | 070e4a28 |
| test_quarter_edge | - | PASS | 62 | 3.6 | 0 | - | 070e4a28 |
| test_quest_slice | - | PASS | 55 | 3.6 | 0 | - | 070e4a28 |
| test_quest_sync_place | - | PASS | 48 | 3.6 | 0 | - | 070e4a28 |
| test_read_once | - | PASS | 45 | 3.6 | 0 | - | 070e4a28 |
| test_realm_laws | - | PASS | 45 | 3.6 | 0 | - | 070e4a28 |
| test_quickload_lets_go | - | PASS | 317 | 5.5 | 0 | - | 070e4a28 |
| test_region_lay | - | PASS | 121 | 3.6 | 0 | - | 070e4a28 |
| test_region_plan | - | PASS | 74 | 3.6 | 0 | - | 070e4a28 |
| test_region_entrances | - | PASS | 570 | 6.5 | 0 | 2 | 070e4a28 |
| test_region_sites | - | RED (exit 1) | 188 | 4.8 | 0 | - | 070e4a28 |
| test_relaxed_no_cost | - | PASS | 48 | 3.5 | 0 | - | 070e4a28 |
| test_review_empty_state_refresh | - | PASS | 43 | 3.6 | 0 | - | 070e4a28 |
| test_region_switch | - | exit 0, but 3 SCRIPT ERROR | 227 | 5.3 | 3 | - | 070e4a28 |
| test_road_breaks | - | PASS | 42 | 3.7 | 0 | - | 070e4a28 |
| test_ride_smooth_144 | - | PASS | 189 | 3.7 | 0 | - | 070e4a28 |
| test_road_life_model | - | PASS | 85 | 3.5 | 0 | - | 070e4a28 |
| test_road_meet | - | PASS | 49 | 3.5 | 0 | - | 070e4a28 |
| test_road_quiet | - | PASS | 3 | 0 | 0 | - | 070e4a28 |
| test_rock_body | - | PASS | 48 | 3.6 | 0 | - | 070e4a28 |
| test_rock_in_country | - | PASS | 197 | 5.5 | 0 | 2 | 070e4a28 |
| test_rooms_audit | - | PASS | 55 | 3.6 | 0 | - | 070e4a28 |
| test_room_sight | - | PASS | 162 | 5.1 | 0 | 64 | 070e4a28 |
| test_rooms_kinds_3 | - | PASS | 171 | 3.6 | 0 | - | 070e4a28 |
| test_site_puzzles_by_hand, PH6, seed 4 | - | PASS | 1355 | 4.7 | 0 | - | 070e4a28 |
| test_site_puzzles_by_hand, PH6, seed 5 | - | PASS | 1314 | 4.7 | 0 | - | 070e4a28 |
| test_site_puzzles_by_hand, PH6, seed 6 | - | RED (exit 1) | 1279 | 4.6 | 0 | - | 070e4a28 |
| test_site_puzzles_by_hand, PH6, seed 7 | - | PASS | 1447 | 4.7 | 0 | - | 070e4a28 |
| test_town_home_country | - | RED (exit 1) | 283 | 6.3 | 0 | 2 | 070e4a28 |
| test_town_life_journey | - | RED (exit 1) | 204 | 5.2 | 0 | - | 070e4a28 |
| test_town_model | - | PASS | 44 | 3.6 | 0 | - | 070e4a28 |
| test_town_market_day | - | RED (exit 1) | 486 | 5.2 | 0 | - | 070e4a28 |
| test_town_nav | - | PASS | 3 | 0 | 0 | - | 070e4a28 |
| test_town_sizes | - | PASS | 52 | 3.6 | 0 | - | 070e4a28 |
| test_town_trade_rooms | - | PASS | 282 | 5.3 | 0 | - | 070e4a28 |
| test_town_variants | - | PASS | 63 | 3.9 | 0 | - | 070e4a28 |
| test_town_towns_journey | - | RED (exit 1) | 961 | 6.3 | 0 | 2 | 070e4a28 |
| test_trade_and_talk_small | - | PASS | 233 | 5.1 | 0 | - | 070e4a28 |
| test_trade_met | - | PASS | 218 | 5.5 | 0 | 2 | 070e4a28 |
| test_troll_signs | - | RED (exit 1) | 225 | 4.1 | 0 | - | 070e4a28 |
| test_ui_review_kit | - | PASS | 48 | 3.6 | 0 | - | 070e4a28 |
| test_valley_deeds_live | - | PASS | 140 | 4.7 | 0 | - | 070e4a28 |
| test_valley_grounding | - | PASS | 140 | 4.8 | 0 | - | 070e4a28 |
| test_talk_after_a_farewell | - | PASS | 50 | 3.6 | 0 | - | 070e4a28 |
| test_talk_face_hamlet | - | PASS | 176 | 4.9 | 0 | - | 070e4a28 |
| test_two_rooms | - | PASS | 631 | 5.5 | 0 | - | 070e4a28 |
| test_talk_face_valley | - | PASS | 129 | 4.8 | 0 | - | 070e4a28 |
| test_talk_look | - | PASS | 232 | 5.2 | 0 | 60 | 070e4a28 |
| test_talk_room | - | PASS | 49 | 3.6 | 0 | - | 070e4a28 |
| test_talk_stakes | - | PASS | 161 | 4.9 | 0 | - | 070e4a28 |
| test_talk_named | - | RED (exit 1) | 411 | 6.0 | 0 | 2 | 070e4a28 |
| test_task_record | - | PASS | 47 | 3.6 | 0 | - | 070e4a28 |
| test_task_card_live | - | PASS | 128 | 4.9 | 0 | - | 070e4a28 |
| test_text_fit_inn_talk | - | RED (exit 1) | 74 | 5.5 | 0 | - | 070e4a28 |
| test_text_fit_largest | - | PASS | 99 | 3.7 | 0 | 2 | 070e4a28 |
| test_toast_whole | - | PASS | 58 | 3.6 | 0 | - | 070e4a28 |
| test_to_the_crag | - | PASS | 354 | 5.5 | 0 | 2 | 070e4a28 |
| test_told_once | - | PASS | 513 | 5.6 | 0 | 2 | 070e4a28 |
| test_town_dead | - | PASS | 339 | 5.2 | 0 | - | 070e4a28 |
| test_town_duties | - | PASS | 120 | 3.6 | 0 | - | 070e4a28 |
| test_sk_marks_rules | - | PASS | 44 | 3.6 | 0 | - | 070e4a28 |
| test_sk_grit | - | PASS | 219 | 5.2 | 0 | - | 070e4a28 |
| test_sk_might | - | PASS | 246 | 5.1 | 0 | - | 070e4a28 |
| test_sk_points | - | PASS | 198 | 5.2 | 0 | - | 070e4a28 |
| test_sk_sheet_live | - | PASS | 293 | 5.2 | 0 | - | 070e4a28 |
| test_sk_tree_page | - | PASS | 199 | 5.1 | 0 | - | 070e4a28 |
| test_small_village | - | PASS | 149 | 3.6 | 0 | - | 070e4a28 |
| test_sleep_frame | - | RED (exit 1) | 318 | 5.3 | 0 | - | 070e4a28 |
| test_story_anchor_reach | - | PASS | 1042 | 5.4 | 0 | - | 070e4a28 |
| test_story_fight | - | PASS | 137 | 4.8 | 0 | - | 070e4a28 |
| test_story_lines | - | PASS | 44 | 3.6 | 0 | - | 070e4a28 |
| test_story_scene | - | PASS | 44 | 3.6 | 0 | - | 070e4a28 |
| test_story_theme_words | - | PASS | 44 | 3.6 | 0 | - | 070e4a28 |
| test_street_net | - | PASS | 116 | 3.6 | 0 | - | 070e4a28 |
| test_take_over_lord | - | RED (exit 1) | 140 | 4.9 | 0 | - | 070e4a28 |
| test_pages_ahead | - | PASS | 139 | 4.7 | 0 | - | 070e4a28 |
| test_story_bots | - | PASS | 2092 | 3.7 | 0 | - | 070e4a28 |
| test_place_moments_dens | - | PASS | 509 | 5.6 | 0 | 2 | 070e4a28 |
| test_place_shortcuts | - | PASS | 138 | 4.8 | 0 | - | 070e4a28 |
| test_place_works | - | PASS | 130 | 3.6 | 0 | - | 070e4a28 |
| test_plea_book | - | PASS | 43 | 3.6 | 0 | - | 070e4a28 |
| test_place_bodies_stand | - | RED (exit 1) | 1320 | 5.8 | 0 | 2 | 070e4a28 |
| test_pleas_board | - | PASS | 71 | 3.5 | 0 | - | 070e4a28 |
| test_prompt_fits | - | PASS | 139 | 4.9 | 0 | - | 070e4a28 |
| test_quality_chosen | - | PASS | 46 | 3.6 | 0 | - | 070e4a28 |
| test_realm_law_book | - | PASS | 55 | 3.6 | 0 | - | 070e4a28 |
| test_press_every_button | - | PASS | 345 | 5.9 | 0 | 2 | 070e4a28 |
| test_region_places | - | RED (exit 1) | 259 | 5.4 | 0 | 2 | 070e4a28 |
| test_release_dev_gate | - | PASS | 207 | 5.0 | 0 | - | 070e4a28 |
| test_roadside_clear | - | PASS | 145 | 3.8 | 0 | - | 070e4a28 |
| test_release_readiness | - | PASS | 302 | 5.7 | 0 | - | 070e4a28 |
| test_rock_bars | - | PASS | 280 | 6.0 | 0 | - | 070e4a28 |
| test_settings_dead_no_more | - | PASS | 44 | 3.6 | 0 | - | 070e4a28 |
| test_settlement_doors | --fixed-fps 60 | PASS | 299 | 6.7 | 0 | - | 070e4a28 |
| test_sk_acts | - | PASS | 287 | 5.3 | 0 | - | 070e4a28 |
| test_m7_screens | --fixed-fps 30 | PASS | 50 | 3.6 | 0 | - | 070e4a28 |
| test_m_rank_verbs_live | - | PASS | 46 | 3.5 | 0 | - | 070e4a28 |
| test_m_warband_live | - | PASS | 173 | 4.9 | 0 | - | 070e4a28 |
| test_lord_rooms | - | PASS | 439 | 5.9 | 0 | - | 070e4a28 |
| test_n_hall_keys | - | PASS | 254 | 6.3 | 0 | - | 070e4a28 |
| test_no_template_words | - | PASS | 133 | 6.0 | 0 | - | 070e4a28 |
| test_noise_seams | - | PASS | 3 | 0 | 0 | - | 070e4a28 |
| test_n_house_doors | - | PASS | 321 | 5.3 | 0 | - | 070e4a28 |
| test_one_event_one_notice | - | PASS | 138 | 4.8 | 0 | - | 070e4a28 |
| test_one_mark | - | PASS | 51 | 4.9 | 0 | - | 070e4a28 |
| test_old_ground | - | PASS | 267 | 3.7 | 0 | - | 070e4a28 |
| test_open_shoulder | --fixed-fps 60 | PASS | 137 | 4.8 | 0 | - | 070e4a28 |
| test_overhaul_p4_valley_world | --fixed-fps 60 | PASS | 159 | 7.1 | 0 | - | 070e4a28 |
| test_overhaul_p6b_live_combat | --fixed-fps 60 | RED (exit 1) | 151 | 6.7 | 0 | - | 070e4a28 |
| test_p5_rank_manor_scene | - | PASS | 122 | 4.8 | 0 | - | 070e4a28 |
| test_own_rooms | - | PASS | 306 | 3.7 | 0 | - | 070e4a28 |
| test_site_puzzles_by_hand, PH6, seed 8 | - | PASS | 1208 | 4.6 | 0 | - | 070e4a28 |
| test_character_creator | - | PASS | 141 | 5.6 | 0 | - | 070e4a28 |
| test_combat_rules | - | PASS | 42 | 3.6 | 0 | - | 070e4a28 |
| test_site_puzzles_by_hand, PH6, seed 9 | - | PASS | 1367 | 4.7 | 0 | - | 070e4a28 |
| test_db_archer | - | PASS | 80 | 4.0 | 0 | - | 070e4a28 |
| test_ct_bodies | - | PASS | 186 | 3.6 | 0 | - | 070e4a28 |
| test_db_by_the_door | - | PASS | 124 | 4.2 | 0 | - | 070e4a28 |
| test_db_barrow_traps | - | PASS | 143 | 4.1 | 0 | - | 070e4a28 |
| test_db_low_foes | - | PASS | 61 | 3.6 | 0 | - | 070e4a28 |
| test_db_own | - | PASS | 171 | 5.2 | 0 | - | 070e4a28 |
| test_db_loot_reach | - | PASS | 282 | 6.6 | 0 | 2 | 070e4a28 |
| test_deed_sounds | - | PASS | 47 | 3.6 | 0 | - | 070e4a28 |
| test_db_posts_e2e | - | PASS | 235 | 5.3 | 0 | 2 | 070e4a28 |
| test_directional_hud | --fixed-fps 60 | PASS | 112 | 4.9 | 0 | - | 070e4a28 |
| test_directional_live | --fixed-fps 60 | PASS | 43 | 3.5 | 0 | - | 070e4a28 |
| test_dg_ways_ground_e2e | - | PASS | 345 | 5.5 | 0 | - | 070e4a28 |
| test_site_puzzles_by_hand, PH6, seed 10 | - | PASS | 1407 | 4.8 | 0 | - | 070e4a28 |
| test_site_puzzles_by_hand, PH6, seed 11 | - | PASS | 1399 | 4.6 | 0 | - | 070e4a28 |
| test_site_puzzles_by_hand, PH6, seed 12 | - | PASS | 1396 | 4.7 | 0 | - | 070e4a28 |
| test_region_close | - | PASS | 634 | 6.3 | 0 | - | 070e4a28 |

test_journey_continuity, the failing lines:
```
  [FAIL] [JC15] F7 back to the valley keeps the Chronicle hash -- 0x88e64b5ea526de -> 0xbb64fa987f8b31
  [FAIL] [JC07] the two runs have different OPENING ties, each with a living partner in the start settlement -- A mentor:0 (pilgrim, Sister Odile Vane)  B debt_owed:0 (sellsword, Marta Quillfeather)
SLICE_WS1_JOURNEY_SUMMARY: passed=16 failed=2 total=18
```

test_m9_magic_combat_integrated, the failing lines:
```
SCRIPT ERROR: Attempted to free a locked object (calling or emitting).
```

test_m_economy_live, the failing lines:
```
  [FAIL][E1] cause lines are the nearest reason: his own trade, the Chronicle's last_shock_event, what the good is short of (6 by a shock, 7/8 right)
  [FAIL][E1] cause lines are the nearest reason: his own trade, the Chronicle's last_shock_event, what the good is short of (6 by a shock, 7/8 right)
```

test_measured_ride, the failing lines:
```
  PASS RB3 planted fault: a flood is caught 
  PASS RB4d planted fault: the same two kinds of traveller is caught 
  PASS RB4 planted fault: a road of one kind is caught 
  PASS RB4b planted fault: people but nothing beside the road is caught 
  PASS RB4c planted fault: a road crowded with animals is caught 
  PASS RB5 planted fault: a long bare stretch is caught 
  PASS RB6 planted fault: a costly frame is caught 
  PASS RB7 evenness: even is 1, one kind is 0 
-- ride: old_empire
region settlement hamlet_1 "Halafell" at (160, -680): fish, strand round well_square, 29 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
```

test_measured_ride (again, with room), the failing lines:
```
  FAIL RR-daggerfall_classic inside the bands wayside 3.3/km < 4.0/km
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'live_of' in base 'Nil'.
```

test_town_own_week, the failing lines:
```
FAIL OW4a after 8 nights the card tells the week, and it adds up  [The first week is still running; the book is made up at its end.
FAIL OW7 three mornings, three different things in the book  [["The first week is still running; the book is made up at its end.", "The first week is still running; the book is made up at its end.", "The first week is still running; the book is made up at its end."]]
SCRIPT ERROR: Trying to assign value of type 'Nil' to a variable of type 'Dictionary'.
TOWN OWN WEEK: 6/8 passed
```

test_town_near_places, the failing lines:
```
FAIL NPb2 Evebrook: each of 43 doors opens its own card  [["\'The Ale Hall of Evebrook\' said \'[@interact] Trade with Hrafnvard Svartung\', card \'What sells where\'", "\'Orvald\'s Counting House\' said \'[@interact] Trade with Orvald Eyvung\', card \'The Painted Mare\'", "\'The Hall of the Worshipful Company\' said \'[@interact] Trade with Una Svartung\', card \'The Sign of the Hop Pole\'", "\'The Ulf Town House\' said \'[@interact] Trade with Ulf Svenling\', card \'The Quiet Acre\'", "\'The Bellows and Tongs\' said \'[@interact] Trade with Freny Fiskung\', card \'The Bung and Stave\'"]]
TOWN NEAR PLACES: 18/19 passed
```

test_valley_habits, the failing lines:
```
FAIL VH1 every one of the cast has a habit of their own -- [[["night_watch", "none"]], ["whistles", "counts_everything", "curious", "gambler", "drinker", "whittles", "fears_water", "fears_dark", "vain", "oath_of_silence_on_sundays", "-", "speaks_in_rhyme"]]
VALLEY HABITS: 2/3 passed
```

test_valley_matters_2, the failing lines:
```
FAIL VM9 a week later both name what he did, once -- [["dain_copper", "\"You cost me a barnful. I keep accounts, you know.\""]]
FAIL VM13 they have it out near where he is; anyone he asks says who, over what, and whom they side with -- ["6.5 m", true, "{ \"phase\": \"linger\", \"hearing\": false, \"spot\": [(3.093997, 3.154904), (4.213079, 2.721711)], \"event\": false, \"runner\": \"\", \"called\": false, \"why\": \"off: held true, 5 m, 540 min\" }", "", "The realm\'s council is to vote on the toll the stalls pay. Vela wants it lowered; everything on the stalls would cost less for a month. Torwald says the toll is what pays for men on the road. The notables of the council decide it at their next sitting. They do listen
VALLEY MATTERS 2: 9/11 passed
```

test_valley_player_words, the failing lines:
```
  [FAIL] W1 5 toast literals in the valley's scripts read as player words []
SUMMARY: 4/5 PASS, 1 FAIL
```

test_voice_slips, the failing lines:
```
FAIL VS1 at all five the screen shows the bound key 'E' and the words, never the marker  [shown 2 raw []]
```

test_w_dear_morning, the failing lines:
```
FAIL DM3 the stall says so where it is paid for, and only then  [["", ""]]
```

test_walked_valley_soak, the failing lines:
```
CHECK FAIL P-sim: with the people's schedules cut (no needs loop) the town misses S1, and stands far stiller than a living one day 20 mean -61.2 sd 2.5 / moves on 13 of 19 days
```

test_war_lose, the failing lines:
```
FAIL [LOSE] with no setup, by the crown chosen on New Journey: the battle before his own door is lost, and the end is told there  ({  })
```

test_war_preset_cities, the failing lines:
```
FAIL [CITIES] BEGIN: the ruler lives away from the capital, the card said so, and the journey begins in that town  (walked town 216172782113783818, capital 216172782113783818)
FAIL [CITIES] PACT: the neighbour bound by a pact is refused in words that say what can be done  ([])
FAIL [CITIES] ENVOY: their envoy walks up to the ruler, and the interact key opens the terms  (prompt '', set out 45 m off, alone true, opened by itself false, card '', state 'coming', pending ["terms"])
FAIL [CITIES] TERMS: after the battle a card offers terms that end the war  ( [])
```

test_onward_journey, the failing lines:
```
FAIL OJ2 after a night one waits by the road  [slept true, state { "first_day": 1996, "home": "216172782113783817", "begin_day": -1, "told_day": -1, "sign_day": -1, "runs": {  } }]
test_onward_journey: 2/3 passed
```

test_war_lose (again), the failing lines:
```
FAIL [LOSE] with no setup, by the crown chosen on New Journey: the battle before his own door is lost, and the end is told there  ({  })
```

test_war_preset_cities (again), the failing lines:
```
FAIL [CITIES] BEGIN: the ruler lives away from the capital, the card said so, and the journey begins in that town  (walked town 216172782113783818, capital 216172782113783818)
FAIL [CITIES] PACT: the neighbour bound by a pact is refused in words that say what can be done  ([])
FAIL [CITIES] ENVOY: their envoy walks up to the ruler, and the interact key opens the terms  (prompt '', set out 45 m off, alone true, opened by itself false, card '', state 'coming', pending ["terms"])
FAIL [CITIES] TERMS: after the battle a card offers terms that end the war  ( [])
```

test_panel_models, the failing lines:
```
FAIL every decree kind and refusal has its words (["directive.reason.nothing_to_mend"])
```

test_place_materials, the failing lines:
```
FAIL MA2 no body asks for a material that is not there  [462 built, { "fishing_weir: rank": "no such role", "waterhole: rank": "no such role" }]
test_place_materials: 4/5 passed
```

test_plot_rope, the failing lines:
```
SCRIPT ERROR: Invalid access to property or key 'dares' on a base object of type 'Dictionary'.
```

test_plot_won, the failing lines:
```
FAIL [BOOT] the realm has a plot of its own, and the newcomer has heard nothing of it
FAIL [COMES] on a later day somebody is looking for him, once the town is quiet  (after -1 nights, hour 7, stage '' due in -868999.0 h, [])
FAIL [COMES] he walks up from out of sight and is heard with the interact key; no card opens by itself  (prompt '', from 0 m, by itself false, hour 8, stage '' due in -869000.0 h, [])
FAIL [OFFER] against whom, who leads, how many, and the odds in numbers  (0)
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array')
FAIL [END] the seat was taken
```

test_we_roof_every_km, the failing lines:
```
FAIL RK1 seed 1: no kilometre of road without a roof  [1262 m bare]
FAIL RK1 seed 2: no kilometre of road without a roof  [423 m bare]
FAIL RK1 seed 3: no kilometre of road without a roof  [173 m bare]
FAIL RK1 seed 5: no kilometre of road without a roof  [187 m bare]
FAIL RK1 seed 7: no kilometre of road without a roof  [437 m bare]
FAIL RK1 seed 11: no kilometre of road without a roof  [49 m bare]
FAIL RK1 seed 15: no kilometre of road without a roof  [601 m bare]
FAIL RK1 seed 23: no kilometre of road without a roof  [29 m bare]
FAIL RK1 seed 31: no kilometre of road without a roof  [1745 m bare]
FAIL RK1 seed 42: no kilometre of road without a roof  [628 m bare]
```

test_we_shelter, the failing lines:
```
FAIL SH3 body and world agree at the dry spots  [[3558, ["frozen_ship/11: 2 of 4", "glass_garden/3: 2 of 8", "glass_garden/11: 3 of 12", "glass_garden/27: 3 of 4", "mushroom_hollow/3: 3 of 26", "mushroom_hollow/27: 10 of 40", "oracle_cave/3: 9 of 28", "oracle_cave/11: 13 of 40", "oracle_cave/27: 8 of 40", "peat_cuttings/3: 5 of 13", "peat_cuttings/11: 4 of 15", "peat_cuttings/27: 2 of 15", "slot_canyon/3: 11 of 22", "slot_canyon/11: 6 of 25", "slot_canyon/27: 15 of 31", "spore_shrine/3: 14 of 40", "spore_shrine/11: 11 of 40", "spore_shrine/27: 5 of 40", "tor/3: 3 of 14", "tor/11: 3 of 18", "to
```

test_ws5c_one_purse, the failing lines:
```
CHECK FAIL FINE: with the fine and 120 cp the card offers the fine 1. Pay the fine (160 coppers)
```

test_wild_scenic_stand, the failing lines:
```
FAIL ST3 answering_hollow in the saddle  [up true, rode to 0.8 m, down false, '[@interact] Call out into the hollow']
FAIL ST3 horse_poles in the saddle  [up false, rode to 2.8 m, down true, '']
FAIL ST5 horse_poles after a load it stands as it was left  [{ "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2002, \"clear_head\": 1998, \"downs_claim\": 1999, \"fey_luck\": 1998, \"glass_chime\": 2001, \"light_feet\": 1996, \"patience\": 2003, \"quiet_dead\": 2003, \"small_wish\": 1999, \"warm_bones\": 2001, \"safe_passage\": 2004 }", "used": "[\"sc:acorn_bank|deposit\", \"sc:answering_hollow|call\", \"sc:bell_field|ring\", \"sc:chamois_stair|sit\", \"sc:dew_mirror|drink\", \"sc:down_moon|lime\", \"sc:echo_saw|stop\", \"sc:horse_poles|tie\", \"sc:hour_graves|wait\", 
FAIL ST3 sky_drum in the saddle  [up false, rode to 2.8 m, down true, '']
FAIL ST5 sky_drum after a load it stands as it was left  [{ "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2002, \"clear_head\": 1998, \"downs_claim\": 1999, \"fey_luck\": 1998, \"glass_chime\": 2001, \"light_feet\": 1996, \"patience\": 2003, \"quiet_dead\": 2003, \"small_wish\": 1999, \"warm_bones\": 2001, \"safe_passage\": 2004, \"storm_sense\": 2005 }", "used": "[\"sc:sky_drum|question\", \"wc:sc:horse_poles:372_228|reveal\"]", "place": "{  }" } | { "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2002, \"clear_head\": 1998, \"downs_claim\": 1
FAIL ST3 scarecrow_wedding in the saddle  [up false, rode to 2.8 m, down true, '']
FAIL ST5 scarecrow_wedding after a load it stands as it was left  [{ "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2002, \"clear_head\": 1998, \"downs_claim\": 1999, \"fey_luck\": 1998, \"glass_chime\": 2001, \"light_feet\": 1996, \"patience\": 2003, \"quiet_dead\": 2003, \"small_wish\": 1999, \"warm_bones\": 2001, \"safe_passage\": 2004, \"storm_sense\": 2005, \"fair_meeting\": 2005 }", "used": "[\"sc:scarecrow_wedding|toast\", \"wc:sc:sky_drum:245_393|reveal\"]", "place": "{  }" } | { "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2002, \"cl
FAIL ST8 a horse gets up to three in four at the least  [["bell_field", "chamois_stair", "letter_trees", "rose_window", "tuning_field", "echo_saw", "hay_cathedral"]]
test_wild_scenic_stand: 85/93 passed
```

test_rooms_kinds_4, the failing lines:
```
  [FAIL] ROOM polder_hall          1 P open 64 taken 10% uses 3 pieces 4 | mend 1 | loose 1 moved [] left ["table"] # mend: 1 of 1 sets left out: mend it by hand
  [FAIL] ROOM polder_hall          2 P open 64 taken 10% uses 3 pieces 4 | mend 1 | loose 1 moved [] left ["table"] # mend: 1 of 1 sets left out: mend it by hand
  [FAIL] ROOM polder_hall          3 P open 64 taken 10% uses 3 pieces 4 | mend 1 | loose 1 moved [] left ["table"] # mend: 1 of 1 sets left out: mend it by hand
ROOMS_KINDS_SUMMARY part 3 of 4: rooms=77 red=3
```

test_ruler_save, the failing lines:
```
CHECK FAIL RS9: the realm's ruler is the heir by name ["heir_too_small", "Edda of Loriwick", "Rowan Hearthbrook", "Edda of Loriwick"]
CHECK FAIL RS10: a succession by right, in the annals with both names []
CHECK FAIL RS11: saved, loaded, and the heir rules ["", ""]
```

test_settlement_services, the failing lines:
```
FAIL settlement_hamlet_2: stall settlement_hamlet_2_s0 sells iron 22 (Belorgard 28) tools_weapons 48 (Belorgard 48) 
SUMMARY 107/108
```

test_shipped_cache, the failing lines:
```
  [FAIL] [SC04] the default inn finds its file; anything else takes the cold path; the switch turns it off -- inn= other= field= off=
  [FAIL] [SC05] a mod that changes terrain or prefab data misses the shipped files; the shipped data finds them again -- changed 2 files, inn before= mod= back=, data key c86477c7 -> c92b644f
  [FAIL] [SC07] the shipped inn is what its building scripts make today -- dungeon_6b6105642e2532daadc36c2e.bin, built in 7.4 s; STALE: the game shows the old level. Rebake with tools/ci/shipped_cache_check.sh --write
PROD_PERF_SHIPPED_CACHE_SUMMARY: passed=5 failed=3 total=8
```

test_shipped_cache_fresh, the failing lines:
```
  [FAIL] [SF02] the rebaked files equal the shipped ones -- 20 files; STALE, rebake with tools/ci/shipped_cache_check.sh --write: craft_0e282be5ee19ba292d030805.bin shipped but no longer made, craft_15b48b3608a0794f5cb027f2.bin shipped but no longer made, craft_19ee126908c240785d985ae0.bin made but not shipped, craft_26733c6b8aae0c71049aac89.bin made but not shipped, craft_2b6f601fc3254dd96ecbd519.bin shipped but no longer made, craft_2e2ed2d162007684728ff75a.bin made but not shipped, craft_32f82a3f16ec2dc15ed50802.bin shipped but no longer made, craft_3b8e7726853dc34689b3d234.bin shipped but 
PROD_PERF_SHIPPED_CACHE_FRESH_SUMMARY: passed=1 failed=1 total=2
```

test_site_puzzles_by_hand, the failing lines:
```
  [PASS] PH6 s4_site_8 cult_shrine: 4 puzzles, 21 rooms, 9 min -- []  (62952 ms)
  [PASS] PH6 s4_site_9 delve_hold: 3 puzzles, 22 rooms, 8 min -- []  (53755 ms)
  [PASS] PH6 s4_site_10 crypt: 2 puzzles, 14 rooms, 6 min -- []  (31416 ms)
  [PASS] PH6 s4_site_11 beast_nest: 1 puzzles, 3 rooms, 1 min -- []  (9001 ms)
  [PASS] PH6 s4_site_12 blight: 2 puzzles, 9 rooms, 4 min -- []  (38190 ms)
  [PASS] PH6 s5_site_1 dragon_roost: 4 puzzles, 19 rooms, 9 min -- []  (82595 ms)
  [PASS] PH6 s5_site_2 spire: 4 puzzles, 25 rooms, 10 min -- []  (71494 ms)
  [PASS] PH6 s5_site_3 geode: 2 puzzles, 9 rooms, 4 min -- []  (31902 ms)
  [PASS] PH6 s5_site_4 spire: 3 puzzles, 15 rooms, 7 min -- []  (45776 ms)
  [PASS] PH6 s5_site_5 barrow: 3 puzzles, 15 rooms, 4 min -- []  (34960 ms)
  [PASS] PH6 s5_site_6 spire: 3 puzzles, 29 rooms, 10 min -- []  (64880 ms)
  [PASS] PH6 s5_site_7 crypt: 2 puzzles, 14 rooms, 5 min -- []  (30877 ms)
```

test_pointer_rule, the failing lines:
```
  FAIL: PT4 the pause menu over a stall: shut, the stall went with it and the camera has it
  FAIL: PT4 both gone, the camera has it [&"page", &"exchange"]
  FAIL: PT6 the stall: open false, the pointer free true, and the camera's again after it []
POINTER_RULE_SUMMARY: passed=14 failed=3 cut=0
```

test_region_sites, the failing lines:
```
FAIL the same seed and plan give the same sites (digest ae11592c6af0313b; a second design 1661 ms, its site plan 1364.6 ms)
```

test_region_switch, the failing lines:
```
SCRIPT ERROR: Trying to assign invalid previously freed instance.
SCRIPT ERROR: Invalid call. Nonexistent function 'clear' in base 'previously freed'.
SCRIPT ERROR: Trying to assign invalid previously freed instance.
```

test_site_puzzles_by_hand, PH6, seed 6, the failing lines:
```
  [FAIL] PH6 s6_site_7 cult_shrine: 4 puzzles, 23 rooms, 9 min -- ["pz1 history_seal L2 L2R05"] [] (88085 ms)
SUMMARY: 38/39 PASS, 1 FAIL
```

test_town_home_country, the failing lines:
```
FAIL HC3 the room is looked round  [["A well-off house, and they like you to notice. There are 5 of them under this roof, and the bench by the table is worn in as many places.", "A well-off house, and they like you to notice. There are 4 of them under this roof, and the bench by the table is worn in as many places."] ["settlement_hamlet_2_b3: \'[@interact] Look round the room\'", "settlement_hamlet_2_b4: \'[@interact] Look round the room\'", "settlement_hamlet_2_b23: \'[@interact] Look round the room\'"]]
TOWN HOME COUNTRY: 7/8 passed
```

test_town_life_journey, the failing lines:
```
FAIL TJ5a the inn's first page has a row for a bed, shut by day with the reason  [[]]
FAIL TJ5b "A bed for the night" shows the beds and nothing else  [["stake", "call:high", "call:low", "call:seven", "call:duel", "cards", "sleight", "leave"]]
FAIL TJ5c he wakes in his bed and not on the price list: You wake in The Sunken Flagon, warm and dry. Marta is already up, and wants to know if you slept. The sky is grey.
FAIL TJ5 a night's sleep: the player wakes at 20.0 h  [the inn's bed]
FAIL TJ6 at first light the shop is open  [[@interact] Cobb and Daughters (shut: opens at 07:00)]
FAIL TJ7 the keeper greets the player; buy, sell, haggle, odd job  [["act:haggle", "act:gossip", "act:odd_job", "act:break_in", "board:trade", "own:buy:valley:general_shop", "own:lease:valley:general_shop", "own:found:valley", "pride:home", "stand:take:valley", "leave"] | The door is barred. Cobb and Daughters opens at 07:00.]
FAIL TJ8 buying a loaf of trail bread: the purse pays 5, the shelf has one fewer  [150 -> 150 coin, 6 -> 6 on the shelf | []]
FAIL TJ10 a haggle is lost and the card says so
FAIL TJ12 an odd job pays and the keeper warms to the player  [150 -> 150 coin, friendship 0 -> 0 | ]
FAIL TJ17 every business in Belorgard is walked to, opened and used (3 of 7)  [["stable", "temple", "guard_tower"] of ["general_shop", "inn", "smith", "bakery", "stable", "temple", "guard_tower"]]
FAIL TJ18 a theft is caught: the keeper turns cold and the town's book has it  [ | friendship 0 -> 0]
TOWNLIFE JOURNEY: 13/24 passed
```

test_town_market_day, the failing lines:
```
FAIL MD3 the evening before (0.8 h, after 15 nights) the inn's card says who comes
FAIL MD4a market day, 0.8 h: the three who were named stand on the cross, 4 m and more apart  [[]]
TOWN MARKET DAY: 6/8 passed
```

test_town_towns_journey, the failing lines:
```
FAIL TTcA arriving in Varaholt (village, fenfolk) shows 3 notices  [["You are warm again.", "From up here you can see far across the valley.", "Temperate Meadow."]]
SUMMARY 17/18
```

test_troll_signs, the failing lines:
```
  [FAIL] TS4 each stands long enough to be read -- ["The roof over it comes loose!: 0.03 s from 50.03 s; then there stood \'Get clear!\'"]
SUMMARY: 14/15 PASS, 1 FAIL
```

test_talk_named, the failing lines:
```
  [FAIL] TN2 :: somebody steps between as he presses: still her -- ["[@interact] Talk to Orin Hartley", ""]
  [FAIL] TN5 :: somebody steps between as he presses: still her -- ["[@interact] Talk to Wat Goodenough", ""]
SUMMARY 0/0
```

test_text_fit_inn_talk, the failing lines:
```
  FAIL: 1.50 914x514 TI2 0 things said and answered
TEXT_FIT_INN_TALK_SUMMARY: passed=33 failed=1 cut=0
```

test_sleep_frame, the failing lines:
```
FAIL SF1b and the same save, section by section  [0:PLYR/0/notice_feed, 0:PLYR/0/quest_log, 1:PLYR/0/notice_feed, 1:PLYR/0/quest_log, 2:PLYR/0/notice_feed, 2:PLYR/0/quest_log, 3:PLYR/0/notice_feed, 3:PLYR/0/quest_log]
FAIL SF3 no frame of the sleep, the wake, its save or the wait over 100 ms  [sleep 71 ms, wait 181 ms]
SLEEP FRAME: 16/18 passed
```

test_take_over_lord, the failing lines:
```
CHECK FAIL TA09 a lord to the evening ["Fulk of Ashorford", "my lord", 4]
```

test_place_bodies_stand, the failing lines:
```
FAIL BS0 every kind asked for has a place in this country  [11 of 77]
FAIL BS3 wayshrine offer done at the thing, and seen  [0.7 m short, '[@interact] Take a light from the lamp' (his words: 'Leave an offering and trim the lamp (2 copper)') | The moon is nearly full. You make out the Tide-Drifter among the stars, and will know it again. | changed false]
FAIL BS11 wayshrine at a trot the key reins in and asks; the next one sets him down  ['[@interact] Kneel at the wayside shrine' -> '', 0.0 m/s]
FAIL BS11 waterfall_grotto at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the waterfall grotto', 0.0 m/s]
FAIL BS9 waterfall_grotto from the saddle he reads where he is  ['']
FAIL BS11 standing_stones at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the standing stones', 0.0 m/s]
FAIL BS9 standing_stones from the saddle he reads where he is  ['']
FAIL BS11 resonance_spire at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the resonance spire', 0.0 m/s]
FAIL BS9 resonance_spire from the saddle he reads where he is  ['']
FAIL BS4 resonance_spire its people keep their hours  [0 of 1 by day, 0 of 0 at 23:00]
FAIL BS11 windmill at a trot the key reins in and asks; the next one sets him down  ['[@interact] Call at the windmill' -> '[@interact] Dismount at the windmill', 0.0 m/s]
FAIL BS3 shepherd_hut fold done at the thing, and seen  [0.7 m short, '[@interact] Offer to bring the flock in' (his words: 'Help fold the flock (3 copper)') | She tells you where the wolves crossed last night and where the deer lie up. (Shepherd's eye: you know where to look: places near are on your map.) / after dark: She tells you where the wolves crossed last night and where the deer lie up. (Shepherd's eye: you know where to look: places near are on your map.) | changed false]
FAIL BS5 shepherd_hut after a load it stands as it was left  [{ "mo_tale": 0, "did_gift": 2000 } a4ab5df6f26e09b5 | { "did_gift": 2000, "mo_tale": 0, "shelters": 8002 } a4ab5df6f26e09b5 | floor 10.250; its spec occupied { "did": { "gift": 0 }, "tended": false, "laid": false, "looted": false, "cleared": false } { "war": false, "famine": false, "prosperity": 1.0, "years": -1, "season": "autumn" } relief 3257326777 | occupied { "did": { "gift": 0 }, "tended": false, "laid": false, "looted": false, "cleared": false } { "war": false, "famine": false, "prosperity": 1.0, "years": -1, "season": "autum
FAIL BS11 hermit_cottage at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the hermit's cottage', 0.0 m/s]
FAIL BS9 hermit_cottage from the saddle he reads where he is  ['']
FAIL BS11 witch_hut at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the witch's hut', 0.0 m/s]
FAIL BS9 witch_hut from the saddle he reads where he is  ['']
FAIL BS4 witch_hut its people keep their hours  [0 of 1 by day, 0 of 1 at 23:00]
FAIL BS11 gallows_hill at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at gallows hill', 0.0 m/s]
FAIL BS9 gallows_hill from the saddle he reads where he is  ['']
FAIL BS11 battlefield at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the old battlefield', 0.0 m/s]
FAIL BS9 battlefield from the saddle he reads where he is  ['']
test_place_bodies_stand: 88/110 passed
```

test_region_places, the failing lines:
```
FAIL P4 the map page holds them to draw
```

test_overhaul_p6b_live_combat, the failing lines:
```
  [FAIL] [P6B-03] Live 4-slot weapon switching updates RigActor stances & single-pass ViewModel with 0 SubViewports -- archs=["arming_sword", "great_dane_axe", "recurve_bow", "spell_staff"] stances=["shield_guard", "heavy_2h", "bow_draw", "staff_channel"] subviewports=1
PHASE6B_LIVE_COMBAT_SUMMARY: passed=9 failed=1 total=10
```
