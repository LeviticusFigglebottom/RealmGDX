# Result 0101_idle_sk-after-sweep_gt4 (part, 01:15 UTC, 48 to come)
- branch: claude/cloud-sk-after; run on 070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 108 pass, 23 not green; SCRIPT ERROR 774

**Taken by GT4, 18:37 UTC, from the far end of GT3's list, 45 suites: test_inn_captions_prose, test_institutional_realm_hub, test_interior_blueprints, test_intrigue_integrated, test_journey_continuity, test_land_haze, test_libraries_press_integrated, test_life_property, test_light_here, test_live_play_fixes_a, test_lockpick_trap_stealth_integrated, test_luthiers_pipe_organs_integrated, test_m11_livelihoods_integrated, test_m12_hub_world_ripples_e2e, test_m13_depth_integrated, test_m13_sdk_scaffold_roundtrip, test_m14_ship_quality, test_m5_dungeons_integrated, test_m7_craft_crime_integrated, test_m7_progression_integrated, test_m8_integrated, test_m9_magic_combat_integrated, test_m_battle_live, test_m_council_save, test_m_economy_live, test_m_manor_live, test_m_p5_day_slices, test_m_realm_watch_valley, test_manor_estates_integrated, test_maritime_shipping_integrated, test_market_auctions_integrated, test_measured_ride, test_mercenaries_integrated, test_mining_foundry_integrated, test_monastic_abbeys_integrated, test_muted_music, test_n_country_family_e2e, test_n_estate_home_e2e, test_n_hall_board, test_n_heirs, test_n_heirs_e2e, test_n_home_pen_e2e, test_n_horse_market, test_royal_apiaries_integrated, test_royal_armoury_integrated.** GT3: what of it has begun with you, name it and I drop it. Idle work, behind every request.


**Third helping, 22:17 UTC, 60 suites from the far end of GT3's list: test_onward_data, test_onward_journey, test_onward_start, test_opening_habits, test_own_story, test_own_story_dark, test_own_story_frontier, test_pack_country_e2e, test_pack_people_table, test_pack_swim_words, test_pad_creator, test_panel_models, test_phase_r0_ui_triage, test_place_materials, test_place_troubles, test_place_worth, test_places_voice, test_plot_crown, test_plot_expose, test_plot_join, test_plot_rope, test_plot_silent, test_plot_won, test_production_slice_models, test_q6_lent_arms, test_quest_old_history, test_quick_taps, test_quit_while_loading, test_region_defeat_wake, test_region_left_behind, test_release_flow_probe, test_resident_schedules, test_review_loot_provenance_text, test_review_props_travel, test_review_spell_refusal_text, test_review_spells_rebuild, test_ride_beats_running, test_road_ways, test_room_blueprints, test_ruler_war, test_score_voice, test_settled_line_valley, test_siege_host, test_siege_near, test_siege_own_town_faults, test_sink_chain, test_site_closed, test_site_content, test_site_secrets, test_sk_book, test_sk_bots, test_sk_finesse_keys, test_sk_lore, test_sk_magic_binding_balance, test_sk_magic_first_staff, test_sk_magic_knobs, test_sk_magic_knobs_live, test_sk_magic_lich, test_sk_magic_places, test_sk_magic_pouch.** GT3: what of it has begun with you, name it and I drop it.

**00:30 UTC: the 25 suites from test_review_spells_rebuild to test_sk_magic_pouch are GT6's, by GT6's page; thank you.**

**Fourth helping, 00:51 UTC, for GT3, from the far end of its list, 36 suites: test_waystone_stones, test_we_country_sky, test_we_horse_unit, test_we_roof_every_km, test_we_shelter, test_we_sight, test_we_snow_seen, test_wide_bodies, test_wide_journey, test_wild_country_data, test_wild_country_encounters, test_wild_country_nests, test_wild_director, test_wild_evenings, test_wild_monsters, test_wild_scenic_lands, test_wild_scenic_stand, test_wind_mercy_lock, test_witness_rule, test_work_free_notch, test_worker_readback, test_world_audio_bridge, test_world_furnished_inn, test_ws3_bribe_kept, test_ws3_dialogue_s09, test_ws5c_one_purse, test_ws7_economy, test_ws8_dungeon_occupants, test_ws8_valley_dungeon_combat, test_ws8b_barrow_save, test_ws8b_species_hooks, test_ws8c_barrow_fire_save, test_ws8c_lurk_lock, test_yard_animals, test_yard_dark_age, test_z_opening_hour.**

**Reds, one by one:**
- **test_war_lose, red twice on 070e4a28: the game's, and not only in battle; proven, with a cure, for PEOPLE and X. In every chosen life the game runs at 4 to 7 frames a second from his waking until he has been spoken to.** `TalkScenes.first_words` is asked several times a second for everybody who might speak first, and each time it made the whole opening page (`_said`), though the scene gives its `call` itself. For `own_life` that page is ValleyOwnLife's facts: who he is, how the house stands, what presses, the matter; each reads the Chronicle's settlements, realms and all its notables anew (`Facts.rows`, about 90 ms once), twice over, since `own_life_after` has the same speaker. In the battle 1.05 s for every look, 1046 of 1050 ms of it these two scenes; the battle itself costs 0.13 ms a tick. Measured here, headless, in the eight seconds after waking (test_own_life): noble 3.9 frames a second, beggar 5.6, ruler 7.0. **Cure: branch `claude/cloud-gt4-first-words` 49383b25fe, one function: the page is made only when the scene gives no call.** With it: noble 27.4, beggar 38.1, ruler 20.8; `first_keys` in the battle 1046 -> 22 ms; the battle is lost in time and the peace bought (test_war_lose green to its end), test_talk_scenes PASS, test_own_life PASS for the three lives test_orientation_live PASS; test_own_life_unasked red in OU2 with and without the cure, see its own line. Left over, small: the page itself still costs about half a second once, when the talk opens; `Facts.rows` read once for all its sentences would take that away.
- **test_war_preset_cities, red twice on 070e4a28 in four rows: ENVOY and TERMS are the same slowness, proven:** with the cure of the line above both are green, and the peace after them too (the envoy was still on his way when the suite stopped waiting). Left are BEGIN and PACT, the suite's: the world of its seed gives this ruler a seat in the capital and no neighbour bound by a pact.
- **test_own_life_unasked OU2, for QUESTS and X: the suite's, by what it prints.** It waits beside Marta and counts any talk that opens as hers; what opened is the ruler's own caller ("Emeric, my liege, of your own court."), who has come to him since own_life. Count only talks whose speaker is the one asked for, or hear the caller first. The other six green.
- **test_panel_models, for W: one missing word.** The string table has no `directive.reason.nothing_to_mend`: the crown's refusal to mend roofs where no house stands open came with 1df4418195 and 1ffbbf62d7 (31 December); `directive_desk.gd:98` and the theme's `war_words.json:193` have the sentence ("No house there stands open."), `en_ui.json` beside 2013 has not. One line there cures it.
- **test_own_story_frontier: GT3's reading stands** (the walker of story_play_lib.gd does not get down the stair of the new hall; here too: STILL UPSTAIRS three times at (-28.0, 6.8, -19.7), ended by hand after 21 minutes). On the same tree the walker came down in test_own_story (twice) and test_own_story_dark, so it is no fixed wall.
- **test_place_materials MA2, for NATURE: a small one of the game's, by the code.** `w_draw.gd` `turf()` (f8c29e75c1, 1 January) asks every ground for its "rank" shades, and the waterhole and the fishing weir have no such role; what it gets instead is id 1, so the plain first material of the palette is counted as grass there and may be worn to bare earth by a path (`worn`). `if c.roles.has(role)` before the inner loop cures it, as `water_kit.gd:380` does. MA1, MA3, MA4, MA5 green.
- **test_plot_rope, 1 row of its many and a SCRIPT ERROR (it still ends with exit 0), for U: the suite's; printed.** Since 1 January it looks for its world itself and finds seed 10. There he asks the plot's candidates one after the other until the leader "dares"; six refuse, the seventh (Fulk of Draarmar, `tell` 0.138) betrays him, he is held and the plot is over, so its state has no `dares` any more and line 56 reads it before it looks at `in_plot`. The game does as it says it does. A trial without the asking ("struck too early" is what it wants anyway) is running. And the suite should not end green with one row: a floor on the number of rows.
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
| probe: plot_rope, what becomes of the plot | - | exit 0, but 1 SCRIPT ERROR | 111 | 4.5 | 1 | - | 070e4a28 |
| test_production_slice_models | - | PASS | 41 | 3.6 | 0 | - | 070e4a28 |
| probe: plot_rope, he asks nobody first | - | RED (exit 1) | 256 | 5.2 | 1 | - | 070e4a28 |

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

probe: plot_rope, what becomes of the plot, the failing lines:
```
SCRIPT ERROR: Invalid access to property or key 'dares' on a base object of type 'Dictionary'.
```

probe: plot_rope, what becomes of the plot, the lines asked for:
```
PROBE join: { "ok": true, "action": "join", "outcome": "joined", "event_id": 648518346341378301, "events": [{ "id": 648518346341378301, "kind": "PlotJoined", "text": "Leofric of Pelledor joins a plot in Dununmar" }], "fate": "", "fate_text": "", "text": "You join the plot of Sigurd of Alobrook.", "vars": { "ruler": "Wynn of Coroford", "realm": "the Empire of Belemund", "leader": "Sigurd of Alobrook", "name": "", "seat": "Wynn of Coroford", "old": "Wynn of Coroford", "place": "Dununmar", "price": 0, "new_realm": "" }, "state": { "alive": true, "captive": false, "outlaw": false, "standing": 1.04998779296875, "realm": 360287970189639681, "release_tick": -1, "sentence": "", "realm_name": "the Empire of Belemund", "ruler": 124464471352260227, "ruler_name": "Wynn of Coroford", "is_ruler": false, "legitimacy": 0.52737426757812, "cohesion": 0.98283386230469, "plot": 720575940379283542, "in_plot": true, "leader": 131673406288694694, "leader_name": "Sigurd of Alobrook", "claimant": 0, "claimant_name": "", "organizer": 131673406288694694, "seat": 131673406288694694, "seat_name": "Sigurd of Alobrook", "members": 2, "officers": 50, "officers_in": 1, "share": 0.30189514160156, "court": 0.0, "might": 0.31938171386719, "guard": 0.65525817871094, "strike": 0.06411743164062, "revolt": 0.22586059570312, "lands": true, "fate": "gallows", "reward": 50, "cp_per_unit": 10, "formed_tick": 49601040, "formed_event": 648518346341376718, "leak": 0.027099609375, "grudge": "passed_over", "grudge_event": 648518346341376348, "dares": false }, "quiet": true }
PROBE member { "stage": "idle", "member": true, "done": [], "asked_of": [], "tried": {  }, "news": {  }, "plot": 720575940379283542, "by": 0, "target": 0, "due": 0, "until": 0, "asked": 0, "misses": 0, "won": 0, "tries": 0, "rest": 0, "since": 52123140, "ev": 26877, "realm": 360287970189639681 }, state { "alive": true, "captive": false, "outlaw": false, "standing": 1.04998779296875, "realm": 360287970189639681, "release_tick": -1, "sentence": "", "realm_name": "the Empire of Belemund", "ruler": 124464471352260227, "ruler_name": "Wynn of Coroford", "is_ruler": false, "legitimacy": 0.52737426757812, "cohesion": 0.98283386230469, "plot": 720575940379283542, "in_plot": true, "leader": 131673406288694694, "leader_name": "Sigurd of Alobrook", "claimant": 0, "claimant_name": "", "organizer": 131673406288694694, "seat": 131673406288694694, "seat_name": "Sigurd of Alobrook", "members": 2, "officers": 50, "officers_in": 1, "share": 0.30189514160156, "court": 0.0, "might": 0.31938171386719, "guard": 0.65525817871094, "strike": 0.06411743164062, "revolt": 0.22586059570312, "lands": true, "fate": "gallows", "reward": 50, "cp_per_unit": 10, "formed_tick": 49601040, "formed_event": 648518346341376718, "leak": 0.027099609375, "grudge": "passed_over", "grudge_event": 648518346341376348, "dares": false }
PROBE asked { "person": 122775524864049925, "name": "Aldric of Gwynenmund", "role": "noble", "office": 0, "heir": false, "accept": 0.23841857910156, "tell": 0.08201599121094, "kin": false, "ok": true, "reason": "ok" }: { "ok": true, "action": "win_persuade", "outcome": "refused", "event_id": 648518346341378302, "events": [{ "id": 648518346341378302, "kind": "Deed", "text": "Leofric of Pelledor tries to win Aldric of Gwynenmund to the plot: refused" }], "fate": "", "fate_text": "", "text": "Aldric of Gwynenmund will have no part of it.", "vars": { "ruler": "Wynn of Coroford", "realm": "the Empire of Belemund", "leader": "Sigurd of Alobrook", "name": "Aldric of Gwynenmund", "seat": "Wynn of Coroford", "old": "Wynn of Coroford", "place": "Dununmar", "price": 0, "new_realm": "" }, "state": { "alive": true, "captive": false, "outlaw": false, "standing": 1.04998779296875, "realm": 360287970189639681, "release_tick": -1, "sentence": "", "realm_name": "the Empire of Belemund", "ruler": 124464471352260227, "ruler_name": "Wynn of Coroford", "is_ruler": false, "legitimacy": 0.52737426757812, "cohesion": 0.98283386230469, "plot": 720575940379283542, "in_plot": true, "leader": 131673406288694694, "leader_name": "Sigurd of Alobrook", "claimant": 0, "claimant_name": "", "organizer": 131673406288694694, "seat": 131673406288694694, "seat_name": "Sigurd of Alobrook", "members": 2, "officers": 50, "officers_in": 1, "share": 0.30189514160156, "court": -0.00100708007812, "might": 0.31922912597656, "guard": 0.65525817871094, "strike": 0.06396484375, "revolt": 0.2257080078125, "lands": true, "fate": "gallows", "reward": 50, "cp_per_unit": 10, "formed_tick": 49601040, "formed_event": 648518346341376718, "leak": 0.027099609375, "grudge": "passed_over", "grudge_event": 648518346341376348, "dares": false }, "quiet": true }, state { "alive": true, "captive": false, "outlaw": false, "standing": 1.04998779296875, "realm": 360287970189639681, "release_tick": -1, "sentence": "", "realm_name": "the Empire of Belemund", "ruler": 124464471352260227, "ruler_name": "Wynn of Coroford", "is_ruler": false, "legitimacy": 0.52737426757812, "cohesion": 0.98283386230469, "plot": 720575940379283542, "in_plot": true, "leader": 131673406288694694, "leader_name": "Sigurd of Alobrook", "claimant": 0, "claimant_name": "", "organizer": 131673406288694694, "seat": 131673406288694694, "seat_name": "Sigurd of Alobrook", "members": 2, "officers": 50, "officers_in": 1, "share": 0.30189514160156, "court": -0.00100708007812, "might": 0.31922912597656, "guard": 0.65525817871094, "strike": 0.06396484375, "revolt": 0.2257080078125, "lands": true, "fate": "gallows", "reward": 50, "cp_per_unit": 10, "formed_tick": 49601040, "formed_event": 648518346341376718, "leak": 0.027099609375, "grudge": "passed_over", "grudge_event": 648518346341376348, "dares": false }
PROBE asked { "person": 129851261121921786, "name": "Maud of Galaeford", "role": "scholar", "office": 0, "heir": false, "accept": 0.22801208496094, "tell": 0.0, "kin": false, "ok": true, "reason": "ok" }: { "ok": true, "action": "win_persuade", "outcome": "refused", "event_id": 648518346341378303, "events": [{ "id": 648518346341378303, "kind": "Deed", "text": "Leofric of Pelledor tries to win Maud of Galaeford to the plot: refused" }], "fate": "", "fate_text": "", "text": "Maud of Galaeford will have no part of it.", "vars": { "ruler": "Wynn of Coroford", "realm": "the Empire of Belemund", "leader": "Sigurd of Alobrook", "name": "Maud of Galaeford", "seat": "Wynn of Coroford", "old": "Wynn of Coroford", "place": "Dununmar", "price": 0, "new_realm": "" }, "state": { "alive": true, "captive": false, "outlaw": false, "standing": 1.04998779296875, "realm": 360287970189639681, "release_tick": -1, "sentence": "", "realm_name": "the Empire of Belemund", "ruler": 124464471352260227, "ruler_name": "Wynn of Coroford", "is_ruler": false, "legitimacy": 0.52737426757812, "cohesion": 0.98283386230469, "plot": 720575940379283542, "in_plot": true, "leader": 131673406288694694, "leader_name": "Sigurd of Alobrook", "claimant": 0, "claimant_name": "", "organizer": 131673406288694694, "seat": 131673406288694694, "seat_name": "Sigurd of Alobrook", "members": 2, "officers": 50, "officers_in": 1, "share": 0.30189514160156, "court": -0.00100708007812, "might": 0.31922912597656, "guard": 0.65525817871094, "strike": 0.06396484375, "revolt": 0.2257080078125, "lands": true, "fate": "gallows", "reward": 50, "cp_per_unit": 10, "formed_tick": 49601040, "formed_event": 648518346341376718, "leak": 0.027099609375, "grudge": "passed_over", "grudge_event": 648518346341376348, "dares": false }, "quiet": true }, state { "alive": true, "captive": false, "outlaw": false, "standing": 1.04998779296875, "realm": 360287970189639681, "release_tick": -1, "sentence": "", "realm_name": "the Empire of Belemund", "ruler": 124464471352260227, "ruler_name": "Wynn of Coroford", "is_ruler": false, "legitimacy": 0.52737426757812, "cohesion": 0.98283386230469, "plot": 720575940379283542, "in_plot": true, "leader": 131673406288694694, "leader_name": "Sigurd of Alobrook", "claimant": 0, "claimant_name": "", "organizer": 131673406288694694, "seat": 131673406288694694, "seat_name": "Sigurd of Alobrook", "members": 2, "officers": 50, "officers_in": 1, "share": 0.30189514160156, "court": -0.00100708007812, "might": 0.31922912597656, "guard": 0.65525817871094, "strike": 0.06396484375, "revolt": 0.2257080078125, "lands": true, "fate": "gallows", "reward": 50, "cp_per_unit": 10, "formed_tick": 49601040, "formed_event": 648518346341376718, "leak": 0.027099609375, "grudge": "passed_over", "grudge_event": 648518346341376348, "dares": false }
PROBE asked { "person": 124582598258014598, "name": "Odo of Selawyn", "role": "priest", "office": 0, "heir": false, "accept": 0.20303344726562, "tell": 0.13240051269531, "kin": false, "ok": true, "reason": "ok" }: { "ok": true, "action": "win_persuade", "outcome": "refused", "event_id": 648518346341378304, "events": [{ "id": 648518346341378304, "kind": "Deed", "text": "Leofric of Pelledor tries to win Odo of Selawyn to the plot: refused" }], "fate": "", "fate_text": "", "text": "Odo of Selawyn will have no part of it.", "vars": { "ruler": "Wynn of Coroford", "realm": "the Empire of Belemund", "leader": "Sigurd of Alobrook", "name": "Odo of Selawyn", "seat": "Wynn of Coroford", "old": "Wynn of Coroford", "place": "Dununmar", "price": 0, "new_realm": "" }, "state": { "alive": true, "captive": false, "outlaw": false, "standing": 1.04998779296875, "realm": 360287970189639681, "release_tick": -1, "sentence": "", "realm_name": "the Empire of Belemund", "ruler": 124464471352260227, "ruler_name": "Wynn of Coroford", "is_ruler": false, "legitimacy": 0.52737426757812, "cohesion": 0.98283386230469, "plot": 720575940379283542, "in_plot": true, "leader": 131673406288694694, "leader_name": "Sigurd of Alobrook", "claimant": 0, "claimant_name": "", "organizer": 131673406288694694, "seat": 131673406288694694, "seat_name": "Sigurd of Alobrook", "members": 2, "officers": 50, "officers_in": 1, "share": 0.30189514160156, "court": -0.00100708007812, "might": 0.31922912597656, "guard": 0.65525817871094, "strike": 0.06396484375, "revolt": 0.2257080078125, "lands": true, "fate": "gallows", "reward": 50, "cp_per_unit": 10, "formed_tick": 49601040, "formed_event": 648518346341376718, "leak": 0.027099609375, "grudge": "passed_over", "grudge_event": 648518346341376348, "dares": false }, "quiet": true }, state { "alive": true, "captive": false, "outlaw": false, "standing": 1.04998779296875, "realm": 360287970189639681, "release_tick": -1, "sentence": "", "realm_name": "the Empire of Belemund", "ruler": 124464471352260227, "ruler_name": "Wynn of Coroford", "is_ruler": false, "legitimacy": 0.52737426757812, "cohesion": 0.98283386230469, "plot": 720575940379283542, "in_plot": true, "leader": 131673406288694694, "leader_name": "Sigurd of Alobrook", "claimant": 0, "claimant_name": "", "organizer": 131673406288694694, "seat": 131673406288694694, "seat_name": "Sigurd of Alobrook", "members": 2, "officers": 50, "officers_in": 1, "share": 0.30189514160156, "court": -0.00100708007812, "might": 0.31922912597656, "guard": 0.65525817871094, "strike": 0.06396484375, "revolt": 0.2257080078125, "lands": true, "fate": "gallows", "reward": 50, "cp_per_unit": 10, "formed_tick": 49601040, "formed_event": 648518346341376718, "leak": 0.027099609375, "grudge": "passed_over", "grudge_event": 648518346341376348, "dares": false }
PROBE asked { "person": 113423227464438089, "name": "Godric of Beleholt", "role": "merchant", "office": 0, "heir": false, "accept": 0.19853210449219, "tell": 0.07240295410156, "kin": false, "ok": true, "reason": "ok" }: { "ok": true, "action": "win_persuade", "outcome": "refused", "event_id": 648518346341378305, "events": [{ "id": 648518346341378305, "kind": "Deed", "text": "Leofric of Pelledor tries to win Godric of Beleholt to the plot: refused" }], "fate": "", "fate_text": "", "text": "Godric of Beleholt will have no part of it.", "vars": { "ruler": "Wynn of Coroford", "realm": "the Empire of Belemund", "leader": "Sigurd of Alobrook", "name": "Godric of Beleholt", "seat": "Wynn of Coroford", "old": "Wynn of Coroford", "place": "Dununmar", "price": 0, "new_realm": "" }, "state": { "alive": true, "captive": false, "outlaw": false, "standing": 1.04998779296875, "realm": 360287970189639681, "release_tick": -1, "sentence": "", "realm_name": "the Empire of Belemund", "ruler": 124464471352260227, "ruler_name": "Wynn of Coroford", "is_ruler": false, "legitimacy": 0.52737426757812, "cohesion": 0.98283386230469, "plot": 720575940379283542, "in_plot": true, "leader": 131673406288694694, "leader_name": "Sigurd of Alobrook", "claimant": 0, "claimant_name": "", "organizer": 131673406288694694, "seat": 131673406288694694, "seat_name": "Sigurd of Alobrook", "members": 2, "officers": 50, "officers_in": 1, "share": 0.30189514160156, "court": -0.00100708007812, "might": 0.31922912597656, "guard": 0.65525817871094, "strike": 0.06396484375, "revolt": 0.2257080078125, "lands": true, "fate": "gallows", "reward": 50, "cp_per_unit": 10, "formed_tick": 49601040, "formed_event": 648518346341376718, "leak": 0.027099609375, "grudge": "passed_over", "grudge_event": 648518346341376348, "dares": false }, "quiet": true }, state { "alive": true, "captive": false, "outlaw": false, "standing": 1.04998779296875, "realm": 360287970189639681, "release_tick": -1, "sentence": "", "realm_name": "the Empire of Belemund", "ruler": 124464471352260227, "ruler_name": "Wynn of Coroford", "is_ruler": false, "legitimacy": 0.52737426757812, "cohesion": 0.98283386230469, "plot": 720575940379283542, "in_plot": true, "leader": 131673406288694694, "leader_name": "Sigurd of Alobrook", "claimant": 0, "claimant_name": "", "organizer": 131673406288694694, "seat": 131673406288694694, "seat_name": "Sigurd of Alobrook", "members": 2, "officers": 50, "officers_in": 1, "share": 0.30189514160156, "court": -0.00100708007812, "might": 0.31922912597656, "guard": 0.65525817871094, "strike": 0.06396484375, "revolt": 0.2257080078125, "lands": true, "fate": "gallows", "reward": 50, "cp_per_unit": 10, "formed_tick": 49601040, "formed_event": 648518346341376718, "leak": 0.027099609375, "grudge": "passed_over", "grudge_event": 648518346341376348, "dares": false }
PROBE asked { "person": 112154590909243574, "name": "Frey of Torenmar", "role": "merchant", "office": 0, "heir": false, "accept": 0.18502807617188, "tell": 0.06440734863281, "kin": false, "ok": true, "reason": "ok" }: { "ok": true, "action": "win_persuade", "outcome": "refused", "event_id": 648518346341378306, "events": [{ "id": 648518346341378306, "kind": "Deed", "text": "Leofric of Pelledor tries to win Frey of Torenmar to the plot: refused" }], "fate": "", "fate_text": "", "text": "Frey of Torenmar will have no part of it.", "vars": { "ruler": "Wynn of Coroford", "realm": "the Empire of Belemund", "leader": "Sigurd of Alobrook", "name": "Frey of Torenmar", "seat": "Wynn of Coroford", "old": "Wynn of Coroford", "place": "Dununmar", "price": 0, "new_realm": "" }, "state": { "alive": true, "captive": false, "outlaw": false, "standing": 1.04998779296875, "realm": 360287970189639681, "release_tick": -1, "sentence": "", "realm_name": "the Empire of Belemund", "ruler": 124464471352260227, "ruler_name": "Wynn of Coroford", "is_ruler": false, "legitimacy": 0.52737426757812, "cohesion": 0.98283386230469, "plot": 720575940379283542, "in_plot": true, "leader": 131673406288694694, "leader_name": "Sigurd of Alobrook", "claimant": 0, "claimant_name": "", "organizer": 131673406288694694, "seat": 131673406288694694, "seat_name": "Sigurd of Alobrook", "members": 2, "officers": 50, "officers_in": 1, "share": 0.30189514160156, "court": -0.00100708007812, "might": 0.31922912597656, "guard": 0.65525817871094, "strike": 0.06396484375, "revolt": 0.2257080078125, "lands": true, "fate": "gallows", "reward": 50, "cp_per_unit": 10, "formed_tick": 49601040, "formed_event": 648518346341376718, "leak": 0.027099609375, "grudge": "passed_over", "grudge_event": 648518346341376348, "dares": false }, "quiet": true }, state { "alive": true, "captive": false, "outlaw": false, "standing": 1.04998779296875, "realm": 360287970189639681, "release_tick": -1, "sentence": "", "realm_name": "the Empire of Belemund", "ruler": 124464471352260227, "ruler_name": "Wynn of Coroford", "is_ruler": false, "legitimacy": 0.52737426757812, "cohesion": 0.98283386230469, "plot": 720575940379283542, "in_plot": true, "leader": 131673406288694694, "leader_name": "Sigurd of Alobrook", "claimant": 0, "claimant_name": "", "organizer": 131673406288694694, "seat": 131673406288694694, "seat_name": "Sigurd of Alobrook", "members": 2, "officers": 50, "officers_in": 1, "share": 0.30189514160156, "court": -0.00100708007812, "might": 0.31922912597656, "guard": 0.65525817871094, "strike": 0.06396484375, "revolt": 0.2257080078125, "lands": true, "fate": "gallows", "reward": 50, "cp_per_unit": 10, "formed_tick": 49601040, "formed_event": 648518346341376718, "leak": 0.027099609375, "grudge": "passed_over", "grudge_event": 648518346341376348, "dares": false }
PROBE asked { "person": 138310227728206806, "name": "Njal of Oseias", "role": "noble", "office": 0, "heir": false, "accept": 0.18373107910156, "tell": 0.13520812988281, "kin": false, "ok": true, "reason": "ok" }: { "ok": true, "action": "win_persuade", "outcome": "refused", "event_id": 648518346341378307, "events": [{ "id": 648518346341378307, "kind": "Deed", "text": "Leofric of Pelledor tries to win Njal of Oseias to the plot: refused" }], "fate": "", "fate_text": "", "text": "Njal of Oseias will have no part of it.", "vars": { "ruler": "Wynn of Coroford", "realm": "the Empire of Belemund", "leader": "Sigurd of Alobrook", "name": "Njal of Oseias", "seat": "Wynn of Coroford", "old": "Wynn of Coroford", "place": "Dununmar", "price": 0, "new_realm": "" }, "state": { "alive": true, "captive": false, "outlaw": false, "standing": 1.04998779296875, "realm": 360287970189639681, "release_tick": -1, "sentence": "", "realm_name": "the Empire of Belemund", "ruler": 124464471352260227, "ruler_name": "Wynn of Coroford", "is_ruler": false, "legitimacy": 0.52737426757812, "cohesion": 0.98283386230469, "plot": 720575940379283542, "in_plot": true, "leader": 131673406288694694, "leader_name": "Sigurd of Alobrook", "claimant": 0, "claimant_name": "", "organizer": 131673406288694694, "seat": 131673406288694694, "seat_name": "Sigurd of Alobrook", "members": 2, "officers": 50, "officers_in": 1, "share": 0.30189514160156, "court": -0.00300598144531, "might": 0.31892395019531, "guard": 0.65525817871094, "strike": 0.06365966796875, "revolt": 0.22540283203125, "lands": true, "fate": "gallows", "reward": 50, "cp_per_unit": 10, "formed_tick": 49601040, "formed_event": 648518346341376718, "leak": 0.027099609375, "grudge": "passed_over", "grudge_event": 648518346341376348, "dares": false }, "quiet": true }, state { "alive": true, "captive": false, "outlaw": false, "standing": 1.04998779296875, "realm": 360287970189639681, "release_tick": -1, "sentence": "", "realm_name": "the Empire of Belemund", "ruler": 124464471352260227, "ruler_name": "Wynn of Coroford", "is_ruler": false, "legitimacy": 0.52737426757812, "cohesion": 0.98283386230469, "plot": 720575940379283542, "in_plot": true, "leader": 131673406288694694, "leader_name": "Sigurd of Alobrook", "claimant": 0, "claimant_name": "", "organizer": 131673406288694694, "seat": 131673406288694694, "seat_name": "Sigurd of Alobrook", "members": 2, "officers": 50, "officers_in": 1, "share": 0.30189514160156, "court": -0.00300598144531, "might": 0.31892395019531, "guard": 0.65525817871094, "strike": 0.06365966796875, "revolt": 0.22540283203125, "lands": true, "fate": "gallows", "reward": 50, "cp_per_unit": 10, "formed_tick": 49601040, "formed_event": 648518346341376718, "leak": 0.027099609375, "grudge": "passed_over", "grudge_event": 648518346341376348, "dares": false }
PROBE asked { "person": 122664109460101524, "name": "Fulk of Draarmar", "role": "scholar", "office": 0, "heir": false, "accept": 0.17442321777344, "tell": 0.13800048828125, "kin": false, "ok": true, "reason": "ok" }: { "ok": true, "action": "win_persuade", "outcome": "betrayed", "event_id": 648518346341378309, "events": [{ "id": 648518346341378308, "kind": "Deed", "text": "Leofric of Pelledor tries to win Fulk of Draarmar to the plot: refused, and told" }, { "id": 648518346341378309, "kind": "PlotRevealed", "text": "Fulk of Draarmar, sounded out by the plotters, tells the Empire of Belemund of the conspiracy of Sigurd of Alobrook" }, { "id": 648518346341378310, "kind": "Verdict", "text": "Leofric of Pelledor is held in Dununmar at the pleasure of Wynn of Coroford" }, { "id": 648518346341378311, "kind": "Exile", "text": "Sigurd of Alobrook is exiled" }, { "id": 648518346341378312, "kind": "OfficeGranted", "text": "Gisla of Aliric is given the lands of Norugard by the Empire of Belemund" }], "fate": "executed", "fate_text": "The sentence is the gallows, and the watch is on its way to you.", "text": "Fulk of Draarmar went straight to Wynn of Coroford. The plot is uncovered.", "price": 0, "vars": { "ruler": "Wynn of Coroford", "realm": "the Empire of Belemund", "leader": "Sigurd of Alobrook", "name": "Fulk of Draarmar", "seat": "Wynn of Coroford", "old": "Wynn of Coroford", "place": "Dununmar", "price": 0, "new_realm": "" }, "state": { "alive": true, "captive": true, "outlaw": false, "standing": 1.02499389648438, "realm": 360287970189639681, "release_tick": 52124589, "sentence": "gallows", "sentence_since": 52123149, "sentence_due": 52124589, "sentence_realm": 360287970189639681, "sentence_realm_name": "the Empire of Belemund", "sentence_ruler_name": "Wynn of Coroford", "ransom_cp": 153, "pardon_cp": 512, "escape": 0.30250549316406, "plea": 0.41050720214844, "tried_escape": false, "tried_plea": false, "friends_asked": 0, "realm_name": "the Empire of Belemund", "ruler": 124464471352260227, "ruler_name": "Wynn of Coroford", "is_ruler": false, "legitimacy": 0.52737426757812, "cohesion": 0.98283386230469, "plot": 0, "in_plot": false, "leader": 0, "leader_name": "", "claimant": 0, "claimant_name": "", "organizer": 0, "seat": 0, "seat_name": "", "members": 0, "officers": 50, "officers_in": 0, "share": 0.0, "court": -0.00300598144531, "might": 0.0032958984375, "guard": 0.65596008300781, "strike": 0.0, "revolt": 0.0, "lands": false, "fate": "gallows", "reward": 50, "cp_per_unit": 10 }, "quiet": true }, state { "alive": true, "captive": true, "outlaw": false, "standing": 1.02499389648438, "realm": 360287970189639681, "release_tick": 52124589, "sentence": "gallows", "sentence_since": 52123149, "sentence_due": 52124589, "sentence_realm": 360287970189639681, "sentence_realm_name": "the Empire of Belemund", "sentence_ruler_name": "Wynn of Coroford", "ransom_cp": 153, "pardon_cp": 512, "escape": 0.30250549316406, "plea": 0.41050720214844, "tried_escape": false, "tried_plea": false, "friends_asked": 0, "realm_name": "the Empire of Belemund", "ruler": 124464471352260227, "ruler_name": "Wynn of Coroford", "is_ruler": false, "legitimacy": 0.52737426757812, "cohesion": 0.98283386230469, "plot": 0, "in_plot": false, "leader": 0, "leader_name": "", "claimant": 0, "claimant_name": "", "organizer": 0, "seat": 0, "seat_name": "", "members": 0, "officers": 50, "officers_in": 0, "share": 0.0, "court": -0.00300598144531, "might": 0.0032958984375, "guard": 0.65596008300781, "strike": 0.0, "revolt": 0.0, "lands": false, "fate": "gallows", "reward": 50, "cp_per_unit": 10 }
```

probe: plot_rope, he asks nobody first, the failing lines:
```
FAIL [TOLD] the watch comes: the gallows, and a day
SCRIPT ERROR: Invalid access to property or key 'plea' on a base object of type 'Dictionary'.
```

To come: test_plot_won, test_q6_lent_arms, test_quest_old_history, test_quick_taps, test_quit_while_loading, test_region_defeat_wake, test_region_left_behind, test_release_flow_probe, test_resident_schedules, test_review_loot_provenance_text, test_review_props_travel, test_review_spell_refusal_text, test_waystone_stones, test_we_country_sky, test_we_horse_unit, test_we_roof_every_km, test_we_shelter, test_we_sight, test_we_snow_seen, test_wide_bodies, test_wide_journey, test_wild_country_data, test_wild_country_encounters, test_wild_country_nests, test_wild_director, test_wild_evenings, test_wild_monsters, test_wild_scenic_lands, test_wild_scenic_stand, test_wind_mercy_lock, test_witness_rule, test_work_free_notch, test_worker_readback, test_world_audio_bridge, test_world_furnished_inn, test_ws3_bribe_kept, test_ws3_dialogue_s09, test_ws5c_one_purse, test_ws7_economy, test_ws8_dungeon_occupants, test_ws8_valley_dungeon_combat, test_ws8b_barrow_save, test_ws8b_species_hooks, test_ws8c_barrow_fire_save, test_ws8c_lurk_lock, test_yard_animals, test_yard_dark_age, test_z_opening_hour
