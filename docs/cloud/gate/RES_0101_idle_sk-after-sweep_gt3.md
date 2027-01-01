# Result 0101_idle_sk-after-sweep_gt3 (part, 115 to come, 19:01 UTC, by GT3)
- branch: claude/cloud-sk-after @ 070e4a28f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_alpine_hospice_integrated, test_amber_coral_integrated, test_ambitions, test_arcane_academy_integrated, test_archaeology_integrated, test_archery_militia_integrated, test_arrival_card, test_astronomy_omens_integrated, test_atlas_sheet, test_attribution, test_barrow_ways_round, test_beast_tracks, test_bestiary_integrated, test_border_walk_3, test_botanical_orangeries_integrated, test_botany_herbalism_integrated, test_bubble_npc_ai_integrated, test_buon_fresco_integrated, test_cadastral_domesday_integrated, test_canal_locks_integrated, test_caravanserai_integrated, test_cathedral_megaproject_integrated, test_cave_plants, test_ceramics_majolica_integrated, test_chandlers_perfumery_integrated, test_chivalric_orders_integrated, test_companion_retinue_integrated, test_config_live_magic, test_config_live_wave12_rng_salts, test_config_live_wave7a_world_systems, test_config_seed_worlds, test_coop_net_integrated, test_core_init_counts, test_country_biomes, test_country_rim, test_country_year, test_coverage, test_craft_guilds_integrated, test_crafting_integrated, test_creator_pregens, test_creator_rules, test_culinary_integrated, test_culture_order, test_db_history, test_db_riddle_reach, test_defeat_order, test_distilleries_integrated, test_door_burn, test_dry_after_water, test_dungeon_puzzles_integrated, test_dynamic_quests, test_election_campaign_sim, test_emergent_contracts_integrated, test_enlist_fell, test_every_place_stands_b, test_every_place_stands_c, test_extended_panel_models, test_far_words, test_fauna_ecology_integrated, test_fauna_life, test_festivals_integrated, test_first_calls, test_forestry_glassworks_integrated, test_gauge_depth, test_goldsmith_lapidary_integrated, test_hamlet_ever, test_hamlet_gifts, test_hamlet_place_name, test_headgear, test_heraldry_atlas_integrated, test_hero_look, test_home_land_climate, test_horology_bells_integrated, test_horsemanship_stables_integrated, test_hydropower_mills_integrated, test_inn_captions_prose, test_institutional_realm_hub, test_interior_blueprints, test_intrigue_integrated, test_journey_continuity, test_land_haze, test_libraries_press_integrated, test_life_property, test_light_here, test_live_play_fixes_a, test_lockpick_trap_stealth_integrated, test_luthiers_pipe_organs_integrated, test_m11_livelihoods_integrated, test_m12_hub_world_ripples_e2e, test_m13_depth_integrated, test_m13_sdk_scaffold_roundtrip, test_m14_ship_quality, test_m5_dungeons_integrated, test_m7_craft_crime_integrated, test_m7_progression_integrated, test_m8_integrated, test_m9_magic_combat_integrated, test_m_battle_live, test_m_council_save, test_m_economy_live, test_m_manor_live, test_m_p5_day_slices, test_m_realm_watch_valley, test_manor_estates_integrated, test_maritime_shipping_integrated, test_market_auctions_integrated, test_measured_ride, test_mercenaries_integrated, test_mining_foundry_integrated, test_monastic_abbeys_integrated, test_muted_music, test_n_estate_home_e2e, test_n_horse_market, test_royal_apiaries_integrated, test_royal_armoury_integrated.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**Idle work of GT3, behind every request: 350 suites of the CI list on the batch-after tip 070e4a28fa, those without a row in any timed RES page first, then those last run between 22 and 25 December.** Reds are looked at one by one; what is known or a clock under load is said so here.

**test_aim_sound RED, 17 of 19:** AS6, a second 'changed' within ten seconds is heard, where it should not be. The test counts frames (120 and 120) and the sound counts seconds; on a slow machine beside another job those frames last longer than ten seconds. **With --fixed-fps 60 it is GREEN, 19 of 19: the clock, no fault.** Its row in the CI list would do well with that flag.

**test_mud_heard RED, 16 of 17, by one step:** MD1, "others near him tread mud": in four seconds 7 common steps are heard where the row wants 8 (heavy 7 of 4, pulls 14 of 6). It drives its own clock, so it is not the machine. It was all green when it was written (5241b9b752: 21 of 21). For AU: has the pace of a walker, or the cap on sounds at one time, changed?

**test_body_and_chest_pages RED in BP2 alone, 19 of 20, for INTERFACE:** over a fallen outlaw the keys (focus as the page opens, then at most three times right) come to 'Plain tunic'. That is no thing of the dead man's: BP1 lists what lies there and no tunic is in it, so the focus stands among the player's OWN things. The key then takes nothing from the body; all ten things are left. By the mouse all is well (BP3). Either the way right from the money now leads over to his own side, or the page opens there. Not run on an older commit.

**test_pack_whole_e2e RED in PW3 alone (30 of 31), as GT3 reads it the row and not the game:** the prompt at the mouth does name the kind, "An old peat cutting; a den, ...", with a capital, for it begins a line; the row looks for SiteSize.kind_name's a_name with `contains`, which minds the capital. To compare both in small letters would do.

**test_w_road_post_pays RED in RPp alone, its planted fault:** RP1 to RP3, the rows about the game, are green. With the cure taken out the ten days in Free Cities clear 44.7 a day against 26.4, which is less far apart than the row wants. So the game is well; the plant no longer bites hard enough. For W.

(GT9 has 60 of this sweep from its far end, RES_0101_idle_sk-after-sweep_gt9; those are out of GT3's list.)

**test_puzzle_sounds RED in PS3 alone, 4 of 5, for AU:** of the 23 sounds of puzzle_hands.json the one for `wrong` asks for `impact_stone`, and the row does not find it made. `game/audio/sfx/impact_stone.ogg` is in the tree, and people_sounds.json has a row of that name.
**Why:** the row's `_unmade` gives its bank moment_sounds and deed_sounds only, and impact_stone stands in people_sounds.json. So the row is short of a manifest; in the game the sound is there as long as people_sounds is loaded.

**test_curfew_country RED in CC3 and CC1, 2 of 4; as GT3 reads it one cause, and it is the plant:** CC3 plants a stale door, so that the watchman should give up; he comes all the same after 33 s and his card opens. That card is still open when CC1 begins ("after 0 s", with the right answers: fine, bribe, go, run), so no first word is told in CC1's turn. The watch itself does come, and CC2 (he pays, nobody asks again) is green. For X: the plant no longer bites, and CC1 wants the card shut before it starts.

**test_siege_asked ends green, but with 8 SCRIPT ERRORs, for W:** `Nonexistent function 'players (via call)' in base 'RefCounted (Chron)'` at realm_battle.gd:218 (person_of), from siege_command.gd:57 (side), valley_siege.gd:496. The `Chron` is the test's own stand-in for the Chronicle and has no `players()`; siege_command asks for it. The game's Chronicle is not concerned.

**test_siege_newcomer RED in SN4 alone (7 of 8 rows), for W:** after a day on the walls the journal still says "Help Belorgard hold out: man the walls, ..." where "Belorgard holds for today" is wanted. The row also wants the card's `defend` to have been pressed and a battle to have begun, and does not print which of the three failed. **Run once more: the same, so not by chance.**

(test_mornings_upstairs and test_pleas_beside were killed once by the full memory of GT3's machine and run again; that says nothing of the suites.)

**test_field_wall RED, 2 of 4, and for Z the cause: the tip holds the OLDER wall.** On 2e5b5608 the suite is green, and that commit has three things this tip has not: the wall stands round the middle of its cell, where its body is, and not half a metre beside it (`v[i] -= mid`); its stone is warmed (`_warm`: "cold grey ... stood there black"); and the test's own two rows are mended (walls told apart by colour too, the planted fault really turned). The tip has the first WIP (b2b31b7ae2) of field_wall.gd and its test. So not a new fault, but a commit the join has not taken over.

**test_db_lord_fall throws SCRIPT ERRORs, one for each lord, for DUNGEONS: the test is older than the game.** `Invalid access of index '1' on a base object of type: 'Array'` at test_db_lord_fall.gd:214, which reads `h.deeds.boss_slain[1]`. Since 61ceec9f3d ("A lord's fall is told once") the list holds the journal's entry alone when the fall is told on the lord's own card (site_dungeon_story.gd:531), so the page is at [0] there. The rest of LF6 is not reached for these lords, whatever the suite's verdict says.
It had 22 such errors when it was killed at 535 s: it had grown to 8.9 GB, lord by lord, beside one other job. Each `_falls` that breaks off leaves its field standing, which would explain the growth. Not run again until the line is mended.

56 pass, 11 not; SCRIPT ERROR lines 30; leaks at exit: test_bank_and_collector, test_country_horse, test_curfew_country, test_land_horn, test_land_kin, test_land_live, test_land_traces, test_mornings_upstairs.again, test_n_country_family_e2e, test_n_heirs_e2e, test_n_home_pen_e2e, test_pleas_beside.again, test_pledge_live, test_realm_news_e2e, test_siege_newcomer, test_siege_newcomer.once_more, test_sk_magic_hallowed, test_sk_magic_temper_live, test_stop_and_ask_once, test_town_sights_walk_dark, test_w_coin_ends_live, test_w_day_enough_live, test_we_saddle_quiet

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| lint_player_singleton | PASS | 2 | 0 | 1 |
| test_aim_sound | **red** | 206 | 5.0 | 1 |
| test_aim_sound.fixed_fps_60 | PASS | 160 | 4.9 | 1 |
| test_bank_and_collector | PASS | 1062 | 5.6 | 1 |
| test_body_and_chest_pages | **red** | 159 | 4.8 | 1 |
| test_camp_no_trap | PASS | 386 | 4.5 | 1 |
| test_camp_wild_e2e | PASS | 382 | 4.6 | 1 |
| test_common_things_walk | PASS | 101 | 3.8 | 1 |
| test_country_horse | PASS | 385 | 5.3 | 1 |
| test_curfew_country | **red** | 392 | 5.6 | 1 |
| test_db_lord_fall | **killed (memory?)** | 535 | 8.9 | 1 |
| test_db_lord_sounds | PASS | 88 | 4.0 | 1 |
| test_db_lord_tide | PASS | 56 | 3.6 | 1 |
| test_db_lords_owe | PASS | 966 | 4.2 | 1 |
| test_falls_voice | PASS | 56 | 3.6 | 1 |
| test_field_wall | **red** | 56 | 3.6 | 1 |
| test_grand_tournament_integrated | PASS | 98 | 3.7 | 2 |
| test_land_dead | PASS | 66 | 3.5 | 2 |
| test_land_horn | PASS | 463 | 5.5 | 2 |
| test_land_kin | PASS | 301 | 5.2 | 1 |
| test_land_live | PASS | 210 | 5.3 | 1 |
| test_land_traces | PASS | 357 | 5.4 | 1 |
| test_mornings_upstairs.again | PASS | 359 | 5.5 | 1 |
| test_mouth_room | PASS | 230 | 3.7 | 1 |
| test_mud_heard | **red** | 50 | 3.6 | 1 |
| test_n_country_family_e2e | PASS | 451 | 5.3 | 1 |
| test_n_hall_board | PASS | 52 | 3.7 | 1 |
| test_n_heirs | PASS | 64 | 3.6 | 1 |
| test_n_heirs_e2e | PASS | 445 | 5.1 | 1 |
| test_n_home_pen_e2e | PASS | 354 | 5.0 | 1 |
| test_news_has_words | PASS | 58 | 3.6 | 1 |
| test_pack_whole_e2e | **red** | 323 | 5.4 | 1 |
| test_place_great_forms | PASS | 99 | 3.7 | 1 |
| test_plea_stories | PASS | 74 | 3.6 | 1 |
| test_pleas_beside.again | PASS | 179 | 4.8 | 1 |
| test_pledge_live | PASS | 559 | 5.6 | 1 |
| test_puzzle_sounds | **red** | 426 | 4.3 | 1 |
| test_quarter_things_walk | PASS | 113 | 3.8 | 1 |
| test_realm_news | PASS | 51 | 3.6 | 1 |
| test_realm_news_e2e | PASS | 285 | 5.1 | 1 |
| test_road_dead | PASS | 62 | 3.6 | 2 |
| test_score_in_inn | PASS | 80 | 5.4 | 1 |
| test_siege_asked | PASS | 48 | 3.6 | 1 |
| test_siege_newcomer | **red** | 341 | 5.3 | 1 |
| test_siege_newcomer.once_more | **red** | 325 | 5.4 | 1 |
| test_siege_ruins_stand | PASS | 53 | 3.6 | 1 |
| test_sk_climb | PASS | 171 | 3.4 | 1 |
| test_sk_magic_hallowed | PASS | 282 | 4.8 | 1 |
| test_sk_magic_temper | PASS | 68 | 3.6 | 1 |
| test_sk_magic_temper_live | PASS | 473 | 5.6 | 1 |
| test_sk_now | PASS | 58 | 3.6 | 1 |
| test_staples | PASS | 49 | 3.6 | 1 |
| test_stop_and_ask_once | PASS | 534 | 5.4 | 1 |
| test_throne_words | PASS | 49 | 3.6 | 1 |
| test_title_as_seen | PASS | 226 | 5.5 | 1 |
| test_told_sounds | PASS | 53 | 3.7 | 1 |
| test_town_fronts | PASS | 118 | 3.6 | 1 |
| test_town_riot_home | PASS | 344 | 5.3 | 1 |
| test_town_sights_walk_dark | PASS | 322 | 5.6 | 1 |
| test_town_year | PASS | 52 | 3.6 | 1 |
| test_w_coin_ends_live | PASS | 218 | 5.1 | 1 |
| test_w_day_enough_live | PASS | 888 | 5.8 | 1 |
| test_w_one_price | PASS | 57 | 3.6 | 1 |
| test_w_road_post_pays | **red** | 341 | 3.8 | 1 |
| test_we_beast_fear | PASS | 73 | 3.7 | 0 |
| test_we_front | PASS | 53 | 3.7 | 1 |
| test_we_saddle_quiet | PASS | 233 | 5.0 | 1 |

test_aim_sound:
```
  [FAIL] AS6 a second one within ten seconds: [["aim_changed", "aim_changed", true, "disk"]]
  [FAIL] AS6 changed without his doing: [["aim_changed", "aim_changed", true, "disk"], ["aim_changed", "aim_changed", true, "disk"]]
```

test_body_and_chest_pages:
```
  FAIL: BP2 'Plain tunic' is taken, and nothing else: ["Bandit Loot", "Bandit Loot", "Bandit Loot", "Bandit Loot", "Flask of small beer", "Roll of bandages", "iron arming sword", "iron brass knuckles", "linen hood", "round shield"] are left
```

test_curfew_country:
```
FAIL CC3 PLANTED: measured from where he was last seen, he gives up at his door  [33 s, ]
FAIL CC1 the town's own watch comes to him, with a word first  [after 0 s, , ["who", "reason", "fine", "bribe", "go", "run"] | ["Two people from Draidor are on the road to Beloias. They have had trouble there, and are glad of anyone who listens."]]
CURFEW COUNTRY: 2 FAILED
```

test_db_lord_fall:
```
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
SCRIPT ERROR: Invalid access of index '1' on a base object of type: 'Array'.
```

test_field_wall:
```
FAIL FW3 each its own wall, and the same again  [16 walls]
FAIL FW1 planted: a wall turned inside out is caught
```

test_mud_heard:
```
  [FAIL] MD1 others near him tread mud and are held by it, a guard heavily: { "pe_step_mud_common": 7, "pe_step_mud_heavy": 7, "pe_pull_mud": 14, "pe_gear_mail": 3 }
```

test_pack_whole_e2e:
```
CHECK FAIL PW3 the prompt names the place and its kind: [@interact] Go down into The Black Diggings of Sawyer / Well within your strength. / Droppings and a reek of nests. / An old peat cutting; a den, three chambers past the mouth: a few minutes' work 
TEST pack_whole_play FAIL (31 checks, 1 failed)
CHECK FAIL part play, a start of its own with the mod on: ends with 1 after 322 s 
TEST pack_whole_e2e FAIL (1 checks, 1 failed)
```

test_puzzle_sounds:
```
  [FAIL] PS3 all 23 sounds have a file ["wrong: impact_stone"]
```

test_siege_asked:
```
SCRIPT ERROR: Invalid call. Nonexistent function 'players (via call)' in base 'RefCounted (Chron)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'players (via call)' in base 'RefCounted (Chron)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'players (via call)' in base 'RefCounted (Chron)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'players (via call)' in base 'RefCounted (Chron)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'players (via call)' in base 'RefCounted (Chron)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'players (via call)' in base 'RefCounted (Chron)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'players (via call)' in base 'RefCounted (Chron)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'players (via call)' in base 'RefCounted (Chron)'.
```

test_siege_newcomer:
```
FAIL [SN4] a day on the walls: done for today, and come again  (Help Belorgard hold out: man the walls, fetch grain or buy a truce, at the siege lines.)
```

test_siege_newcomer.once_more:
```
FAIL [SN4] a day on the walls: done for today, and come again  (Help Belorgard hold out: man the walls, fetch grain or buy a truce, at the siege lines.)
```

test_w_road_post_pays:
```
  [FAIL] [RPp] planted: the home knows nothing of its neighbours  -- [{ "clear": 44.7, "best": 252, "days": [252, 29, 112, 38, 32, 0, 106, 99, -8, -23] }, "cured", { "clear": 26.4, "best": 109, "days": [79, 109, 10, 53, 30, 20, 52, 56, 24, 21] }]
```
