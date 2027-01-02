# Result 0101_idle_sk-after-sweep_gt4 (part, 00:17 UTC, 54 to come)
- branch: claude/cloud-sk-after; run on 070e4a28, cures, firstwords; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 108 pass, 27 not green; SCRIPT ERROR 773

**Taken by GT4, 18:37 UTC, from the far end of GT3's list, 45 suites: test_inn_captions_prose, test_institutional_realm_hub, test_interior_blueprints, test_intrigue_integrated, test_journey_continuity, test_land_haze, test_libraries_press_integrated, test_life_property, test_light_here, test_live_play_fixes_a, test_lockpick_trap_stealth_integrated, test_luthiers_pipe_organs_integrated, test_m11_livelihoods_integrated, test_m12_hub_world_ripples_e2e, test_m13_depth_integrated, test_m13_sdk_scaffold_roundtrip, test_m14_ship_quality, test_m5_dungeons_integrated, test_m7_craft_crime_integrated, test_m7_progression_integrated, test_m8_integrated, test_m9_magic_combat_integrated, test_m_battle_live, test_m_council_save, test_m_economy_live, test_m_manor_live, test_m_p5_day_slices, test_m_realm_watch_valley, test_manor_estates_integrated, test_maritime_shipping_integrated, test_market_auctions_integrated, test_measured_ride, test_mercenaries_integrated, test_mining_foundry_integrated, test_monastic_abbeys_integrated, test_muted_music, test_n_country_family_e2e, test_n_estate_home_e2e, test_n_hall_board, test_n_heirs, test_n_heirs_e2e, test_n_home_pen_e2e, test_n_horse_market, test_royal_apiaries_integrated, test_royal_armoury_integrated.** GT3: what of it has begun with you, name it and I drop it. Idle work, behind every request.


**Third helping, 22:17 UTC, 60 suites from the far end of GT3's list: test_onward_data, test_onward_journey, test_onward_start, test_opening_habits, test_own_story, test_own_story_dark, test_own_story_frontier, test_pack_country_e2e, test_pack_people_table, test_pack_swim_words, test_pad_creator, test_panel_models, test_phase_r0_ui_triage, test_place_materials, test_place_troubles, test_place_worth, test_places_voice, test_plot_crown, test_plot_expose, test_plot_join, test_plot_rope, test_plot_silent, test_plot_won, test_production_slice_models, test_q6_lent_arms, test_quest_old_history, test_quick_taps, test_quit_while_loading, test_region_defeat_wake, test_region_left_behind, test_release_flow_probe, test_resident_schedules, test_review_loot_provenance_text, test_review_props_travel, test_review_spell_refusal_text, test_review_spells_rebuild, test_ride_beats_running, test_road_ways, test_room_blueprints, test_ruler_war, test_score_voice, test_settled_line_valley, test_siege_host, test_siege_near, test_siege_own_town_faults, test_sink_chain, test_site_closed, test_site_content, test_site_secrets, test_sk_book, test_sk_bots, test_sk_finesse_keys, test_sk_lore, test_sk_magic_binding_balance, test_sk_magic_first_staff, test_sk_magic_knobs, test_sk_magic_knobs_live, test_sk_magic_lich, test_sk_magic_places, test_sk_magic_pouch.** GT3: what of it has begun with you, name it and I drop it.

**Reds, one by one:**
- **test_war_lose, red twice on 070e4a28: the game's, and not only in battle; proven, with a cure, for PEOPLE and X. In every chosen life the game runs at 4 to 7 frames a second from his waking until he has been spoken to.** `TalkScenes.first_words` is asked several times a second for everybody who might speak first, and each time it made the whole opening page (`_said`), though the scene gives its `call` itself. For `own_life` that page is ValleyOwnLife's facts: who he is, how the house stands, what presses, the matter; each reads the Chronicle's settlements, realms and all its notables anew (`Facts.rows`, about 90 ms once), twice over, since `own_life_after` has the same speaker. In the battle 1.05 s for every look, 1046 of 1050 ms of it these two scenes; the battle itself costs 0.13 ms a tick. Measured here, headless, in the eight seconds after waking (test_own_life): noble 3.9 frames a second, beggar 5.6, ruler 7.0. **Cure: branch `claude/cloud-gt4-first-words` 49383b25fe, one function: the page is made only when the scene gives no call.** With it: noble 27.4, beggar 38.1, ruler 20.8; `first_keys` in the battle 1046 -> 22 ms; the battle is lost in time and the peace bought (test_war_lose green to its end), test_talk_scenes PASS, test_own_life PASS for the three lives (orientation_live and own_life_unasked follow here). Left over, small: the page itself still costs about half a second once, when the talk opens; `Facts.rows` read once for all its sentences would take that away.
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
| probe: onward, the first line let go | - | RED (exit 1) | 514 | 5.1 | 0 | - | 070e4a28 |
| probe: war_lose on 2b, what a frame costs | - | PASS | 371 | 4.9 | 0 | - | cures |
| probe: war_lose, whose cost | - | RED (exit 1) | 3 | 0 | 1 | - | 070e4a28 |
| probe: war_lose on 2b, whose cost | - | RED (exit 1) | 3 | 0 | 1 | - | cures |
| probe: war_lose, what a frame costs | - | RED (exit 1) | 710 | 5.1 | 0 | - | 070e4a28 |
| test_war_preset_cities (again) | - | RED (exit 1) | 512 | 5.3 | 0 | - | 070e4a28 |
| probe: war_lose on 2b, whose cost (2) | - | PASS | 389 | 4.9 | 0 | - | cures |
| test_onward_start | - | PASS | 60 | 3.6 | 0 | - | 070e4a28 |
| test_opening_habits | - | PASS | 59 | 3.6 | 0 | - | 070e4a28 |
| probe: war_lose, whose cost (2) | - | RED (exit 1) | 745 | 5.2 | 0 | - | 070e4a28 |
| test_own_story | - | PASS | 487 | 5.8 | 0 | - | 070e4a28 |
| probe: war_lose, whose first words | - | RED (exit 1) | 623 | 5.1 | 0 | - | 070e4a28 |
| test_own_story_dark | - | PASS | 442 | 5.7 | 0 | - | 070e4a28 |
| probe: own life noble, frames | - | PASS | 219 | 5.3 | 0 | - | 070e4a28 |
| probe: war_lose with the cure, whose first words | - | PASS | 399 | 5.2 | 0 | - | firstwords |
| probe: own life noble with the cure, frames | - | PASS | 213 | 5.3 | 0 | - | firstwords |
| probe: own life beggar, frames | - | PASS | 213 | 5.3 | 0 | - | 070e4a28 |
| probe: own life beggar with the cure, frames | - | PASS | 204 | 5.3 | 0 | - | firstwords |
| probe: own life ruler, frames | - | PASS | 207 | 5.5 | 0 | - | 070e4a28 |
| probe: own life ruler with the cure, frames | - | PASS | 198 | 5.3 | 0 | - | firstwords |
| probe: test_talk_scenes with the cure | - | PASS | 204 | 6.0 | 0 | - | firstwords |
| probe: test_war_lose with the cure | - | PASS | 438 | 5.4 | 0 | - | firstwords |
| probe: test_own_life with the cure | - | PASS | 191 | 5.2 | 0 | - | firstwords |
| probe: test_own_life_unasked with the cure | - | RED (exit 1) | 231 | 5.1 | 0 | - | firstwords |
| probe: test_war_preset_cities with the cure | - | RED (exit 1) | 345 | 4.9 | 0 | - | firstwords |
| probe: test_orientation_live with the cure | - | PASS | 351 | 5.5 | 0 | - | firstwords |
| probe: test_own_life_unasked without the cure | - | RED (exit 1) | 234 | 5.1 | 0 | - | 070e4a28 |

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

probe: onward, the first line let go, the failing lines:
```
FAIL OJ7 a townsman speaks of it in an ordinary talk
test_onward_journey: 13/14 passed
```

probe: onward, the first line let go, the lines asked for:
```
PASS OJ0 New Journey through the wizard by clicks boots the valley
PASS OJ1 the first day is his own
PASS OJ13 the first thread is of this kind of world, where the world has one of its own  ['lamp' in a world of []]
PASS OJ2 'lamp' waits by a road near him, told once, on the map  [35 m off at (1.4, 2.25, -50.55); HUD '[@interact] Look at the oil on the stones'; sign ["Lamp oil on the stones by the road, still wet, and a scorched rag."], on screen 1]
PASS OJ3 the choice leads on to a place he has not found, and the journal has it  [ask -> { "id": "wp:hillfort", "title": "the hillfort", "dist": 230, "dir": "west" }, { "row": "The Lamp on the Hill" }]
PASS OJ4 F5 and F9 in the middle bring back the same thread  [spoiled true, 0.00 m off]
PASS OJ12 a thread that promises a light on the hill shows one, after dark only, at the place it leads to
PASS OJ5 at the place the second choice ends it and changes something  [{ "ok": true, "id": "lamp", "choice": "hood", "before": "open", "after": "done" } (evening true, d2 23:10) end hooded; { "money": 123, "hour": 2876940, "boons": 0, "found": 0, "hooks": 0 } -> { "money": 123, "hour": 2877060, "boons": 1, "found": 3, "hooks": 0 }]
FAIL OJ7 a townsman speaks of it in an ordinary talk
PASS OJ6 the next day somebody in town tells of it and points on  [{ "ok": true, "id": "lamp", "choice": "pie" }, purse 116 -> 116 |  to say thank you," says Old Sefa. "Eleven! One had a pie." She has brought you some of the pie. "I looked at every one of them, mind. In case." And there's a satchel lying in the ditch by the mill | ]
PASS OJ8 the next day's thread is another one on another road, one a day  [{ "lamp": 1997, "strap": 1998 } ["north_quarry_road", "west_bridge_mill"]]
PASS OJ9 a load after the end leaves it ended  [purse 116 -> 116]
PASS OJ10 no slip in the words  [[]]
PASS OJ11 no SCRIPT ERROR  [[]]
test_onward_journey: 13/14 passed
```

probe: war_lose on 2b, what a frame costs, the lines asked for:
```
PROBE frame: process 78.1 ms, physics 6.6 ms, nav 0.0 ms, fps 2, nodes 12965, physics objects 1, pairs 3; battle ticks 14, 0.13 ms each, worst 0.1 ms; time_scale 1.00
PROBE 0 s real, sim 27.9 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 7, "1": 23 } | Slice of 212 vs 737: 7 vs 23 here. Down or fled: 0 / 0 | he at (-21.0, 3.0, -22.0)
PROBE frame: process 1254.7 ms, physics 3.7 ms, nav 0.0 ms, fps 14, nodes 13657, physics objects 1, pairs 3; battle ticks 284, 0.15 ms each, worst 4.2 ms; time_scale 1.00
PROBE 15 s real, sim 40.4 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 7, "1": 23 } | Slice of 212 vs 737: 7 vs 23 here. Down or fled: 0 / 0 | he at (-21.0, 3.0, -22.0)
PROBE frame: process 45.8 ms, physics 4.8 ms, nav 0.0 ms, fps 28, nodes 14622, physics objects 25, pairs 3; battle ticks 674, 0.15 ms each, worst 4.3 ms; time_scale 1.00
PROBE 30 s real, sim 55.5 s, { "a": 0, "b": 0, "dead": 1, "fled": 0, "0": 6, "1": 23 } | Slice of 212 vs 737: 7 vs 23 here. Down or fled: 1 / 0 | he at (-21.0, 3.0, -22.0)
PROBE frame: process 62.5 ms, physics 7.9 ms, nav 0.0 ms, fps 27, nodes 14856, physics objects 27, pairs 3; battle ticks 1044, 0.16 ms each, worst 4.3 ms; time_scale 1.00
PROBE 46 s real, sim 69.8 s, { "a": 0, "b": 0, "dead": 3, "fled": 0, "0": 4, "1": 23 } | Slice of 212 vs 737: 7 vs 23 here. Down or fled: 3 / 0 | he at (-21.0, 3.0, -22.0)
```

probe: war_lose, whose cost, the failing lines:
```
SCRIPT ERROR: Parse Error: Could not resolve class "res://tests/war/test_war_campaign_journey_probe.gd".
```

probe: war_lose on 2b, whose cost, the failing lines:
```
SCRIPT ERROR: Parse Error: Could not resolve class "res://tests/war/test_war_campaign_journey_probe.gd".
```

probe: war_lose, what a frame costs, the failing lines:
```
FAIL [LOSE] with no setup, by the crown chosen on New Journey: the battle before his own door is lost, and the end is told there  ({  })
```

probe: war_lose, what a frame costs, the lines asked for:
```
PROBE frame: process 60.9 ms, physics 3.8 ms, nav 0.0 ms, fps 8, nodes 12067, physics objects 1, pairs 3; battle ticks 14, 0.12 ms each, worst 0.1 ms; time_scale 1.00
PROBE 0 s real, sim 38.0 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 6, "1": 21 } | In sight: 6 of our 174, 21 of their 590. Down or fled: 0 of ours, 0 of theirs | he at (-21.0, 3.0, -22.0)
PROBE frame: process 2553.6 ms, physics 3.4 ms, nav 0.0 ms, fps 3, nodes 12067, physics objects 2, pairs 3; battle ticks 44, 0.13 ms each, worst 0.3 ms; time_scale 1.00
PROBE 21 s real, sim 39.7 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 6, "1": 21 } | In sight: 6 of our 174, 21 of their 590. Down or fled: 0 of ours, 0 of theirs | he at (-21.0, 3.0, -22.0)
PROBE frame: process 2238.7 ms, physics 3.0 ms, nav 0.0 ms, fps 3, nodes 12122, physics objects 1, pairs 3; battle ticks 64, 0.13 ms each, worst 0.3 ms; time_scale 1.00
PROBE 39 s real, sim 40.7 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 6, "1": 21 } | In sight: 6 of our 174, 21 of their 590. Down or fled: 0 of ours, 0 of theirs | he at (-21.0, 3.0, -22.0)
PROBE frame: process 2263.6 ms, physics 3.3 ms, nav 0.0 ms, fps 3, nodes 12122, physics objects 1, pairs 3; battle ticks 84, 0.13 ms each, worst 0.3 ms; time_scale 1.00
PROBE 54 s real, sim 41.9 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 6, "1": 21 } | In sight: 6 of our 174, 21 of their 590. Down or fled: 0 of ours, 0 of theirs | he at (-21.0, 3.0, -22.0)
PROBE frame: process 2057.0 ms, physics 3.4 ms, nav 0.0 ms, fps 3, nodes 12116, physics objects 1, pairs 3; battle ticks 104, 0.13 ms each, worst 0.3 ms; time_scale 1.00
PROBE 70 s real, sim 43.1 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 6, "1": 21 } | In sight: 6 of our 174, 21 of their 590. Down or fled: 0 of ours, 0 of theirs | he at (-21.0, 3.0, -22.0)
PROBE frame: process 88.3 ms, physics 3.1 ms, nav 0.0 ms, fps 1, nodes 12161, physics objects 1, pairs 3; battle ticks 124, 0.13 ms each, worst 0.6 ms; time_scale 1.00
PROBE 85 s real, sim 44.2 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 6, "1": 21 } | In sight: 6 of our 174, 21 of their 590. Down or fled: 0 of ours, 0 of theirs | he at (-21.0, 3.0, -22.0)
PROBE frame: process 2188.7 ms, physics 3.1 ms, nav 0.0 ms, fps 3, nodes 12155, physics objects 1, pairs 3; battle ticks 154, 0.13 ms each, worst 0.6 ms; time_scale 1.00
PROBE 107 s real, sim 45.9 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 6, "1": 21 } | In sight: 6 of our 174, 21 of their 590. Down or fled: 0 of ours, 0 of theirs | he at (-21.0, 3.0, -22.0)
```

test_war_preset_cities (again), the failing lines:
```
FAIL [CITIES] BEGIN: the ruler lives away from the capital, the card said so, and the journey begins in that town  (walked town 216172782113783818, capital 216172782113783818)
FAIL [CITIES] PACT: the neighbour bound by a pact is refused in words that say what can be done  ([])
FAIL [CITIES] ENVOY: their envoy walks up to the ruler, and the interact key opens the terms  (prompt '', set out 45 m off, alone true, opened by itself false, card '', state 'coming', pending ["terms"])
FAIL [CITIES] TERMS: after the battle a card offers terms that end the war  ( [])
```

probe: war_lose on 2b, whose cost (2), the lines asked for:
```
PROBE frame: process 95.5 ms, physics 40.8 ms, nav 0.0 ms, fps 5, nodes 11838, physics objects 1, pairs 3; battle ticks 14, 0.42 ms each, worst 4.1 ms; time_scale 1.00
PROBE 0 s real, sim 29.6 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 7, "1": 23 } | Slice of 212 vs 737: 7 vs 23 here. Down or fled: 0 / 0 | he at (-21.0, 3.0, -22.0)
PROBE cost 21.7 ms by 1 of res://scenes/valley/living_valley.gd _process
PROBE cost 2.0 ms by 1 of res://scenes/valley/valley_hud.gd _process
PROBE cost 1.3 ms by 1 of res://world/region/region_pager.gd _process
PROBE cost 0.8 ms by 1 of res://actors/player/rig_actor.gd _physics_process
PROBE cost 0.6 ms by 4 of  _process
PROBE cost 0.4 ms by 1 of res://actors/player/player_controller.gd _process
PROBE cost 0.4 ms by 2 of res://ui/notice_toast_bar.gd _process
PROBE cost 0.2 ms by 1 of res://actors/player/player_controller.gd _physics_process
PROBE cost 0.1 ms by 1 of res://scenes/valley/n/valley_family.gd _physics_process
PROBE frame: process 62.9 ms, physics 5.6 ms, nav 0.0 ms, fps 23, nodes 13224, physics objects 30, pairs 3; battle ticks 295, 0.19 ms each, worst 4.2 ms; time_scale 1.00
PROBE 15 s real, sim 42.2 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 7, "1": 23 } | Slice of 212 vs 737: 7 vs 23 here. Down or fled: 0 / 0 | he at (-21.0, 3.0, -22.0)
PROBE cost 19.5 ms by 1 of res://scenes/valley/living_valley.gd _process
PROBE cost 6.1 ms by 1 of res://world/region/region_pager.gd _process
PROBE cost 1.0 ms by 1 of res://scenes/valley/valley_hud.gd _process
PROBE cost 0.8 ms by 1 of res://actors/player/rig_actor.gd _physics_process
PROBE cost 0.6 ms by 4 of  _process
PROBE cost 0.4 ms by 1 of res://actors/player/player_controller.gd _process
PROBE cost 0.3 ms by 2 of res://ui/notice_toast_bar.gd _process
PROBE cost 0.2 ms by 1 of res://actors/player/player_controller.gd _physics_process
PROBE cost 0.1 ms by 1 of res://scenes/valley/n/valley_family.gd _physics_process
PROBE frame: process 43.8 ms, physics 5.1 ms, nav 0.0 ms, fps 25, nodes 14588, physics objects 26, pairs 3; battle ticks 656, 0.17 ms each, worst 4.2 ms; time_scale 1.00
PROBE 31 s real, sim 57.1 s, { "a": 0, "b": 0, "dead": 2, "fled": 0, "0": 5, "1": 23 } | Slice of 212 vs 737: 7 vs 23 here. Down or fled: 2 / 0 | he at (-21.0, 3.0, -22.0)
PROBE cost 20.4 ms by 1 of res://scenes/valley/living_valley.gd _process
PROBE cost 1.4 ms by 1 of res://scenes/valley/valley_hud.gd _process
PROBE cost 1.1 ms by 1 of res://world/region/region_pager.gd _process
PROBE cost 0.8 ms by 1 of res://actors/player/rig_actor.gd _physics_process
PROBE cost 0.6 ms by 4 of  _process
PROBE cost 0.5 ms by 1 of res://actors/player/player_controller.gd _process
PROBE cost 0.3 ms by 2 of res://ui/notice_toast_bar.gd _process
PROBE cost 0.2 ms by 1 of res://actors/player/player_controller.gd _physics_process
PROBE cost 0.1 ms by 1 of res://scenes/valley/n/valley_family.gd _physics_process
PROBE frame: process 51.2 ms, physics 7.0 ms, nav 0.0 ms, fps 28, nodes 14819, physics objects 26, pairs 3; battle ticks 1037, 0.17 ms each, worst 4.2 ms; time_scale 1.00
PROBE 46 s real, sim 71.7 s, { "a": 0, "b": 0, "dead": 3, "fled": 0, "0": 4, "1": 23 } | Slice of 212 vs 737: 7 vs 23 here. Down or fled: 3 / 0 | he at (-21.0, 3.0, -22.0)
```

probe: war_lose, whose cost (2), the failing lines:
```
FAIL [LOSE] with no setup, by the crown chosen on New Journey: the battle before his own door is lost, and the end is told there  ({  })
```

probe: war_lose, whose cost (2), the lines asked for:
```
PROBE frame: process 128.9 ms, physics 3.5 ms, nav 0.0 ms, fps 4, nodes 12235, physics objects 1, pairs 3; battle ticks 14, 0.16 ms each, worst 0.3 ms; time_scale 1.00
PROBE 0 s real, sim 38.5 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 6, "1": 21 } | In sight: 6 of our 174, 21 of their 590. Down or fled: 0 of ours, 0 of theirs | he at (-21.0, 3.0, -22.0)
PROBE cost 1108.2 ms by 1 of res://scenes/valley/valley_talk.gd _process
PROBE cost 1069.6 ms by 1 of res://world/settlement/settlement_talk.gd _process
PROBE cost 14.0 ms by 1 of res://scenes/valley/living_valley.gd _process
PROBE cost 10.4 ms by 1 of res://scenes/valley/valley_hud.gd _process
PROBE cost 2.4 ms by 1 of res://world/region/region_pager.gd _process
PROBE cost 0.9 ms by 1 of res://actors/player/rig_actor.gd _physics_process
PROBE cost 0.5 ms by 5 of  _process
PROBE cost 0.5 ms by 1 of res://actors/player/player_controller.gd _process
PROBE cost 0.3 ms by 1 of res://world/pois/bodies/poi_body_stand.gd _process
PROBE frame: process 2318.0 ms, physics 2.9 ms, nav 0.0 ms, fps 3, nodes 12231, physics objects 2, pairs 3; battle ticks 45, 0.13 ms each, worst 0.3 ms; time_scale 1.00
PROBE 21 s real, sim 40.1 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 6, "1": 21 } | In sight: 6 of our 174, 21 of their 590. Down or fled: 0 of ours, 0 of theirs | he at (-21.0, 3.0, -22.0)
PROBE cost 22.6 ms by 1 of res://scenes/valley/living_valley.gd _process
PROBE cost 2.4 ms by 1 of res://scenes/valley/valley_hud.gd _process
PROBE cost 1.1 ms by 1 of res://actors/player/rig_actor.gd _physics_process
PROBE cost 1.0 ms by 1 of res://world/region/region_pager.gd _process
PROBE cost 0.5 ms by 5 of  _process
PROBE cost 0.4 ms by 1 of res://actors/player/player_controller.gd _process
PROBE cost 0.2 ms by 1 of res://world/pois/bodies/poi_body_stand.gd _process
PROBE cost 0.2 ms by 1 of res://scenes/valley/flagon_door.gd _process
PROBE cost 0.2 ms by 1 of res://scenes/valley/n/valley_family.gd _physics_process
PROBE frame: process 2313.0 ms, physics 4.3 ms, nav 0.0 ms, fps 3, nodes 12286, physics objects 1, pairs 3; battle ticks 66, 0.13 ms each, worst 0.3 ms; time_scale 1.00
PROBE 40 s real, sim 41.2 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 6, "1": 21 } | In sight: 6 of our 174, 21 of their 590. Down or fled: 0 of ours, 0 of theirs | he at (-21.0, 3.0, -22.0)
PROBE cost 18.2 ms by 1 of res://scenes/valley/living_valley.gd _process
PROBE cost 2.4 ms by 1 of res://world/region/region_pager.gd _process
PROBE cost 1.9 ms by 1 of res://scenes/valley/valley_hud.gd _process
PROBE cost 0.8 ms by 1 of res://actors/player/rig_actor.gd _physics_process
PROBE cost 0.6 ms by 5 of  _process
PROBE cost 0.4 ms by 1 of res://actors/player/player_controller.gd _process
PROBE cost 0.2 ms by 1 of res://world/pois/bodies/poi_body_stand.gd _process
PROBE cost 0.2 ms by 1 of res://scenes/valley/flagon_door.gd _physics_process
PROBE cost 0.2 ms by 1 of res://scenes/valley/flagon_door.gd _process
PROBE frame: process 2555.6 ms, physics 5.5 ms, nav 0.0 ms, fps 3, nodes 12286, physics objects 1, pairs 3; battle ticks 87, 0.13 ms each, worst 0.3 ms; time_scale 1.00
PROBE 57 s real, sim 42.5 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 6, "1": 21 } | In sight: 6 of our 174, 21 of their 590. Down or fled: 0 of ours, 0 of theirs | he at (-21.0, 3.0, -22.0)
PROBE cost 32.9 ms by 1 of res://scenes/valley/living_valley.gd _process
PROBE cost 2.2 ms by 1 of res://scenes/valley/valley_hud.gd _process
PROBE cost 1.9 ms by 1 of res://actors/player/rig_actor.gd _physics_process
PROBE cost 1.1 ms by 1 of res://world/region/region_pager.gd _process
PROBE cost 0.7 ms by 5 of  _process
PROBE cost 0.5 ms by 1 of res://actors/player/player_controller.gd _process
PROBE cost 0.3 ms by 1 of res://scenes/valley/flagon_door.gd _process
PROBE cost 0.2 ms by 1 of res://world/pois/bodies/poi_body_stand.gd _process
PROBE cost 0.2 ms by 1 of res://scenes/valley/n/valley_family.gd _physics_process
PROBE frame: process 2654.9 ms, physics 4.0 ms, nav 0.0 ms, fps 3, nodes 12280, physics objects 1, pairs 3; battle ticks 108, 0.13 ms each, worst 0.3 ms; time_scale 1.00
PROBE 73 s real, sim 43.6 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 6, "1": 21 } | In sight: 6 of our 174, 21 of their 590. Down or fled: 0 of ours, 0 of theirs | he at (-21.0, 3.0, -22.0)
PROBE cost 23.3 ms by 1 of res://scenes/valley/living_valley.gd _process
PROBE cost 4.0 ms by 1 of res://scenes/valley/valley_hud.gd _process
PROBE cost 2.4 ms by 1 of res://world/region/region_pager.gd _process
PROBE cost 1.1 ms by 1 of res://actors/player/rig_actor.gd _physics_process
PROBE cost 0.6 ms by 5 of  _process
PROBE cost 0.4 ms by 1 of res://actors/player/player_controller.gd _process
PROBE cost 0.2 ms by 1 of res://world/pois/bodies/poi_body_stand.gd _process
PROBE cost 0.2 ms by 1 of res://actors/player/player_controller.gd _physics_process
PROBE cost 0.2 ms by 1 of res://scenes/valley/flagon_door.gd _process
PROBE frame: process 2352.8 ms, physics 3.9 ms, nav 0.0 ms, fps 3, nodes 12325, physics objects 1, pairs 3; battle ticks 129, 0.14 ms each, worst 0.6 ms; time_scale 1.00
PROBE 92 s real, sim 44.9 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 6, "1": 21 } | In sight: 6 of our 174, 21 of their 590. Down or fled: 0 of ours, 0 of theirs | he at (-21.0, 3.0, -22.0)
```

probe: war_lose, whose first words, the failing lines:
```
FAIL [LOSE] with no setup, by the crown chosen on New Journey: the battle before his own door is lost, and the end is told there  ({  })
```

probe: war_lose, whose first words, the lines asked for:
```
PROBE frame: process 827.9 ms, physics 4.0 ms, nav 0.0 ms, fps 8, nodes 12036, physics objects 1, pairs 3; battle ticks 14, 0.11 ms each, worst 0.1 ms; time_scale 1.00
PROBE 0 s real, sim 38.4 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 6, "1": 21 } | In sight: 6 of our 174, 21 of their 590. Down or fled: 0 of ours, 0 of theirs | he at (-21.0, 3.0, -22.0)
PROBE first_keys 1045.8 ms; hero { "pos": (-20.6, 3.063769, -21.65), "fwd": (0.997599, 0.0, -0.069248) }
PROBE doc example who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms none; says {  }
PROBE doc howe_berend who howe_berend: first_words 0.1 ms, owner 0.0 ms none; says {  }
PROBE doc howe_berend_rest who howe_berend: first_words 0.0 ms, owner 0.0 ms none; says {  }
PROBE doc howe_berend_slain who howe_berend: first_words 0.0 ms, owner 0.0 ms none; says {  }
PROBE doc own_life who own_life_caller: first_words 510.1 ms, owner 0.0 ms res://scenes/valley/x/valley_own_life.gd; says { "scene": "own_life", "call": "You\'re awake, my liege. The
PROBE doc own_life_after who own_life_caller: first_words 520.0 ms, owner 0.0 ms res://scenes/valley/x/valley_own_life.gd; says { "scene": "own_life", "call": "You\'re awake, my liege. The
PROBE doc wilkin_aldric who ser_aldric: first_words 0.2 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_home_marta who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_hurt_maud who maud_harrow: first_words 0.1 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_hurt_torwald who torwald_reed: first_words 0.1 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta who marta_quillfeather: first_words 0.6 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_asks who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_crag who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_found who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_sergeant who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_watching who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_maud who maud_harrow: first_words 0.1 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_shut_in who wilkin: first_words 0.3 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says { "scene": "wilkin_shut_in", "call": "Who\'s that?", "how": 
PROBE live own_life 7.8 ms -> true, when 
PROBE live own_life_again 3.7 ms -> true, when 
PROBE cost 15.5 ms by 1 of res://scenes/valley/living_valley.gd _process
PROBE cost 11.1 ms by 1 of res://scenes/valley/valley_hud.gd _process
PROBE cost 2.4 ms by 1 of res://world/region/region_pager.gd _process
PROBE cost 0.9 ms by 1 of res://actors/player/rig_actor.gd _physics_process
PROBE cost 0.8 ms by 1 of res://actors/player/player_controller.gd _physics_process
PROBE cost 0.6 ms by 4 of  _process
PROBE cost 0.4 ms by 1 of res://actors/player/player_controller.gd _process
PROBE cost 0.2 ms by 1 of res://world/pois/bodies/poi_body_stand.gd _process
PROBE cost 0.2 ms by 1 of res://scenes/valley/flagon_door.gd _process
PROBE frame: process 1116.4 ms, physics 3.3 ms, nav 0.0 ms, fps 3, nodes 12091, physics objects 1, pairs 3; battle ticks 65, 0.11 ms each, worst 0.1 ms; time_scale 1.00
PROBE 19 s real, sim 41.0 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 6, "1": 21 } | In sight: 6 of our 174, 21 of their 590. Down or fled: 0 of ours, 0 of theirs | he at (-21.0, 3.0, -22.0)
PROBE first_keys 1094.4 ms; hero { "pos": (-20.6, 3.063769, -21.65), "fwd": (0.997599, 0.0, -0.069248) }
PROBE doc example who marta_quillfeather: first_words 0.6 ms, owner 0.0 ms none; says {  }
PROBE doc howe_berend who howe_berend: first_words 0.1 ms, owner 0.0 ms none; says {  }
PROBE doc howe_berend_rest who howe_berend: first_words 0.0 ms, owner 0.0 ms none; says {  }
PROBE doc howe_berend_slain who howe_berend: first_words 0.0 ms, owner 0.0 ms none; says {  }
PROBE doc own_life who own_life_caller: first_words 533.7 ms, owner 0.0 ms res://scenes/valley/x/valley_own_life.gd; says { "scene": "own_life", "call": "You\'re awake, my liege. The
PROBE doc own_life_after who own_life_caller: first_words 535.6 ms, owner 0.0 ms res://scenes/valley/x/valley_own_life.gd; says { "scene": "own_life", "call": "You\'re awake, my liege. The
PROBE doc wilkin_aldric who ser_aldric: first_words 0.3 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_home_marta who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_hurt_maud who maud_harrow: first_words 0.1 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_hurt_torwald who torwald_reed: first_words 0.1 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_asks who marta_quillfeather: first_words 0.6 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_crag who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_found who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_sergeant who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_watching who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_maud who maud_harrow: first_words 0.1 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_shut_in who wilkin: first_words 0.3 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says { "scene": "wilkin_shut_in", "call": "Who\'s that?", "how": 
PROBE live own_life 8.2 ms -> true, when 
PROBE live own_life_again 4.7 ms -> true, when 
PROBE cost 26.1 ms by 1 of res://scenes/valley/living_valley.gd _process
PROBE cost 3.2 ms by 1 of res://scenes/valley/valley_hud.gd _process
PROBE cost 2.4 ms by 1 of res://world/region/region_pager.gd _process
PROBE cost 0.9 ms by 1 of res://actors/player/rig_actor.gd _physics_process
PROBE cost 0.6 ms by 4 of  _process
PROBE cost 0.4 ms by 1 of res://actors/player/player_controller.gd _process
PROBE cost 0.2 ms by 1 of res://world/pois/bodies/poi_body_stand.gd _process
PROBE cost 0.2 ms by 1 of res://actors/player/player_controller.gd _physics_process
PROBE cost 0.2 ms by 1 of res://scenes/valley/flagon_door.gd _process
PROBE frame: process 1138.5 ms, physics 4.1 ms, nav 0.0 ms, fps 3, nodes 12085, physics objects 1, pairs 3; battle ticks 106, 0.11 ms each, worst 0.2 ms; time_scale 1.00
PROBE 38 s real, sim 43.3 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 6, "1": 21 } | In sight: 6 of our 174, 21 of their 590. Down or fled: 0 of ours, 0 of theirs | he at (-21.0, 3.0, -22.0)
PROBE first_keys 1063.8 ms; hero { "pos": (-20.6, 3.063769, -21.65), "fwd": (0.997599, 0.0, -0.069248) }
PROBE doc example who marta_quillfeather: first_words 0.4 ms, owner 0.0 ms none; says {  }
PROBE doc howe_berend who howe_berend: first_words 0.1 ms, owner 0.0 ms none; says {  }
PROBE doc howe_berend_rest who howe_berend: first_words 0.0 ms, owner 0.0 ms none; says {  }
PROBE doc howe_berend_slain who howe_berend: first_words 0.0 ms, owner 0.0 ms none; says {  }
PROBE doc own_life who own_life_caller: first_words 527.1 ms, owner 0.0 ms res://scenes/valley/x/valley_own_life.gd; says { "scene": "own_life", "call": "You\'re awake, my liege. The
PROBE doc own_life_after who own_life_caller: first_words 526.4 ms, owner 0.0 ms res://scenes/valley/x/valley_own_life.gd; says { "scene": "own_life", "call": "You\'re awake, my liege. The
PROBE doc wilkin_aldric who ser_aldric: first_words 0.1 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_home_marta who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_hurt_maud who maud_harrow: first_words 0.1 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_hurt_torwald who torwald_reed: first_words 0.1 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_asks who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_crag who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_found who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_sergeant who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_watching who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_maud who maud_harrow: first_words 0.1 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_shut_in who wilkin: first_words 0.3 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says { "scene": "wilkin_shut_in", "call": "Who\'s that?", "how": 
PROBE live own_life 7.7 ms -> true, when 
PROBE live own_life_again 3.7 ms -> true, when 
PROBE cost 23.0 ms by 1 of res://scenes/valley/living_valley.gd _process
PROBE cost 2.3 ms by 1 of res://world/region/region_pager.gd _process
PROBE cost 1.9 ms by 1 of res://scenes/valley/valley_hud.gd _process
PROBE cost 0.9 ms by 1 of res://actors/player/rig_actor.gd _physics_process
PROBE cost 0.5 ms by 4 of  _process
PROBE cost 0.4 ms by 1 of res://actors/player/player_controller.gd _process
PROBE cost 0.3 ms by 1 of res://world/pois/bodies/poi_body_stand.gd _process
PROBE cost 0.2 ms by 1 of res://scenes/valley/n/valley_family.gd _physics_process
PROBE cost 0.2 ms by 1 of res://scenes/valley/flagon_door.gd _process
PROBE frame: process 1093.5 ms, physics 4.2 ms, nav 0.0 ms, fps 3, nodes 12130, physics objects 1, pairs 3; battle ticks 137, 0.12 ms each, worst 0.4 ms; time_scale 1.00
PROBE 53 s real, sim 45.1 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 6, "1": 21 } | In sight: 6 of our 174, 21 of their 590. Down or fled: 0 of ours, 0 of theirs | he at (-21.0, 3.0, -22.0)
PROBE first_keys 1152.7 ms; hero { "pos": (-20.6, 3.063769, -21.65), "fwd": (0.997599, 0.0, -0.069248) }
PROBE doc example who marta_quillfeather: first_words 0.7 ms, owner 0.0 ms none; says {  }
PROBE doc howe_berend who howe_berend: first_words 0.1 ms, owner 0.0 ms none; says {  }
PROBE doc howe_berend_rest who howe_berend: first_words 0.0 ms, owner 0.0 ms none; says {  }
PROBE doc howe_berend_slain who howe_berend: first_words 0.0 ms, owner 0.0 ms none; says {  }
PROBE doc own_life who own_life_caller: first_words 564.6 ms, owner 0.0 ms res://scenes/valley/x/valley_own_life.gd; says { "scene": "own_life", "call": "You\'re awake, my liege. The
PROBE doc own_life_after who own_life_caller: first_words 588.5 ms, owner 0.0 ms res://scenes/valley/x/valley_own_life.gd; says { "scene": "own_life", "call": "You\'re awake, my liege. The
PROBE doc wilkin_aldric who ser_aldric: first_words 0.2 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_home_marta who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_hurt_maud who maud_harrow: first_words 0.1 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_hurt_torwald who torwald_reed: first_words 0.1 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_asks who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_crag who marta_quillfeather: first_words 0.6 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_found who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_sergeant who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_watching who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_maud who maud_harrow: first_words 0.1 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_shut_in who wilkin: first_words 0.3 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says { "scene": "wilkin_shut_in", "call": "Who\'s that?", "how": 
PROBE live own_life 9.2 ms -> true, when 
PROBE live own_life_again 4.1 ms -> true, when 
PROBE cost 24.3 ms by 1 of res://scenes/valley/living_valley.gd _process
PROBE cost 2.5 ms by 1 of res://scenes/valley/valley_hud.gd _process
PROBE cost 2.3 ms by 1 of res://world/region/region_pager.gd _process
PROBE cost 0.9 ms by 1 of res://actors/player/rig_actor.gd _physics_process
PROBE cost 0.6 ms by 4 of  _process
PROBE cost 0.4 ms by 1 of res://actors/player/player_controller.gd _process
PROBE cost 0.3 ms by 1 of res://world/pois/bodies/poi_body_stand.gd _process
PROBE cost 0.2 ms by 1 of res://scenes/valley/flagon_door.gd _process
PROBE cost 0.2 ms by 1 of res://scenes/valley/n/valley_family.gd _physics_process
PROBE frame: process 1089.4 ms, physics 3.2 ms, nav 0.0 ms, fps 3, nodes 12124, physics objects 1, pairs 3; battle ticks 178, 0.12 ms each, worst 0.4 ms; time_scale 1.00
PROBE 72 s real, sim 47.4 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 6, "1": 21 } | In sight: 6 of our 174, 21 of their 590. Down or fled: 0 of ours, 0 of theirs | he at (-21.0, 3.0, -22.0)
PROBE first_keys 1029.3 ms; hero { "pos": (-20.6, 3.063769, -21.65), "fwd": (0.997599, 0.0, -0.069248) }
PROBE doc example who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms none; says {  }
PROBE doc howe_berend who howe_berend: first_words 0.0 ms, owner 0.0 ms none; says {  }
PROBE doc howe_berend_rest who howe_berend: first_words 0.0 ms, owner 0.0 ms none; says {  }
PROBE doc howe_berend_slain who howe_berend: first_words 0.0 ms, owner 0.0 ms none; says {  }
PROBE doc own_life who own_life_caller: first_words 524.0 ms, owner 0.0 ms res://scenes/valley/x/valley_own_life.gd; says { "scene": "own_life", "call": "You\'re awake, my liege. The
PROBE doc own_life_after who own_life_caller: first_words 570.1 ms, owner 0.0 ms res://scenes/valley/x/valley_own_life.gd; says { "scene": "own_life", "call": "You\'re awake, my liege. The
PROBE doc wilkin_aldric who ser_aldric: first_words 0.1 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_home_marta who marta_quillfeather: first_words 0.6 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_hurt_maud who maud_harrow: first_words 0.1 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_hurt_torwald who torwald_reed: first_words 0.1 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_asks who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_crag who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_found who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_sergeant who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_watching who marta_quillfeather: first_words 0.6 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_maud who maud_harrow: first_words 0.2 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_shut_in who wilkin: first_words 0.4 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says { "scene": "wilkin_shut_in", "call": "Who\'s that?", "how": 
PROBE live own_life 8.0 ms -> true, when 
PROBE live own_life_again 3.8 ms -> true, when 
PROBE cost 20.0 ms by 1 of res://scenes/valley/living_valley.gd _process
PROBE cost 4.0 ms by 1 of res://scenes/valley/valley_hud.gd _process
PROBE cost 2.7 ms by 1 of res://world/region/region_pager.gd _process
PROBE cost 1.0 ms by 1 of res://actors/player/rig_actor.gd _physics_process
PROBE cost 0.6 ms by 4 of  _process
PROBE cost 0.5 ms by 1 of res://actors/player/player_controller.gd _physics_process
PROBE cost 0.4 ms by 1 of res://actors/player/player_controller.gd _process
PROBE cost 0.2 ms by 1 of res://world/pois/bodies/poi_body_stand.gd _process
PROBE cost 0.2 ms by 1 of res://scenes/valley/flagon_door.gd _process
PROBE frame: process 1074.7 ms, physics 4.1 ms, nav 0.0 ms, fps 3, nodes 12190, physics objects 28, pairs 3; battle ticks 219, 0.13 ms each, worst 0.5 ms; time_scale 1.00
PROBE 90 s real, sim 49.8 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 6, "1": 21 } | In sight: 6 of our 174, 21 of their 590. Down or fled: 0 of ours, 0 of theirs | he at (-21.0, 3.0, -22.0)
```

probe: own life noble, frames, the lines asked for:
```
PROBE noble: first_keys 4.7 ms, the facts read once 89.4 ms; 3.9 frames a second while nobody has spoken yet
```

probe: war_lose with the cure, whose first words, the lines asked for:
```
PROBE frame: process 72.5 ms, physics 6.2 ms, nav 0.0 ms, fps 12, nodes 11962, physics objects 1, pairs 3; battle ticks 14, 0.12 ms each, worst 0.2 ms; time_scale 1.00
PROBE 0 s real, sim 38.9 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 6, "1": 21 } | In sight: 6 of our 174, 21 of their 590. Down or fled: 0 of ours, 0 of theirs | he at (-21.0, 3.0, -22.0)
PROBE first_keys 21.0 ms; hero { "pos": (-20.6, 3.063769, -21.65), "fwd": (0.997599, 0.0, -0.069248) }
PROBE doc example who marta_quillfeather: first_words 0.6 ms, owner 0.0 ms none; says {  }
PROBE doc howe_berend who howe_berend: first_words 0.1 ms, owner 0.0 ms none; says {  }
PROBE doc howe_berend_rest who howe_berend: first_words 0.1 ms, owner 0.0 ms none; says {  }
PROBE doc howe_berend_slain who howe_berend: first_words 0.1 ms, owner 0.0 ms none; says {  }
PROBE doc own_life who own_life_caller: first_words 7.7 ms, owner 0.0 ms res://scenes/valley/x/valley_own_life.gd; says { "scene": "own_life", "call": "You\'re awake, my liege. The
PROBE doc own_life_after who own_life_caller: first_words 7.6 ms, owner 0.0 ms res://scenes/valley/x/valley_own_life.gd; says { "scene": "own_life", "call": "You\'re awake, my liege. The
PROBE doc wilkin_aldric who ser_aldric: first_words 0.1 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_home_marta who marta_quillfeather: first_words 0.6 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_hurt_maud who maud_harrow: first_words 0.1 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_hurt_torwald who torwald_reed: first_words 0.1 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta who marta_quillfeather: first_words 0.6 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_asks who marta_quillfeather: first_words 0.6 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_crag who marta_quillfeather: first_words 0.6 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_found who marta_quillfeather: first_words 0.6 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_sergeant who marta_quillfeather: first_words 0.6 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_watching who marta_quillfeather: first_words 0.6 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_maud who maud_harrow: first_words 0.1 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_shut_in who wilkin: first_words 0.3 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says { "scene": "wilkin_shut_in", "call": "Who\'s that?", "how": 
PROBE live own_life 7.4 ms -> true, when 
PROBE live own_life_again 3.8 ms -> true, when 
PROBE cost 25.1 ms by 1 of res://scenes/valley/living_valley.gd _process
PROBE cost 10.2 ms by 1 of res://scenes/valley/valley_hud.gd _process
PROBE cost 1.9 ms by 1 of res://world/region/region_pager.gd _process
PROBE cost 0.9 ms by 1 of res://actors/player/rig_actor.gd _physics_process
PROBE cost 0.6 ms by 4 of  _process
PROBE cost 0.4 ms by 1 of res://actors/player/player_controller.gd _process
PROBE cost 0.2 ms by 1 of res://world/pois/bodies/poi_body_stand.gd _process
PROBE cost 0.2 ms by 1 of res://scenes/valley/flagon_door.gd _process
PROBE cost 0.2 ms by 1 of res://scenes/valley/n/valley_family.gd _physics_process
PROBE frame: process 88.3 ms, physics 5.1 ms, nav 0.0 ms, fps 20, nodes 12178, physics objects 1, pairs 3; battle ticks 265, 0.14 ms each, worst 0.6 ms; time_scale 1.00
PROBE 15 s real, sim 52.4 s, { "a": 0, "b": 0, "dead": 0, "fled": 0, "0": 6, "1": 21 } | In sight: 6 of our 174, 21 of their 590. Down or fled: 0 of ours, 0 of theirs | he at (-21.0, 3.0, -22.0)
PROBE first_keys 22.8 ms; hero { "pos": (-20.6, 3.063769, -21.65), "fwd": (0.997599, 0.0, -0.069248) }
PROBE doc example who marta_quillfeather: first_words 0.8 ms, owner 0.0 ms none; says {  }
PROBE doc howe_berend who howe_berend: first_words 0.1 ms, owner 0.0 ms none; says {  }
PROBE doc howe_berend_rest who howe_berend: first_words 0.0 ms, owner 0.0 ms none; says {  }
PROBE doc howe_berend_slain who howe_berend: first_words 0.0 ms, owner 0.0 ms none; says {  }
PROBE doc own_life who own_life_caller: first_words 10.1 ms, owner 0.0 ms res://scenes/valley/x/valley_own_life.gd; says { "scene": "own_life", "call": "You\'re awake, my liege. The
PROBE doc own_life_after who own_life_caller: first_words 8.6 ms, owner 0.0 ms res://scenes/valley/x/valley_own_life.gd; says { "scene": "own_life", "call": "You\'re awake, my liege. The
PROBE doc wilkin_aldric who ser_aldric: first_words 0.1 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_home_marta who marta_quillfeather: first_words 0.6 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_hurt_maud who maud_harrow: first_words 0.1 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_hurt_torwald who torwald_reed: first_words 0.1 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_asks who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_crag who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_found who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_sergeant who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_marta_watching who marta_quillfeather: first_words 0.5 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_maud who maud_harrow: first_words 0.1 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says {  }
PROBE doc wilkin_shut_in who wilkin: first_words 0.3 ms, owner 0.0 ms res://scenes/valley/valley_orientation.gd; says { "scene": "wilkin_shut_in", "call": "Who\'s that?", "how": 
PROBE live own_life 8.1 ms -> true, when 
PROBE live own_life_again 3.6 ms -> true, when 
PROBE cost 24.8 ms by 1 of res://scenes/valley/living_valley.gd _process
PROBE cost 2.8 ms by 1 of res://world/region/region_pager.gd _process
PROBE cost 2.8 ms by 1 of res://scenes/valley/valley_hud.gd _process
PROBE cost 1.3 ms by 1 of res://actors/player/rig_actor.gd _physics_process
PROBE cost 0.5 ms by 4 of  _process
PROBE cost 0.5 ms by 1 of res://actors/player/player_controller.gd _process
PROBE cost 0.2 ms by 1 of res://world/pois/bodies/poi_body_stand.gd _process
PROBE cost 0.2 ms by 1 of res://scenes/valley/flagon_door.gd _process
PROBE cost 0.2 ms by 2 of res://ui/notice_toast_bar.gd _process
PROBE frame: process 89.6 ms, physics 4.9 ms, nav 0.0 ms, fps 17, nodes 12421, physics objects 1, pairs 3; battle ticks 536, 0.15 ms each, worst 1.7 ms; time_scale 1.00
PROBE 31 s real, sim 66.8 s, { "a": 0, "b": 0, "dead": 1, "fled": 0, "0": 5, "1": 21 } | In sight: 6 of our 174, 21 of their 590. Down or fled: 1 of ours, 0 of theirs | he at (-21.0, 3.0, -22.0)
```

probe: own life noble with the cure, frames, the lines asked for:
```
PROBE noble: first_keys 8.7 ms, the facts read once 175.6 ms; 27.4 frames a second while nobody has spoken yet
```

probe: own life beggar, frames, the lines asked for:
```
PROBE beggar: first_keys 5.6 ms, the facts read once 87.4 ms; 5.6 frames a second while nobody has spoken yet
```

probe: own life beggar with the cure, frames, the lines asked for:
```
PROBE beggar: first_keys 5.4 ms, the facts read once 85.9 ms; 38.1 frames a second while nobody has spoken yet
```

probe: own life ruler, frames, the lines asked for:
```
PROBE ruler: first_keys 8.8 ms, the facts read once 109.3 ms; 7.0 frames a second while nobody has spoken yet
```

probe: own life ruler with the cure, frames, the lines asked for:
```
PROBE ruler: first_keys 14.6 ms, the facts read once 184.4 ms; 20.8 frames a second while nobody has spoken yet
```

probe: test_own_life_unasked with the cure, the failing lines:
```
CHECK FAIL OU2 nobody of the first line calls to him { "marta_quillfeather opens": [{ "who": -1057090827, "text": "Emeric, my liege, of your own court.", "kind": "scene" }, { "who": -1057090827, "text": "The treasury of the Empire of Osuric stands at 52476, and your own purse at 4000 coppers. Orchard End is dry. Bramble is at Harrow\'s Stable, and there\'s an iron rapier and a heater shield by your bed.", "kind": "scene" }, { "who": -1057090827, "text": "The sworn of the Empire of Osuric speak well of you, when they think nobody carries it.", "kind": "scene" }, { "who": -1057090827, "text": "T
```

probe: test_war_preset_cities with the cure, the failing lines:
```
FAIL [CITIES] BEGIN: the ruler lives away from the capital, the card said so, and the journey begins in that town  (walked town 216172782113783818, capital 216172782113783818)
FAIL [CITIES] PACT: the neighbour bound by a pact is refused in words that say what can be done  ([])
```

probe: test_own_life_unasked without the cure, the failing lines:
```
CHECK FAIL OU2 nobody of the first line calls to him { "marta_quillfeather opens": [{ "who": -1057090827, "text": "Emeric, my liege, of your own court.", "kind": "scene" }, { "who": -1057090827, "text": "The treasury of the Empire of Osuric stands at 52476, and your own purse at 4000 coppers. Orchard End is dry. Bramble is at Harrow\'s Stable, and there\'s an iron rapier and a heater shield by your bed.", "kind": "scene" }, { "who": -1057090827, "text": "The sworn of the Empire of Osuric speak well of you, when they think nobody carries it.", "kind": "scene" }, { "who": -1057090827, "text": "T
```

To come: test_own_story_frontier, test_pack_country_e2e, test_pack_people_table, test_pack_swim_words, test_pad_creator, test_panel_models, test_phase_r0_ui_triage, test_place_materials, test_place_troubles, test_place_worth, test_places_voice, test_plot_crown, test_plot_expose, test_plot_join, test_plot_rope, test_plot_silent, test_plot_won, test_production_slice_models, test_q6_lent_arms, test_quest_old_history, test_quick_taps, test_quit_while_loading, test_region_defeat_wake, test_region_left_behind, test_release_flow_probe, test_resident_schedules, test_review_loot_provenance_text, test_review_props_travel, test_review_spell_refusal_text, test_review_spells_rebuild, test_ride_beats_running, test_road_ways, test_room_blueprints, test_ruler_war, test_score_voice, test_settled_line_valley, test_siege_host, test_siege_near, test_siege_own_town_faults, test_sink_chain, test_site_closed, test_site_content, test_site_secrets, test_sk_book, test_sk_bots, test_sk_finesse_keys, test_sk_lore, test_sk_magic_binding_balance, test_sk_magic_first_staff, test_sk_magic_knobs, test_sk_magic_knobs_live, test_sk_magic_lich, test_sk_magic_places, test_sk_magic_pouch
