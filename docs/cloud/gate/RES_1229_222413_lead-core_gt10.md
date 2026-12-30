# Result 1229_222413_lead-core_gt10 (complete, by GT10)
- branch: claude/cloud-z-r29 @ 6cde8006; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **102 suites green, 12 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 24

3 name(s) not on the commit asked, not run.

**Taken by GT10: part 3 of 6 from its END upwards, rows 603 to 1089 (every sixth).** GT5 has rows 3 to 597: the part is whole.

**Also taken by GT10, 03:05 UTC, part 4 of 6, rows 760 to 832:** test_settled_line, test_keys_owner, test_keys_come_back_valley_rest, test_keys_come_back_pairs_5, test_keys_come_back, test_rooms_kinds_2, test_people_rules_r29, test_fight_by_keys, test_playtest3_wave1, test_rumours_model, test_story_play_below_2, test_story_play_faith, test_story_claim. 

 Each row as the CI runs it (its own --fixed-fps; a SCRIPT ERROR counts as red, rc=99). A red runs once more alone, then on 86ae59887d. My orders let me push to RES pages and STATUS_GT10 only, not to INBOX_Z: **every red stands here the moment it is known.** Row 1023 test_n_water_rules is GT5's.

**Also taken by GT10, 03:22 UTC (nobody had named them):** 874 test_orientation_never_sticks, 868 test_ws3_bribe_kept, 856 test_first_morning, 850 test_quest_where, 844 test_z_view_kept, 838 test_chroniclers, 754 test_valley_matters_4, 748 test_town_remembers, 742 test_story_marks, 736 test_pleas_play_2, 730 test_grain_carts, 724 test_villains_hear_journey.

**Also taken by GT10, 04:03 UTC (nobody had named them):** 235 test_we_sickness_journey.

**Taken over from GT3 (part 1), 04:08 UTC:** test_stop_and_ask_tithe, test_envoys, test_war_march, test_life_births_deaths, test_life_law, test_sk_magic_foes, test_life_friends.

**Finished 04:56 UTC: every row GT10 named is answered: 102 suites green, 12 red at the first run (their causes below).**

**Reds, new or old**
- **OLD** row 1077 test_n_bread_eases_e2e BE03, BE07: red again alone and on 86ae59887d, and on 8858bd92 (25 December). The stall's card never says that bread comes down, nor that a ruler's grain is on the road (the rules alone were green then): it is the game's, the words on the card.
- **OLD** row 903 test_prop_collision, 41 of 45: the same four rows again and on 86ae59887d (SHAPE finds 18 grounded props where the test expects 16; hunters_trailhead and wildlife_tracking_blind do not open from 1.5 m beyond their use point).
- **row 801 test_rooms_kinds_1, four rooms of 80, red twice:** hold_store 1 to 3 (two small sacks stand in building 10), mine_head 1 (the bed is left out). The suite is not on 86ae59887d, it came with a22e82e100; the rooms lane had the same four rows all day (RES_1229_211232_rooms_gt8), its own list, nothing the join did.
- **NOT STEADY: row 807 test_first_evening_keys.** First run FE5 red, 8 of 9: a hundred swings by the mouse floor the man again and again (Assault, Defeat) and never kill him, and the rows after it did not run. The repeat: 15 of 15. **The cause is found, and it is the test's: it strikes with a level camera while a guest stands by him, and the game then spares who lies there unless he looks down (RES_1230_idle_z-r29-reds_gt10).**
- **row 795 test_playtest3_owner_route ROUTE-B1, 11 of 12, red twice, NEW since the older commits of today (the suite is not on 86ae59887d):** a murder in the inn (r2=killed, bounty 211) and Rusk is not summoned (rusk=false). Green today on 0d035d2a, dae86ba3, d8f7a8e7 and f1778dfe2, all older. Most likely the TEST is behind the game: since 861c5690eb the watch is fetched by somebody who saw the killing, and this row (test last touched 27 December) still asks for Rusk fighting five physics frames after the blow. Read in the code, not tried. The killing, the deed and the bounty in the same row are right.
- **OLD, and the TEST's: row 735 test_pleas_play (PP2, PP3, PP4, PP6) and row 736 test_pleas_play_2 (PP2, PP4, PP6)**, red on 86ae59887d as well, green on 8858bd922. The test takes the FIRST notice on the board and follows the map's pin that bears the notice's title. With seed 11 that notice is now a chapter of the story In Answer to Yours (`story:petition`, "An answer has come from the capital", 6aa51e54f7), not a plea; its goal goes under the story's name, so the test finds no pin and gives up beside the board ("LOST ... no pin says where"). Cure: take the first notice whose id is a plea's. **What I wrote here before, that the board takes the key from Goodman Tull, was wrong:** he never walked to him, and round two does not cure it (red twice on 110e3c59).
- **NEW, and the TEST's: row 627 test_town_plans TP1, TP2, TP3** (red twice, green on 86ae59887d). The test puts its own `_towns_key_of()` in place of TownLife's to tell one arrival from the next; since f014707baf `towns()` no longer calls it and builds the same key itself (town_life.gd, `_tk_seed` to `_tk_away`), so the test's second and third arrival are taken for the first. In the game the key still holds seed, design, crowd and the far town, so by reading nothing is lost there. Cure: let the stand-in change one of these four, or let towns() ask _towns_key_of again. Read, not tried.
- **OLD, and not steady: row 717 test_wild_scenic_stand**: 95 and 88 of 100 on 6cde8006, 16 rows red on 86ae59887d, each time at other places. One pattern in all three runs: he rides up, the prompt says "[@interact] Dismount at ...", and after the press he still sits (`down false`); at the next place he is then still in the saddle ("Rein in at ...", 2.9 m short), so one missed dismount makes four or five reds. Whether the press is lost in the game or given too early by the test I have not tried.
- **row 802 test_rooms_kinds_2, one room of 82, red twice:** trading_post 1, the way at the merchant's counter is too narrow (shop_counter_merchant). Like test_rooms_kinds_1 not on 86ae59887d; the rooms lane had the same line on 29 December.
- **OLD, row 559 test_envoys EMBASSY, one row:** the same on 86ae59887d. The card says "asks 81 coin" and the test wants "81 copper". `data/themes/fantasy/realm/war_words.json` lines 147 (embassy.body_demand) and 150 (embassy.pay_hint) still say "%d coin"; other war cards were seen saying "coppers" on 25 December (RES of the switch). Either these two lines or the test: a word, no fault in the envoy himself.
- **NOT STEADY: row 493 test_life_law**, LW14 to LW19 and LW21 red in the first run, all green in the second, same commit, up to two games beside it. The cause stands in the log: he goes to take a room, but the prompt is "Speak with Aldric of Elilmar, who called your name", so he gets no room ("no words for a room"), the clock stays at 19:45 instead of 07:00, and the theft he was to do by day does not come about; the rest follows. In the green run nobody called and it was 07:00. So a caller at the inn's door takes the room's key by chance: the test must first hear him out; whether a player minds is the lane's to judge. No run on 86ae59887d, since the repeat was green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_dg_ore_e2e | 6cde8006 | pass | 626 | 5.4 | 0 |
| test_dg_ways_unit | 6cde8006 | pass | 291 | 3.2 | 0 |
| test_n_bread_eases_e2e [--fixed-fps 60] | 6cde8006 | **FAIL** rc=2 | 157 | 4.5 | 0 |
| test_n_horse_market_e2e | 6cde8006 | pass | 237 | 4.7 | 0 |
| test_n_stalls | 6cde8006 | pass | 333 | 3.3 | 0 |
| test_n_battle_rest_e2e | 6cde8006 | pass | 128 | 4.5 | 0 |
| test_n_audit2_e2e | 6cde8006 | pass | 181 | 4.7 | 0 |
| test_n_time_e2e | 6cde8006 | pass | 209 | 4.7 | 0 |
| test_n_roles_e2e [--fixed-fps 60] | 6cde8006 | pass | 301 | 5.1 | 0 |
| test_view_heave [--fixed-fps 60] | 6cde8006 | pass | 36 | 3.4 | 0 |
| test_take_seat | 6cde8006 | pass | 197 | 3.4 | 0 |
| test_dg_alive_fire_e2e | 6cde8006 | pass | 574 | 5.6 | 0 |
| test_dg_works_e2e | 6cde8006 | pass | 215 | 5.6 | 0 |
| test_n_cold_e2e [--fixed-fps 60] | 6cde8006 | pass | 277 | 5.1 | 0 |
| test_n_land_e2e | 6cde8006 | pass | 185 | 5.0 | 0 |
| test_dg_hamlet_unit | 6cde8006 | pass | 34 | 3.2 | 0 |
| test_db_loot_reach | 6cde8006 | pass | 277 | 6.6 | 0 |
| test_db_secret_search | 6cde8006 | pass | 68 | 3.7 | 0 |
| test_db_archer | 6cde8006 | pass | 80 | 3.7 | 0 |
| test_db_bosses_unit | 6cde8006 | pass | 52 | 3.2 | 0 |
| test_hoard_wakes | 6cde8006 | pass | 126 | 4.7 | 0 |
| test_valley_site_dungeons_live_backend | 6cde8006 | pass | 50 | 3.1 | 0 |
| test_crowd_leaves | 6cde8006 | pass | 68 | 3.3 | 0 |
| test_save_scale_recovery_and_migration | 6cde8006 | pass | 34 | 3.2 | 0 |
| test_draw_call_count | 6cde8006 | pass | 251 | 7.2 | 0 |
| test_border_walk_4 | 6cde8006 | pass | 251 | 5.1 | 0 |
| test_arrival_view | 6cde8006 | pass | 184 | 6.4 | 0 |
| test_review_spell_refusal_text | 6cde8006 | pass | 30 | 3.3 | 0 |
| test_n_bread_eases_e2e (once more) [--fixed-fps 60] | 6cde8006 | **FAIL** rc=2 | 161 | 4.6 | 0 |
| test_n_bread_eases_e2e (base) [--fixed-fps 60] | 86ae5988 | **FAIL** rc=2 | 120 | 4.7 | 0 |
| test_vault_cold | 6cde8006 | pass | 54 | 4.9 | 0 |
| test_hamlet_resident_lod | 6cde8006 | pass | 164 | 6.4 | 0 |
| test_prop_collision | 6cde8006 | **FAIL** rc=4 | 98 | 4.5 | 0 |
| test_w_ledger_goods | 6cde8006 | pass | 34 | 3.3 | 0 |
| test_w_forge_game_live | 6cde8006 | pass | 297 | 4.8 | 0 |
| test_ws9_census_dungeon | 6cde8006 | pass | 48 | 4.8 | 0 |
| test_martas_room | 6cde8006 | pass | 114 | 5.8 | 0 |
| test_orientation_save_and_multislot | 6cde8006 | pass | 56 | 3.2 | 0 |
| test_ws3_dialogue_s09 | 6cde8006 | pass | 39 | 3.1 | 0 |
| test_z_one_on_the_way | 6cde8006 | pass | 160 | 4.6 | 0 |
| test_z_stations_kept | 6cde8006 | pass | 36 | 3.2 | 0 |
| test_no_template_words | 6cde8006 | pass | 120 | 5.4 | 0 |
| test_z_first_hour | 6cde8006 | pass | 183 | 5.0 | 0 |
| test_map_stall | 6cde8006 | pass | 203 | 4.6 | 0 |
| test_keys_photo_valley | 6cde8006 | pass | 110 | 4.4 | 0 |
| test_keys_after_the_pack | 6cde8006 | pass | 128 | 5.5 | 0 |
| test_keys_come_back_valley_pairs | 6cde8006 | pass | 247 | 4.8 | 0 |
| test_keys_come_back_pairs_4 | 6cde8006 | pass | 166 | 5.4 | 0 |
| test_first_evening_keys | 6cde8006 | **FAIL** rc=1 | 283 | 6.8 | 0 |
| test_rooms_kinds_1 | 6cde8006 | **FAIL** rc=1 | 164 | 3.2 | 0 |
| test_playtest3_owner_route | 6cde8006 | **FAIL** rc=1 | 60 | 5.1 | 0 |
| test_bow_in_play [--fixed-fps 60] | 6cde8006 | pass | 154 | 4.5 | 0 |
| test_pages_new_day | 6cde8006 | pass | 132 | 4.3 | 0 |
| test_wayside_journey | 6cde8006 | pass | 599 | 4.5 | 0 |
| test_prop_collision (once more) | 6cde8006 | **FAIL** rc=4 | 104 | 4.5 | 0 |
| test_prop_collision (base) | 86ae5988 | **FAIL** rc=4 | 78 | 4.4 | 0 |
| test_story_play_crown_2 | 6cde8006 | pass | 611 | 6.5 | 0 |
| test_story_play_below | 6cde8006 | pass | 776 | 6.4 | 0 |
| test_story_bots | 6cde8006 | pass | 884 | 3.2 | 0 |
| test_valley_matters_3 | 6cde8006 | pass | 293 | 4.9 | 0 |
| test_town_talk_names | 6cde8006 | pass | 48 | 3.2 | 0 |
| test_story_town | 6cde8006 | pass | 44 | 3.2 | 0 |
| test_pleas_play | 6cde8006 | **FAIL** rc=4 | 189 | 4.7 | 0 |
| test_story_ends_by_keys | 6cde8006 | pass | 56 | 3.3 | 0 |
| test_villain_ears | 6cde8006 | pass | 40 | 3.1 | 0 |
| test_wild_scenic_stand | 6cde8006 | **FAIL** rc=1 | 1656 | 5.8 | 0 |
| test_region_left_behind | 6cde8006 | pass | 458 | 5.9 | 0 |
| test_home_town | 6cde8006 | pass | 104 | 3.1 | 0 |
| test_rooms_kinds_1 (once more) | 6cde8006 | **FAIL** rc=1 | 166 | 3.2 | 0 |
| test_first_evening_keys (once more) | 6cde8006 | pass | 305 | 6.4 | 0 |
| test_rooms_kinds_1 (base) | 86ae5988 | **NOT RUN** | 0 |  | 0 |
| test_playtest3_owner_route (once more) | 6cde8006 | **FAIL** rc=1 | 62 | 5.1 | 0 |
| test_playtest3_owner_route (base) | 86ae5988 | **NOT RUN** | 0 |  | 0 |
| test_country_errand | 6cde8006 | pass | 536 | 5.3 | 0 |
| test_place_asks | 6cde8006 | pass | 112 | 3.3 | 0 |
| test_w_bridges | 6cde8006 | pass | 72 | 3.3 | 0 |
| test_sk_old_rites_live | 6cde8006 | pass | 261 | 5.2 | 0 |
| test_we_places_journey | 6cde8006 | pass | 261 | 5.0 | 0 |
| test_wild_scenic | 6cde8006 | pass | 48 | 3.3 | 0 |
| test_wild_country_encounters | 6cde8006 | pass | 373 | 4.8 | 0 |
| test_wild_hunt_journey [--fixed-fps 60] | 6cde8006 | pass | 345 | 5.3 | 0 |
| test_town_own_week | 6cde8006 | pass | 211 | 4.9 | 0 |
| test_cards_keep_their_word | 6cde8006 | pass | 211 | 5.0 | 0 |
| test_road_days | 6cde8006 | pass | 82 | 3.3 | 0 |
| test_town_own_trade | 6cde8006 | pass | 34 | 3.2 | 0 |
| test_pleas_play (once more) | 6cde8006 | **FAIL** rc=4 | 191 | 4.6 | 0 |
| test_pleas_play (base) | 86ae5988 | **FAIL** rc=4 | 181 | 4.6 | 0 |
| test_wild_scenic_stand (once more) | 6cde8006 | **FAIL** rc=1 | 1382 | 5.8 | 0 |
| test_town_plans | 6cde8006 | **FAIL** rc=1 | 38 | 3.3 | 0 |
| test_town_kinds2 | 6cde8006 | pass | 34 | 3.2 | 0 |
| test_plot_crown | 6cde8006 | pass | 321 | 4.8 | 0 |
| test_plot_thread | 6cde8006 | pass | 233 | 3.2 | 0 |
| test_laws_journey | 6cde8006 | pass | 305 | 5.4 | 0 |
| test_wild_scenic_stand (base) | 86ae5988 | **FAIL** rc=1 | 1350 | 5.5 | 0 |
| test_town_plans (once more) | 6cde8006 | **FAIL** rc=1 | 32 | 3.3 | 0 |
| test_town_plans (base) | 86ae5988 | pass | 36 | 3.3 | 0 |
| test_settled_line | 6cde8006 | pass | 132 | 5.6 | 0 |
| test_keys_owner | 6cde8006 | pass | 134 | 5.7 | 0 |
| test_keys_come_back_valley_rest | 6cde8006 | pass | 132 | 4.5 | 0 |
| test_keys_come_back_pairs_5 | 6cde8006 | pass | 146 | 5.3 | 0 |
| test_keys_come_back | 6cde8006 | pass | 134 | 5.5 | 0 |
| test_rooms_kinds_2 | 6cde8006 | **FAIL** rc=1 | 150 | 3.2 | 0 |
| test_people_rules_r29 | 6cde8006 | pass | 38 | 3.1 | 0 |
| test_fight_by_keys [--fixed-fps 60] | 6cde8006 | pass | 62 | 5.3 | 0 |
| test_playtest3_wave1 | 6cde8006 | pass | 60 | 5.2 | 0 |
| test_rumours_model | 6cde8006 | pass | 36 | 3.1 | 0 |
| test_story_play_below_2 | 6cde8006 | pass | 748 | 6.6 | 0 |
| test_story_play_faith | 6cde8006 | pass | 900 | 6.5 | 0 |
| test_story_claim | 6cde8006 | pass | 36 | 3.1 | 0 |
| test_rooms_kinds_2 (once more) | 6cde8006 | **FAIL** rc=1 | 148 | 3.2 | 0 |
| test_orientation_never_sticks | 6cde8006 | pass | 30 | 3.2 | 0 |
| test_ws3_bribe_kept | 6cde8006 | pass | 48 | 3.3 | 0 |
| test_first_morning | 6cde8006 | pass | 152 | 4.7 | 0 |
| test_quest_where | 6cde8006 | pass | 132 | 4.6 | 0 |
| test_z_view_kept | 6cde8006 | pass | 223 | 4.8 | 0 |
| test_chroniclers | 6cde8006 | pass | 76 | 3.2 | 0 |
| test_valley_matters_4 | 6cde8006 | pass | 112 | 4.5 | 0 |
| test_town_remembers | 6cde8006 | pass | 38 | 3.1 | 0 |
| test_story_marks | 6cde8006 | pass | 265 | 4.9 | 0 |
| test_pleas_play_2 | 6cde8006 | **FAIL** rc=3 | 215 | 5.1 | 0 |
| test_grain_carts | 6cde8006 | pass | 32 | 3.2 | 0 |
| test_villains_hear_journey | 6cde8006 | pass | 618 | 5.0 | 0 |
| test_rooms_kinds_2 (base) | 86ae5988 | **NOT RUN** | 0 |  | 0 |
| test_pleas_play_2 (once more) | 6cde8006 | **FAIL** rc=3 | 231 | 5.2 | 0 |
| test_pleas_play_2 (base) | 86ae5988 | **FAIL** rc=3 | 186 | 5.0 | 0 |
| test_we_sickness_journey | 6cde8006 | pass | 257 | 4.9 | 0 |
| test_stop_and_ask_tithe | 6cde8006 | pass | 656 | 4.9 | 0 |
| test_envoys | 6cde8006 | **FAIL** rc=1 | 453 | 4.9 | 0 |
| test_war_march | 6cde8006 | pass | 333 | 4.9 | 0 |
| test_life_births_deaths | 6cde8006 | pass | 397 | 4.7 | 0 |
| test_life_law | 6cde8006 | **FAIL** rc=1 | 768 | 4.7 | 0 |
| test_sk_magic_foes | 6cde8006 | pass | 303 | 5.0 | 0 |
| test_life_friends | 6cde8006 | pass | 239 | 4.8 | 0 |
| test_envoys (once more) | 6cde8006 | **FAIL** rc=1 | 463 | 4.8 | 0 |
| test_envoys (base) | 86ae5988 | **FAIL** rc=1 | 459 | 5.1 | 0 |
| test_life_law (once more) | 6cde8006 | pass | 445 | 4.9 | 0 |

**test_n_bread_eases_e2e [--fixed-fps 60]** @ 6cde8006 (rc=2, 157 s)
```
  [FAIL] BE03 :: while it is dear and falls the keeper has a word for it -- on 0 of 5 such days
  [FAIL] BE07 :: whenever a ruler's grain is on the road the keeper tells of it -- 9 days with a cart on the road
```

**test_n_bread_eases_e2e (once more) [--fixed-fps 60]** @ 6cde8006 (rc=2, 161 s)
```
  [FAIL] BE03 :: while it is dear and falls the keeper has a word for it -- on 0 of 5 such days
  [FAIL] BE07 :: whenever a ruler's grain is on the road the keeper tells of it -- 9 days with a cart on the road
```

**test_n_bread_eases_e2e (base) [--fixed-fps 60]** @ 86ae5988 (rc=2, 120 s)
```
  [FAIL] BE03 :: while it is dear and falls the keeper has a word for it -- on 0 of 5 such days
  [FAIL] BE07 :: whenever a ruler's grain is on the road the keeper tells of it -- 9 days with a cart on the road
```

**test_prop_collision** @ 6cde8006 (rc=4, 98 s)
```
  [FAIL] SHAPE :: 16 grounded props to check (10 placed, the raided cart, 5 waystone stones) — found 18
  [FAIL] REACH :: hunters_trailhead opens from 1.5 m beyond its use point, a spot 1.38 m clear of every prop box — open=false nearest=hunters_trailhead
  [FAIL] REACH :: wildlife_tracking_blind opens from 1.5 m beyond its use point, a spot 1.25 m clear of every prop box — open=false nearest=wildlife_tracking_blind
  [FAIL] REACH :: every mechanic on a grounded prop still opens (17 of them) — 15/17
SUMMARY 41/45
```

**test_first_evening_keys** @ 6cde8006 (rc=1, 283 s)
```
FAIL FE5 he strikes a man dead by the mouse -- { "swings": 100, "deeds": ["Assault x7", "Defeat x3", "Assault x6", "Assault x6", "Defeat x3", "Assault x6", "Assault x6", "Assault x6", "Defeat x3", "Assault x5"] }
```

**test_rooms_kinds_1** @ 6cde8006 (rc=1, 164 s)
```
  [FAIL] ROOM mine_head            1   open 24 taken 17% uses 2 pieces 4 | mend 1 | loose 3 moved [] left ["bed"] # mend: 1 of 3 sets left out: mend it by hand
  [FAIL] ROOM hold_store           1 P open 52 taken 21% uses 2 pieces 8 | clip 2 | loose 0 moved [] left [] # clip: small_sack in the building 10 at (38, 23, 102); small_sack in the building 10 at (108, 23, 102)
  [FAIL] ROOM hold_store           2 P open 52 taken 21% uses 2 pieces 8 | clip 2 | loose 0 moved [] left [] # clip: small_sack in the building 10 at (38, 23, 102); small_sack in the building 10 at (108, 23, 102)
  [FAIL] ROOM hold_store           3 P open 52 taken 21% uses 2 pieces 8 | clip 2 | loose 0 moved [] left [] # clip: small_sack in the building 10 at (38, 23, 102); small_sack in the building 10 at (108, 23, 102)
```

**test_playtest3_owner_route** @ 6cde8006 (rc=1, 60 s)
```
[FAIL] [ROUTE-B1] inn murder triggers Kill deed, Rusk summon, and Belorgard murder warrant (r2=killed rusk=false bounty=211)
OWNER_ROUTE_SUMMARY: 11/12 PASS, 1 FAIL
```

**test_prop_collision (once more)** @ 6cde8006 (rc=4, 104 s)
```
  [FAIL] SHAPE :: 16 grounded props to check (10 placed, the raided cart, 5 waystone stones) — found 18
  [FAIL] REACH :: hunters_trailhead opens from 1.5 m beyond its use point, a spot 1.38 m clear of every prop box — open=false nearest=hunters_trailhead
  [FAIL] REACH :: wildlife_tracking_blind opens from 1.5 m beyond its use point, a spot 1.25 m clear of every prop box — open=false nearest=wildlife_tracking_blind
  [FAIL] REACH :: every mechanic on a grounded prop still opens (17 of them) — 15/17
SUMMARY 41/45
```

**test_prop_collision (base)** @ 86ae5988 (rc=4, 78 s)
```
  [FAIL] SHAPE :: 16 grounded props to check (10 placed, the raided cart, 5 waystone stones) — found 18
  [FAIL] REACH :: hunters_trailhead opens from 1.5 m beyond its use point, a spot 1.38 m clear of every prop box — open=false nearest=hunters_trailhead
  [FAIL] REACH :: wildlife_tracking_blind opens from 1.5 m beyond its use point, a spot 1.25 m clear of every prop box — open=false nearest=wildlife_tracking_blind
  [FAIL] REACH :: every mechanic on a grounded prop still opens (17 of them) — 15/17
SUMMARY 41/45
```

**test_pleas_play** @ 6cde8006 (rc=4, 189 s)
```
FAIL PP2 : ended by his own choice -- [[], "active", "", [{ "due": true, "step": 2, "stage": "it 0", "goal": "In Answer to Yours: Goodman Tull, the green.", "prompt": "[@interact] Read the notice board", "pins": ["The Road In: Down the Meadow Road", "The Road In: A Cup at the Sunken Flagon", "The Road In: A Night Under the Flagon\'s Roof", "The Road In: Bread, Nails and Notices", "The Road In: Ser Aldric\'s Yard", "The Road In: Smoke over the Watchtower Crag", "The Road In: A Horse Called Bramble", "The Road In: The Barrow Mouth", "Sigurd of Zanaedor asks for you (What You Left Behind)", "Goodman Tull (In Answer to Yours)"], "compass_goal": false, "missing": "no pin says where \'An answer has come from the capital\' goes on" }]]
FAIL PP3 F5 and F9 in the middle -- 
FAIL PP4 a week later -- 
PASS PP5 0 SCRIPT ERROR -- []
FAIL PP6 it is one of the kinds the town can ask (which one is the world's: every kind is ended in test_pleas_live) -- 
```

**test_wild_scenic_stand** @ 6cde8006 (rc=1, 1656 s)
```
FAIL ST3 letter_trees in the saddle  [up true, rode to 1.3 m, down false, '[@interact] Dismount at the trees with letters on']
FAIL ST4 letter_trees by night  [00:00, 3.0 m short, '[@interact] Rein in at the trees with letters on', 0 lights]
FAIL ST2 petal_weir on foot by day  [seen from 45 m false, 3.0 m short, '[@interact] Rein in at the weir of petals' | By the end you have a voice like a clerk. It is quieter than when you began. (Quiet dead: trouble on the road is less likely to find you.)]
FAIL ST3 petal_weir in the saddle  [up false, rode to 2.8 m, down true, '']
FAIL ST5 petal_weir after a load it stands as it was left  [{ "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"clear_head\": 1998, \"light_feet\": 1996, \"quiet_dead\": 1998 }", "used": "[\"sc:answering_hollow|call\", \"sc:bell_field|ring\", \"sc:chamois_stair|sit\", \"sc:letter_trees|under\", \"wc:sc:answering_hollow:-620_-416|reveal\", \"wc:sc:bell_field:950_66|reveal\", \"wc:sc:chamois_stair:953_-228|reveal\"]", "place": "{  }" } | { "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"clear_head\": 1998, \"light_feet\": 1996, \"quiet_dead\": 1998 }", "used": "[]", "place": "{  }" }]
PASS ST6 no SCRIPT ERROR; never through the floor  [0 [] falls 0]
```

**test_rooms_kinds_1 (once more)** @ 6cde8006 (rc=1, 166 s)
```
  [FAIL] ROOM mine_head            1   open 24 taken 17% uses 2 pieces 4 | mend 1 | loose 3 moved [] left ["bed"] # mend: 1 of 3 sets left out: mend it by hand
  [FAIL] ROOM hold_store           1 P open 52 taken 21% uses 2 pieces 8 | clip 2 | loose 0 moved [] left [] # clip: small_sack in the building 10 at (38, 23, 102); small_sack in the building 10 at (108, 23, 102)
  [FAIL] ROOM hold_store           2 P open 52 taken 21% uses 2 pieces 8 | clip 2 | loose 0 moved [] left [] # clip: small_sack in the building 10 at (38, 23, 102); small_sack in the building 10 at (108, 23, 102)
  [FAIL] ROOM hold_store           3 P open 52 taken 21% uses 2 pieces 8 | clip 2 | loose 0 moved [] left [] # clip: small_sack in the building 10 at (38, 23, 102); small_sack in the building 10 at (108, 23, 102)
```

**test_rooms_kinds_1 (base)** @ 86ae5988 (rc=-2, 0 s)
```
no such suite on this commit
```

**test_playtest3_owner_route (once more)** @ 6cde8006 (rc=1, 62 s)
```
[FAIL] [ROUTE-B1] inn murder triggers Kill deed, Rusk summon, and Belorgard murder warrant (r2=killed rusk=false bounty=211)
OWNER_ROUTE_SUMMARY: 11/12 PASS, 1 FAIL
```

**test_playtest3_owner_route (base)** @ 86ae5988 (rc=-2, 0 s)
```
no such suite on this commit
```

**test_pleas_play (once more)** @ 6cde8006 (rc=4, 191 s)
```
FAIL PP2 : ended by his own choice -- [[], "active", "", [{ "due": true, "step": 2, "stage": "it 0", "goal": "In Answer to Yours: Goodman Tull, the green.", "prompt": "[@interact] Read the notice board", "pins": ["The Road In: Down the Meadow Road", "The Road In: A Cup at the Sunken Flagon", "The Road In: A Night Under the Flagon\'s Roof", "The Road In: Bread, Nails and Notices", "The Road In: Ser Aldric\'s Yard", "The Road In: Smoke over the Watchtower Crag", "The Road In: A Horse Called Bramble", "The Road In: The Barrow Mouth", "Sigurd of Zanaedor asks for you (What You Left Behind)", "Goodman Tull (In Answer to Yours)"], "compass_goal": false, "missing": "no pin says where \'An answer has come from the capital\' goes on" }]]
FAIL PP3 F5 and F9 in the middle -- 
FAIL PP4 a week later -- 
PASS PP5 0 SCRIPT ERROR -- []
FAIL PP6 it is one of the kinds the town can ask (which one is the world's: every kind is ended in test_pleas_live) -- 
```

**test_pleas_play (base)** @ 86ae5988 (rc=4, 181 s)
```
FAIL PP2 : ended by his own choice -- [[], "active", "", [{ "due": true, "step": 2, "stage": "it 0", "goal": "In Answer to Yours: Goodman Tull, the green.", "prompt": "[@interact] Read the notice board", "pins": ["The Road In: Down the Meadow Road", "The Road In: A Cup at the Sunken Flagon", "The Road In: A Night Under the Flagon\'s Roof", "The Road In: Bread, Nails and Notices", "The Road In: Ser Aldric\'s Yard", "The Road In: Smoke over the Watchtower Crag", "The Road In: A Horse Called Bramble", "The Road In: The Barrow Mouth", "Sigurd of Zanaedor asks for you (What You Left Behind)", "Goodman Tull (In Answer to Yours)"], "compass_goal": false, "missing": "no pin says where \'An answer has come from the capital\' goes on" }]]
FAIL PP3 F5 and F9 in the middle -- 
FAIL PP4 a week later -- 
PASS PP5 0 SCRIPT ERROR -- []
FAIL PP6 it is one of the kinds the town can ask (which one is the world's: every kind is ended in test_pleas_live) -- 
```

**test_wild_scenic_stand (once more)** @ 6cde8006 (rc=1, 1382 s)
```
FAIL ST3 letter_trees in the saddle  [up true, rode to 1.6 m, down false, '[@interact] Dismount at the trees with letters on']
FAIL ST4 letter_trees by night  [23:00, 2.9 m short, '[@interact] Rein in at the trees with letters on', 0 lights]
FAIL ST2 petal_weir on foot by day  [seen from 45 m false, 2.9 m short, '[@interact] Rein in at the weir of petals' | By the end you have a voice like a clerk. It is quieter than when you began. (Quiet dead: trouble on the road is less likely to find you.)]
FAIL ST3 petal_weir in the saddle  [up false, rode to 2.8 m, down true, '']
FAIL ST5 petal_weir after a load it stands as it was left  [{ "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"clear_head\": 1998, \"light_feet\": 1996, \"quiet_dead\": 1998 }", "used": "[\"sc:answering_hollow|call\", \"sc:bell_field|ring\", \"sc:chamois_stair|sit\", \"sc:letter_trees|under\", \"wc:sc:answering_hollow:-620_-416|reveal\", \"wc:sc:bell_field:950_66|reveal\", \"wc:sc:chamois_stair:953_-228|reveal\"]", "place": "{  }" } | { "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"clear_head\": 1998, \"light_feet\": 1996, \"quiet_dead\": 1998 }", "used": "[]", "place": "{  }" }]
FAIL ST3 dew_mirror in the saddle  [up true, rode to 1.6 m, down false, '[@interact] Kneel at the edge of the pond']
FAIL ST3 tuning_field in the saddle  [up true, rode to 1.5 m, down false, '[@interact] Dismount at the tuning field']
FAIL ST4 tuning_field by night  [23:00, 2.9 m short, '[@interact] Rein in at the tuning field', 0 lights]
FAIL ST2 hour_graves on foot by day  [seen from 45 m true, 2.9 m short, '[@interact] Rein in at the family of the hours' | It is a tune by the time you reach the end. You did not make it up. It was in the order in which they stood. (Glass chime: your horse hears your whistle from twice as far.)]
FAIL ST3 hour_graves in the saddle  [up false, rode to 2.9 m, down true, '']
FAIL ST5 hour_graves after a load it stands as it was left  [{ "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"clear_head\": 1998, \"downs_claim\": 1999, \"fey_luck\": 1998, \"glass_chime\": 2001, \"light_feet\": 1996, \"quiet_dead\": 1998, \"warm_bones\": 2001 }", "used": "[\"sc:dew_mirror|drink\", \"sc:down_moon|lime\", \"sc:long_table|eat\", \"sc:rose_window|stand\", \"sc:tuning_field|play\", \"wc:sc:dew_mirror:153_592|reveal\", \"wc:sc:down_moon:579_310|reveal\", \"wc:sc:long_table:-477_471|reveal\", \"wc:sc:petal_weir:-240_617|reveal\", \"wc:sc:rose_window:741_65|reveal\"]", "place": "{  }" } | { "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"clear_head\": 1998, \"downs_claim\": 1999, \"fey_luck\": 1998, \"glass_chime\": 2001, \"light_feet\": 1996, \"quiet_dead\": 1998, \"warm_bones\": 2001 }", "used": "[]", "place": "{  }" }]
FAIL ST3 scarecrow_wedding in the saddle  [up true, rode to 0.7 m, down false, '[@interact] Take a place among the guests']
PASS ST6 no SCRIPT ERROR; never through the floor  [0 [] falls 0]
```

**test_town_plans** @ 6cde8006 (rc=1, 38 s)
```
FAIL TP1 three arrivals, one planning, the same towns as planned there  [1 plannings, 31 businesses, 18 headlines]
FAIL TP2 a town grown rich is planned anew at the next arrival  [1 plannings]
FAIL TP3 replan() plans again
RESULT town_plans 3 FAILED
```

**test_wild_scenic_stand (base)** @ 86ae5988 (rc=1, 1350 s)
```
FAIL ST3 petal_weir in the saddle  [up true, rode to 1.1 m, down false, '[@interact] Dismount at the weir of petals']
FAIL ST4 petal_weir by night  [23:00, 2.9 m short, '[@interact] Rein in at the weir of petals', 0 lights]
FAIL ST2 long_table on foot by day  [seen from 45 m false, 2.9 m short, '[@interact] Rein in at the table under the trees' | The petals think about it. Then they turn, all of them, towards you. (A small wish: keepers ask you a little less today.)]
FAIL ST3 long_table in the saddle  [up false, rode to 2.8 m, down true, '']
FAIL ST5 long_table after a load it stands as it was left  [{ "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"clear_head\": 1998, \"light_feet\": 1996, \"quiet_dead\": 1998, \"small_wish\": 1999 }", "used": "[\"sc:answering_hollow|call\", \"sc:bell_field|ring\", \"sc:chamois_stair|sit\", \"sc:letter_trees|under\", \"sc:petal_weir|ask\", \"wc:sc:answering_hollow:-620_-416|reveal\", \"wc:sc:bell_field:950_66|reveal\", \"wc:sc:chamois_stair:953_-228|reveal\", \"wc:sc:letter_trees:-624_-617|reveal\"]", "place": "{  }" } | { "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"clear_head\": 1998, \"light_feet\": 1996, \"quiet_dead\": 1998, \"small_wish\": 1999 }", "used": "[]", "place": "{  }" }]
FAIL ST3 dew_mirror in the saddle  [up true, rode to 1.3 m, down false, '[@interact] Dismount at the mirror pond']
FAIL ST4 dew_mirror by night  [23:00, 2.9 m short, '[@interact] Rein in at the mirror pond', 0 lights]
FAIL ST2 down_moon on foot by day  [seen from 45 m true, 3.0 m short, '[@interact] Rein in at the moon on the down' | It tastes of grass and nothing at all. You have a wet nose, and so do they.]
FAIL ST3 down_moon in the saddle  [up false, rode to 2.8 m, down true, '']
FAIL ST5 down_moon after a load it stands as it was left  [{ "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"clear_head\": 1998, \"light_feet\": 1996, \"quiet_dead\": 1998, \"small_wish\": 1999 }", "used": "[\"sc:dew_mirror|drink\", \"wc:sc:long_table:-477_471|reveal\"]", "place": "{  }" } | { "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"clear_head\": 1998, \"light_feet\": 1996, \"quiet_dead\": 1998, \"small_wish\": 1999 }", "used": "[]", "place": "{  }" }]
FAIL ST3 hour_graves in the saddle  [up true, rode to 1.1 m, down true, '']
FAIL ST3 scarecrow_wedding in the saddle  [up true, rode to 1.6 m, down false, '[@interact] Dismount at the scarecrows' wedding']
FAIL ST4 scarecrow_wedding by night  [23:00, 2.9 m short, '[@interact] Rein in at the scarecrows' wedding', 0 lights]
FAIL ST2 hay_cathedral on foot by day  [seen from 45 m true, 3.0 m short, '[@interact] Rein in at the last haystack' | You do it rather well. One hat falls off, at the right moment. (Fair meeting: keepers ask you a little less today.)]
FAIL ST3 hay_cathedral in the saddle  [up false, rode to 2.8 m, down true, '']
FAIL ST5 hay_cathedral after a load it stands as it was left  [{ "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2002, \"clear_head\": 1998, \"fair_meeting\": 2005, \"glass_chime\": 2001, \"light_feet\": 1996, \"patience\": 2003, \"quiet_dead\": 2003, \"safe_passage\": 2004, \"small_wish\": 1999, \"storm_sense\": 2005, \"warm_bones\": 2001 }", "used": "[\"sc:acorn_bank|deposit\", \"sc:echo_saw|stop\", \"sc:horse_poles|tie\", \"sc:hour_graves|wait\", \"sc:kings_picnic|eat\", \"sc:rose_window|stand\", \"sc:scarecrow_wedding|toast\", \"sc:sky_drum|question\", \"sc:tuning_field|play\", \"wc:sc:acorn_bank:-859_39|reveal\", \"wc:sc:down_moon:579_310|reveal\", \"wc:sc:echo_saw:-955_184|reveal\", \"wc:sc:horse_poles:343_548|reveal\", \"wc:sc:hour_graves:-39_362|reveal\", \"wc:sc:kings_picnic:959_330|reveal\", \"wc:sc:rose_window:741_65|reveal\", \"wc:sc:sky_drum:242_395|reveal\", \"wc:sc:tuning_field:-549_-278|reveal\"]", "place": "{  }" } | { "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2002, \"clear_head\": 1998, \"fair_meeting\": 2005, \"glass_chime\": 2001, \"light_feet\": 1996, \"patience\": 2003, \"quiet_dead\": 2003, \"safe_passage\": 2004, \"small_wish\": 1999, \"storm_sense\": 2005, \"warm_bones\": 2001 }", "used": "[]", "place": "{  }" }]
PASS ST6 no SCRIPT ERROR; never through the floor  [0 [] falls 0]
```

**test_town_plans (once more)** @ 6cde8006 (rc=1, 32 s)
```
FAIL TP1 three arrivals, one planning, the same towns as planned there  [1 plannings, 31 businesses, 18 headlines]
FAIL TP2 a town grown rich is planned anew at the next arrival  [1 plannings]
FAIL TP3 replan() plans again
RESULT town_plans 3 FAILED
```

**test_rooms_kinds_2** @ 6cde8006 (rc=1, 150 s)
```
  [FAIL] ROOM trading_post         1 P open 28 taken 30% uses 2 pieces 12 | way 1 | loose 1 moved [["barrel",[0,2]]] left [] # way: shop_counter_merchant 12
```

**test_rooms_kinds_2 (once more)** @ 6cde8006 (rc=1, 148 s)
```
  [FAIL] ROOM trading_post         1 P open 28 taken 30% uses 2 pieces 12 | way 1 | loose 1 moved [["barrel",[0,2]]] left [] # way: shop_counter_merchant 12
```

**test_pleas_play_2** @ 6cde8006 (rc=3, 215 s)
```
FAIL PP2 : ended by his own choice -- [[], "active", "", [{ "due": true, "step": 4, "stage": "it 0", "goal": "In Answer to Yours: Goodman Tull, the green.", "prompt": "[@interact] Read the notice board", "pins": ["The Road In: Down the Meadow Road", "The Road In: A Cup at the Sunken Flagon", "The Road In: A Night Under the Flagon\'s Roof", "The Road In: Bread, Nails and Notices", "The Road In: Ser Aldric\'s Yard", "The Road In: Smoke over the Watchtower Crag", "The Road In: A Horse Called Bramble", "The Road In: The Barrow Mouth", "Dagna of Gwynorwick asks for you (What You Left Behind)", "Goodman Tull (In Answer to Yours)"], "compass_goal": false, "missing": "no pin says where \'An answer has come from the capital\' goes on" }]]
FAIL PP4 a week later -- 
PASS PP5 0 SCRIPT ERROR -- []
FAIL PP6 it is one of the kinds the town can ask (which one is the world's: every kind is ended in test_pleas_live) -- 
```

**test_rooms_kinds_2 (base)** @ 86ae5988 (rc=-2, 0 s)
```
no such suite on this commit
```

**test_pleas_play_2 (once more)** @ 6cde8006 (rc=3, 231 s)
```
FAIL PP2 : ended by his own choice -- [[], "active", "", [{ "due": true, "step": 4, "stage": "it 0", "goal": "In Answer to Yours: Goodman Tull, the green.", "prompt": "[@interact] Read the notice board", "pins": ["The Road In: Down the Meadow Road", "The Road In: A Cup at the Sunken Flagon", "The Road In: A Night Under the Flagon\'s Roof", "The Road In: Bread, Nails and Notices", "The Road In: Ser Aldric\'s Yard", "The Road In: Smoke over the Watchtower Crag", "The Road In: A Horse Called Bramble", "The Road In: The Barrow Mouth", "Dagna of Gwynorwick asks for you (What You Left Behind)", "Goodman Tull (In Answer to Yours)"], "compass_goal": false, "missing": "no pin says where \'An answer has come from the capital\' goes on" }]]
FAIL PP4 a week later -- 
PASS PP5 0 SCRIPT ERROR -- []
FAIL PP6 it is one of the kinds the town can ask (which one is the world's: every kind is ended in test_pleas_live) -- 
```

**test_pleas_play_2 (base)** @ 86ae5988 (rc=3, 186 s)
```
FAIL PP2 : ended by his own choice -- [[], "active", "", [{ "due": true, "step": 4, "stage": "it 0", "goal": "In Answer to Yours: Goodman Tull, the green.", "prompt": "[@interact] Read the notice board", "pins": ["The Road In: Down the Meadow Road", "The Road In: A Cup at the Sunken Flagon", "The Road In: A Night Under the Flagon\'s Roof", "The Road In: Bread, Nails and Notices", "The Road In: Ser Aldric\'s Yard", "The Road In: Smoke over the Watchtower Crag", "The Road In: A Horse Called Bramble", "The Road In: The Barrow Mouth", "Dagna of Gwynorwick asks for you (What You Left Behind)", "Goodman Tull (In Answer to Yours)"], "compass_goal": false, "missing": "no pin says where \'An answer has come from the capital\' goes on" }]]
FAIL PP4 a week later -- 
PASS PP5 0 SCRIPT ERROR -- []
FAIL PP6 it is one of the kinds the town can ask (which one is the world's: every kind is ended in test_pleas_live) -- 
```

**test_envoys** @ 6cde8006 (rc=1, 453 s)
```
FAIL [EMBASSY] the card says who asks what, both hosts, and until when  (A tribute is asked / the Empire of Loriholt / Leave /  / The envoy of the Empire of Loriholt does not sit down. "My lord asks 81 coin, for the peace between us, and does not ask it twice." Sent home without it, they may come back with their host. He waits until 00:00, 5 days from now; silence sends him home too. / Their ruler / Yvain of Fenuholt / Can call out / 350 men / Our host / 40 men /  /  / Pay the tribute / 81 coin; the crown's standing suffers a little, and their ruler is content / Send him home without a coin / A bold ruler may make war of it / Let him wait / Asked again tomorrow / )
```

**test_life_law** @ 6cde8006 (rc=1, 768 s)
```
FAIL LW14 a disguised theft with nobody close is not identified  [witnesses=0 identified=? bounty 0]
FAIL LW15 an honest stall refuses the stolen goods  [fence_sale]
FAIL LW16 undisguised, the next theft is named and posts a bounty  [bounty 0]
FAIL LW17 disguised, the watch holding the warrant leaves the player be  [warrant=false pursued=false]
FAIL LW18 the fence buys the later stolen goods  [0 goods, +0]
FAIL LW19 the assize: plead guilty, witnesses counted, a verdict, charges and warrant closed, a bounded fine or a sentence  [prompt '[@interact] Go before the assize' verdict= eyewitnesses=0 hearsay=0 bounty 0->0 fine=0 serving=false]
FAIL LW21 a night later the syndicate's heat falls back toward where it started  [0.30 -> 0.30 after 0 min]
```

**test_envoys (once more)** @ 6cde8006 (rc=1, 463 s)
```
FAIL [EMBASSY] the card says who asks what, both hosts, and until when  (A tribute is asked / the Empire of Loriholt / Leave /  / The envoy of the Empire of Loriholt does not sit down. "My lord asks 81 coin, for the peace between us, and does not ask it twice." Sent home without it, they may come back with their host. He waits until 00:00, 5 days from now; silence sends him home too. / Their ruler / Yvain of Fenuholt / Can call out / 350 men / Our host / 40 men /  /  / Pay the tribute / 81 coin; the crown's standing suffers a little, and their ruler is content / Send him home without a coin / A bold ruler may make war of it / Let him wait / Asked again tomorrow / )
```

**test_envoys (base)** @ 86ae5988 (rc=1, 459 s)
```
FAIL [EMBASSY] the card says who asks what, both hosts, and until when  (A tribute is asked / the Empire of Loriholt / Leave /  / The envoy of the Empire of Loriholt does not sit down. "My lord asks 81 coin, for the peace between us, and does not ask it twice." Sent home without it, they may come back with their host. He waits until 00:00, 5 days from now; silence sends him home too. / Their ruler / Yvain of Fenuholt / Can call out / 350 men / Our host / 40 men /  /  / Pay the tribute / 81 coin; the crown's standing suffers a little, and their ruler is content / Send him home without a coin / A bold ruler may make war of it / Let him wait / Asked again tomorrow / )
```
