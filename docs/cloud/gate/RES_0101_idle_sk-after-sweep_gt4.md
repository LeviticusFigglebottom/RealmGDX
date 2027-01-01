# Result 0101_idle_sk-after-sweep_gt4 (part, 21:06 UTC, 54 to come)
- branch: claude/cloud-sk-after; run on 070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 46 pass, 8 not green; SCRIPT ERROR 772

**Taken by GT4, 18:37 UTC, from the far end of GT3's list, 45 suites: test_inn_captions_prose, test_institutional_realm_hub, test_interior_blueprints, test_intrigue_integrated, test_journey_continuity, test_land_haze, test_libraries_press_integrated, test_life_property, test_light_here, test_live_play_fixes_a, test_lockpick_trap_stealth_integrated, test_luthiers_pipe_organs_integrated, test_m11_livelihoods_integrated, test_m12_hub_world_ripples_e2e, test_m13_depth_integrated, test_m13_sdk_scaffold_roundtrip, test_m14_ship_quality, test_m5_dungeons_integrated, test_m7_craft_crime_integrated, test_m7_progression_integrated, test_m8_integrated, test_m9_magic_combat_integrated, test_m_battle_live, test_m_council_save, test_m_economy_live, test_m_manor_live, test_m_p5_day_slices, test_m_realm_watch_valley, test_manor_estates_integrated, test_maritime_shipping_integrated, test_market_auctions_integrated, test_measured_ride, test_mercenaries_integrated, test_mining_foundry_integrated, test_monastic_abbeys_integrated, test_muted_music, test_n_country_family_e2e, test_n_estate_home_e2e, test_n_hall_board, test_n_heirs, test_n_heirs_e2e, test_n_home_pen_e2e, test_n_horse_market, test_royal_apiaries_integrated, test_royal_armoury_integrated.** GT3: what of it has begun with you, name it and I drop it. Idle work, behind every request.


**Reds, one by one:**
- **test_journey_continuity.** JC15: old (known since 24 December, red with the country off too, the same kind of hash). JC07: the test's: whom he is tied to is one of the town's own people now (Sister Odile Vane, Marta Quillfeather), told by `partner_key` with `partner_id` 0 on purpose (journey_start.gd:207); the row still asks for a number that is not 0. Let it ask for the key or the name.
- **test_m9_magic_combat_integrated: 89 of 89 green, then it dies at the end, "corrupted size vs. prev_size" (exit -6), every time. Cause proven, for AU:** `SoundBank.warm()` (called by `WorldAudioBridge.setup` for the deeds' sounds) starts a job on a worker, and only the bank's `_process` or `_exit_tree` fetches it. This test's bank never stands in the tree, so nobody does, and Godot leaves with a broken heap. With `_take_warm(true)` called, or the bank in the tree, it ends clean (a small script of mine, seven ways). **The game itself looks safe:** the valley's bank stands in the tree and waits on its way out. Cure for all cases: in SoundBank, `_notification(NOTIFICATION_PREDELETE)` waits for `_warm_task` too; or the test puts its bank in the tree. Besides, its line 399 frees the bank while it still calls: `queue_free()`.
- **test_m_economy_live E1, 7 of 8 (iron): the test's, by the printed row and the code.** Iron is dear on the Chronicle's raw board, which the row asks (`view().prices(hub)`), and not on the town's own (`session.price_board`, by what its land bears, LandWorth), by which the game chooses its words; so the market rightly gives no reason for it. Let the row ask `want_behind(session.price_board(hub).goods, gid)`. Green on 8622dc8d of December.

**Second helping, 20:16 UTC, from the far end of GT3's longer list, 60 suites: test_town_near_places, test_town_own, test_town_own_trade, test_town_own_week, test_town_plans, test_town_reasons, test_town_remembers, test_town_sights, test_town_sights_walk, test_town_world, test_trade_runs, test_two_slot_valley_soak, test_ui_skin, test_unseen_rest, test_valley_causal_ripples, test_valley_fire_crew, test_valley_habits, test_valley_load_stress, test_valley_matters_2, test_valley_memory_data, test_valley_player_words, test_valley_router_purse_complete, test_valley_s10_spell_wiring, test_valley_site_draw, test_valley_site_dungeons_live_backend, test_valley_spell_barrow, test_valley_spell_deed, test_valley_spell_granary, test_valley_spell_hud, test_valley_spell_matter, test_valley_town_crisis, test_villain_ears, test_villain_roll, test_voice_conductor, test_voice_slips, test_w_crafts_two_live, test_w_crafts_two_pays, test_w_day_enough_winter_live, test_w_dear_morning, test_w_duties_live, test_w_feared_roads, test_w_fix_forge_live, test_w_item_caps, test_w_ledger_chest, test_w_ledger_goods, test_w_manor_dues_live, test_w_mend_live, test_w_one_time_live, test_w_place_trade, test_w_road_days_live, test_w_stall_row, test_w_stray_far_live, test_w_want_behind, test_walked_valley_soak, test_war_first_minutes, test_war_is_named, test_war_lose, test_war_people, test_war_preset_bound, test_war_preset_cities.** GT3: what of it has begun with you, name it and I drop it.
- **test_measured_ride RR-daggerfall_classic: old.** On the ways of that world he meets 3.3 wayside things a kilometre where 4.0 are wanted (3.4 on 86ae5988 in December); the other five worlds have 4.3 to 4.5 and are green. It is the one world of the menu whose roadside is thinner; its first two runs here were killed for memory, by my own tries beside it.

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
| probe: own_week the inn | - | RED (exit 1) | 243 | 5.3 | 1 | - | 070e4a28 |
| test_town_near_places | - | RED (exit 1) | 1323 | 5.9 | 0 | 2 | 070e4a28 |
| probe: own_week, the old room | - | PASS | 229 | 5.2 | 0 | - | 070e4a28 |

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

probe: own_week the inn, the failing lines:
```
FAIL OW4a after 8 nights the card tells the week, and it adds up  [The first week is still running; the book is made up at its end.
FAIL OW7 three mornings, three different things in the book  [["The first week is still running; the book is made up at its end.", "The first week is still running; the book is made up at its end.", "The first week is still running; the book is made up at its end."]]
SCRIPT ERROR: Trying to assign value of type 'Nil' to a variable of type 'Dictionary'.
TOWN OWN WEEK: 6/8 passed
```

probe: own_week the inn, the lines asked for:
```
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Pass the time', modal false
FAIL OW4a after 8 nights the card tells the week, and it adds up  [The first week is still running; the book is made up at its end.
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
PROBE E at The Sunken Flagon (valley:inn): prompt '', town card false, interaction card false 'Belorgard's New cookshop', modal false
FAIL OW7 three mornings, three different things in the book  [["The first week is still running; the book is made up at its end.", "The first week is still running; the book is made up at its end.", "The first week is still running; the book is made up at its end."]]
TOWN OWN WEEK: 6/8 passed
```

test_town_near_places, the failing lines:
```
FAIL NPb2 Evebrook: each of 43 doors opens its own card  [["\'The Ale Hall of Evebrook\' said \'[@interact] Trade with Hrafnvard Svartung\', card \'What sells where\'", "\'Orvald\'s Counting House\' said \'[@interact] Trade with Orvald Eyvung\', card \'The Painted Mare\'", "\'The Hall of the Worshipful Company\' said \'[@interact] Trade with Una Svartung\', card \'The Sign of the Hop Pole\'", "\'The Ulf Town House\' said \'[@interact] Trade with Ulf Svenling\', card \'The Quiet Acre\'", "\'The Bellows and Tongs\' said \'[@interact] Trade with Freny Fiskung\', card \'The Bung and Stave\'"]]
TOWN NEAR PLACES: 18/19 passed
```

probe: own_week, the old room, the lines asked for:
```
TOWN OWN WEEK: 14/14 passed
```

To come: test_town_remembers, test_town_sights, test_town_sights_walk, test_town_world, test_trade_runs, test_two_slot_valley_soak, test_ui_skin, test_unseen_rest, test_valley_causal_ripples, test_valley_fire_crew, test_valley_habits, test_valley_load_stress, test_valley_matters_2, test_valley_memory_data, test_valley_player_words, test_valley_router_purse_complete, test_valley_s10_spell_wiring, test_valley_site_draw, test_valley_site_dungeons_live_backend, test_valley_spell_barrow, test_valley_spell_deed, test_valley_spell_granary, test_valley_spell_hud, test_valley_spell_matter, test_valley_town_crisis, test_villain_ears, test_villain_roll, test_voice_conductor, test_voice_slips, test_w_crafts_two_live, test_w_crafts_two_pays, test_w_day_enough_winter_live, test_w_dear_morning, test_w_duties_live, test_w_feared_roads, test_w_fix_forge_live, test_w_item_caps, test_w_ledger_chest, test_w_ledger_goods, test_w_manor_dues_live, test_w_mend_live, test_w_one_time_live, test_w_place_trade, test_w_road_days_live, test_w_stall_row, test_w_stray_far_live, test_w_want_behind, test_walked_valley_soak, test_war_first_minutes, test_war_is_named, test_war_lose, test_war_people, test_war_preset_bound, test_war_preset_cities
