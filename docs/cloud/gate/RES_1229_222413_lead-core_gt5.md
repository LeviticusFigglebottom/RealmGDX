# Result 1229_222413_lead-core_gt5 (final, 03:42 UTC, by GT5; 120 of 119)
- taken by GT5, 2026-12-29 22:52 UTC
- **DONE, 03:42 UTC: all 100 rows of part 3 from 3 to 597, and row 1023. 89 green, 12 red** (each below): 5 are new and the TEST's fault (n_water_rules, hud_layout, old_deeds_live, key_as_told, sk_acts_keys), 6 are old, red on 86ae5988 too (pack_dungeon_e2e, text_fit_world_cards, site_content, valley_town_voices, life_house_inside, war_preset_dark), **one is a new fault of the game: town_trade_rooms, the smith**, green again on 160fd36d of the second round.
- Part 3, rows named by GT5 so far: 3 to 597 (every sixth). GT10 has 705 to 1089 from the end; rows 603 to 699 are still nobody's: GT10, if you are there first, take them from 699 downwards.
- **RED, NEW, row 1023 test_n_water_rules, 4 of 50 rows (all SADDLE):** green on 86ae5988 and on fed5ee5c, red on 6cde8006 (and on 45b7a5c5, asked by motion-dry): **the TEST's fault, not the game's, proved:** 20 frames after vm.mount() he is still climbing on (7 frames more, here), and a blow then puts him back on the ground, as the new break_off wants. The same test with a wait until vm._getting_on(slot) is null is 50 of 50 on 6cde8006 (row PROBE in RES_1229_224505_motion-dry_gt5). Cure: that wait in place of the second _frames(20).
- **RED, NEW, row 165 test_hud_layout: 136 of 136 checks green, but 8 SCRIPT ERRORs, which the CI counts.** The test's fault: its stand-in _CompassActor has no is_down(), which settled_line.gd:13 (the interface lane's lasting line, not on 86ae5988) now asks of whoever plays. A real player has it. Cure: `func is_down() -> bool: return false` in _CompassActor (test_hud_layout.gd). Not tried.
- **RED, OLD, row 177 test_pack_dungeon_e2e, DK1:** red twice on 6cde8006 and in the same words on 86ae5988. The region gives no place of a kind the test looks for (slot -1), so the rest of its row is not tried; not of this build.
- **RED ONCE, OLD, row 201 test_text_fit_world_cards:** red once and green once on 6cde8006, red with the same words and numbers on 86ae5988. On the notice board 'Bounty warrant · Open' is 2 px too wide (196 of 194) at 914x514, at every text size; presumably it shows only when such a writ hangs there. Small, for the interface lane: a little more room or a shorter word.
- **RED, OLD, row 297 test_site_content, SC1: 8 of 2352 dungeon plans fall short:** a missing ring in 7 (1 delve, 6 deep_delve; all in smugglers_cove), a missing hidden thing in 1 deep_delve. SC2 green. 86ae5988 gives the same 8 of 2352.
- **RED, OLD, row 351 test_valley_town_voices, TV3:** the same four fire barks and the same words as on batch 9 (9ea60e94, RES_1225_111441_z-b9-core_gt4, where GT4 has the cause): the passers-by have four lines about a fire and then are silent. 86ae5988 is red in the same words (00:38 UTC).
- **RED, NEW, row 345 test_old_deeds_live, 16 of 17: the TEST's fault, proved; the save is right.** Green on 86ae5988, red three times on 6cde8006. The rows PROBE print it: the test moves the Chronicle on by 356 days without s.sync_all(), so at its first look the town still lives on day 3966 (Sibley Sallow keeps the granary) and only catches up to day 4322 during that look (Orabel, her sister, since day 4186). Before the save and after the load the town is the same to the letter: day 4322, Orabel. On 86ae5988 the lag is there too, only nobody took that post over in those days. Cure: s.sync_all() after the last run_to_tick, before `var before`.
- **RED, NEW, row 387 test_key_as_told, 7 of 13:** KT2, KT2b, KT3, KT4, KT7, KT8, the same six as on 160fd36d. INTERFACE has the cause: in a new journey the bed at the Flagon is had at the bar, no longer at the door where the test asks. The test's, not the game's. Its mended form is on claude/prod-ui-r29-second 0a1e37fc and runs next here (RES_1230_012937_ui-told_gt5). No run on 86ae5988, by their word.
- **RED, OLD, row 417 test_life_house_inside, HI0 (1 of 2):** three houses of the open country (one in each of three hamlets: hamlet_1_b24, hamlet_2_b12, hamlet_3_b9) have no inside with bed, chest and hearth; the suite ends there, so its other rows did not run. 86ae5988 has the same three houses in the same words.
- **RED, NEW, row 441 test_sk_acts_keys, 5 of 9, 11 SCRIPT ERRORs, all one:** the test's Yard (its stand-in for the scene) has no fight_archetype(slot), which DungeonFight.pick_target asks since the new rule for the downed (dungeon_fight.gd:94; its own list of what a host must answer names it, line 16). The living valley and the vault have it. **The test's fault, proved:** with that one function in the Yard (`func fight_archetype(_s: int) -> String: return "unarmed"`) it is 9 of 9 on 6cde8006 with no SCRIPT ERROR (row PROBE). 86ae5988 is green.
- **RED, NEW, row 525 test_town_trade_rooms, VR3 smithy (32 of 33):** he faces the smith at 1.3 m and the key says 'Look at the small anvil', so he cannot trade from there. A fault of the GAME. Mended in the second round: green on claude/prod-ui-r29-second 160fd36d (GT6). 86ae5988 is green, so it came since the owner's build.
- **RED, OLD, row 561 test_war_preset_dark, one row, MARCH:** at 08:00 the host does not ask him to fall in; all the rest of that war is green, the battle opens around him, the envoy comes, the peace is made. Red twice on 6cde8006 and on 86ae5988 with the same lines. The log shows the battle under way already when the test starts to wait for 08:00 ('the inn did not ask .. battle true'): it looks as if the host's card came and was shut by the test's own _close_cards after the night, so he fell in without it. Not traced further.
- branch: claude/cloud-z-r29 @ 6cde8006; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| mouse_capture_lint check | PASS | 1 | 0.0 | 0 | 0 |
| test_we_sight | PASS | 46 | 3.0 | 0 | 0 |
| test_valley_ground | PASS | 146 | 3.1 | 0 | 0 |
| test_weather_acts | PASS | 41 | 3.0 | 0 | 0 |
| test_we_land_snow | PASS | 41 | 3.0 | 0 | 0 |
| test_boles | PASS | 41 | 3.0 | 0 | 0 |
| test_shots_and_shrubs | PASS | 112 | 4.3 | 0 | 0 |
| test_aldric_sweep | PASS | 178 | 4.3 | 0 | 0 |
| test_mod_pack_multi_layer_stress | PASS | 1 | 0.0 | 0 | 1 |
| test_q13_round_and_debt | PASS | 75 | 3.0 | 0 | 0 |
| test_config_live_combat | PASS | 42 | 3.0 | 0 | 0 |
| test_camp_e2e | PASS | 383 | 4.2 | 0 | 0 |
| test_pack_refs | PASS | 47 | 3.1 | 0 | 0 |
| test_world_grammar | PASS | 69 | 3.2 | 0 | 0 |
| test_preset_rules_reach | PASS | 57 | 3.0 | 0 | 0 |
| test_town_feast | PASS | 180 | 4.5 | 0 | 0 |
| test_kin_greets | PASS | 240 | 4.4 | 0 | 0 |
| test_we_wood_night | PASS | 325 | 4.9 | 0 | 0 |
| test_kin_greets_ruler | PASS | 492 | 4.8 | 0 | 0 |
| test_hud_layout | **red** (exit 0, but 8 SCRIPT ERRORs) | 42 | 3.0 | 8 | 0 |
| test_town_sights | PASS | 70 | 3.2 | 0 | 0 |
| test_windup_pose_face | PASS | 61 | 3.2 | 0 | 0 |
| test_barrow_by_world | PASS | 74 | 3.4 | 0 | 0 |
| test_hud_layout_on_base_86ae5988 | PASS | 41 | 3.1 | 0 | 0 |
| test_input_prompt_words | PASS | 117 | 4.3 | 0 | 0 |
| test_preset_rules_by_rule | PASS | 101 | 3.0 | 0 | 0 |
| test_hud_layout_on_fed5ee5c | PASS | 43 | 3.2 | 0 | 0 |
| test_we_underfoot | PASS | 118 | 4.4 | 0 | 0 |
| test_config_live_wave7b_gameplay_rules | PASS | 42 | 3.0 | 0 | 1 |
| test_audio_bank | PASS | 41 | 3.1 | 0 | 0 |
| test_heard_gauge | PASS | 42 | 3.2 | 0 | 0 |
| test_score_in_vault | PASS | 61 | 4.6 | 0 | 0 |
| test_config_region_reach | PASS | 391 | 4.6 | 0 | 0 |
| test_full_production_slice_skeleton_e2e | PASS | 49 | 3.5 | 0 | 1 |
| test_world_days_follow | PASS | 39 | 3.0 | 0 | 0 |
| test_pack_dungeon_e2e | **red** (exit 1) | 94 | 4.3 | 0 | 0 |
| test_pad_reach_in_world | PASS | 142 | 4.2 | 0 | 0 |
| test_text_fit_world_cards | **red** (exit 4) | 237 | 4.4 | 0 | 0 |
| test_every_place_page_vault | PASS | 154 | 5.4 | 0 | 0 |
| test_pack_dungeon_e2e_again | **red** (exit 1) | 130 | 4.2 | 0 | 0 |
| test_pack_dungeon_e2e_on_base_86ae5988 | **red** (exit 1) | 128 | 4.1 | 0 | 1 |
| test_guard_held | PASS | 41 | 3.0 | 0 | 0 |
| test_enemy_telegraph | PASS | 39 | 3.1 | 0 | 0 |
| test_text_fit_world_cards_again | PASS | 353 | 4.6 | 0 | 0 |
| test_text_fit_world_cards_on_base_86ae5988 | **red** (exit 4) | 352 | 4.7 | 0 | 1 |
| test_site_content | **red** (exit 1) | 495 | 3.0 | 0 | 0 |
| test_w_stray_live | PASS | 228 | 4.7 | 0 | 0 |
| test_lock_sight | PASS | 544 | 3.6 | 0 | 0 |
| test_w_day_enough_winter_live | PASS | 373 | 5.6 | 0 | 1 |
| test_db_kinds | PASS | 427 | 3.0 | 0 | 0 |
| test_w_duties_live | PASS | 144 | 4.5 | 0 | 0 |
| test_we_hamlet_sky | PASS | 97 | 3.2 | 0 | 1 |
| test_release_flow_probe | PASS | 220 | 4.6 | 0 | 1 |
| test_site_content_on_base_86ae5988 | **red** (exit 1) | 509 | 3.1 | 0 | 0 |
| test_we_country_sky | PASS | 539 | 5.0 | 0 | 0 |
| test_w_fix_luxury_live | PASS | 892 | 4.9 | 0 | 0 |
| test_near_miss | PASS | 205 | 4.5 | 0 | 1 |
| test_w_manor_dues_live | PASS | 521 | 4.7 | 0 | 0 |
| test_m4_proof | PASS | 52 | 3.0 | 0 | 0 |
| test_creator_journey | PASS | 55 | 3.2 | 0 | 0 |
| test_valley_town_voices | **red** (exit 1) | 66 | 3.1 | 0 | 0 |
| test_whole_notices | PASS | 42 | 3.2 | 0 | 0 |
| test_valley_matter_perf | PASS | 130 | 3.2 | 0 | 0 |
| test_valley_town_voices_again | **red** (exit 1) | 74 | 3.1 | 0 | 0 |
| test_valley_town_voices_on_base_86ae5988 | **red** (exit 1) | 70 | 3.1 | 0 | 0 |
| test_sk_magic_binding_rules | PASS | 49 | 3.0 | 0 | 0 |
| test_db_save_worst | PASS | 517 | 6.2 | 0 | 1 |
| test_directive_desk_live | PASS | 124 | 4.1 | 0 | 0 |
| test_frame_asks | PASS | 43 | 3.1 | 0 | 0 |
| test_ride_pose | PASS | 45 | 3.2 | 0 | 1 |
| test_old_deeds_live | **red** (exit 1) | 151 | 4.2 | 0 | 0 |
| test_failed_quick_load_keeps_band | PASS | 192 | 4.5 | 0 | 0 |
| test_old_deeds_live_again | **red** (exit 1) | 105 | 4.2 | 0 | 0 |
| test_old_deeds_live_on_base_86ae5988 | PASS | 97 | 4.1 | 0 | 1 |
| PROBE_old_deeds_live_on_6cde8006 | **red** (exit 1) | 104 | 4.2 | 0 | 0 |
| PROBE_old_deeds_live_on_86ae5988 | PASS | 100 | 4.2 | 0 | 1 |
| test_journey_rules_page | PASS | 176 | 4.5 | 0 | 0 |
| test_your_place | PASS | 331 | 4.7 | 0 | 0 |
| test_key_as_told | **red** (exit 6) | 272 | 4.6 | 0 | 1 |
| test_valley_life_hook | PASS | 162 | 4.3 | 0 | 0 |
| test_ws5c_granary_lights | PASS | 164 | 6.0 | 0 | 0 |
| test_horse_river_country | PASS | 175 | 4.8 | 0 | 1 |
| test_town_nav | PASS | 3 | 0.1 | 0 | 0 |
| test_war_reasons | PASS | 56 | 3.1 | 0 | 0 |
| test_seat_ways | PASS | 38 | 3.0 | 0 | 0 |
| test_war_start_own | PASS | 79 | 3.0 | 0 | 0 |
| test_continue_there | PASS | 434 | 4.7 | 0 | 0 |
| test_life_house_inside | **red** (exit 1) | 110 | 4.3 | 0 | 1 |
| test_life_companion_falls | PASS | 267 | 4.5 | 0 | 1 |
| test_life_house_inside_on_base_86ae5988 | **red** (exit 1) | 120 | 4.3 | 0 | 2 |
| test_life_house_inside_again | **red** (exit 1) | 136 | 4.3 | 0 | 1 |
| test_life_skills | PASS | 222 | 4.8 | 0 | 1 |
| test_sk_presence_keys | PASS | 39 | 3.1 | 0 | 0 |
| test_sk_acts_keys | **red** (exit 1) | 84 | 3.1 | 11 | 0 |
| test_sk_places | PASS | 194 | 5.0 | 0 | 1 |
| test_sk_acts_keys_on_base_86ae5988 | PASS | 83 | 3.1 | 0 | 0 |
| PROBE_sk_acts_keys_yard_has_fight_archetype | PASS | 88 | 3.1 | 0 | 0 |
| test_country_rumours | PASS | 142 | 4.3 | 0 | 0 |
| test_sk_magic_bodies_keys | PASS | 95 | 3.5 | 0 | 0 |
| test_sk_magic_first_staff | PASS | 222 | 4.8 | 0 | 0 |
| test_sk_points | PASS | 238 | 4.6 | 0 | 0 |
| test_sk_river | PASS | 323 | 5.1 | 0 | 0 |
| test_sk_magic_marks | PASS | 434 | 5.0 | 0 | 0 |
| test_sk_wits | PASS | 522 | 4.7 | 0 | 1 |
| test_w_ledger_law | PASS | 366 | 4.8 | 0 | 0 |
| test_life_home_country | PASS | 882 | 5.3 | 0 | 1 |
| test_w_dear_morning | PASS | 123 | 4.3 | 0 | 0 |
| test_we_poaching_e2e | PASS | 177 | 4.5 | 0 | 1 |
| test_town_trade_rooms | **red** (exit 1) | 264 | 4.8 | 0 | 0 |
| test_voice_names | PASS | 124 | 4.3 | 0 | 0 |
| test_life_dungeon_defeat | PASS | 508 | 5.4 | 0 | 1 |
| test_town_trade_rooms_on_base_86ae5988 | PASS | 245 | 4.5 | 0 | 1 |
| test_war_recall | PASS | 252 | 4.1 | 0 | 0 |
| test_war_preset_dark | **red** (exit 1) | 322 | 4.7 | 0 | 1 |
| test_wild_evenings_journey | PASS | 1310 | 5.4 | 0 | 1 |
| test_siege_host | PASS | 461 | 4.4 | 0 | 0 |
| test_war_preset_dark_again | **red** (exit 1) | 298 | 4.7 | 0 | 1 |
| test_war_preset_dark_on_base_86ae5988 | **red** (exit 1) | 312 | 4.8 | 0 | 1 |
| test_country_war | PASS | 145 | 4.3 | 0 | 1 |
| test_enlist_peace | PASS | 321 | 4.8 | 0 | 0 |



### test_pack_dungeon_e2e: failing lines
```
  [FAIL] DK1 the region places a site of a kind looked for (-, -, slot -1)
SUMMARY: 4/5 PASS, 1 FAIL
```

### test_text_fit_world_cards: failing lines
```
  FAIL: 1.00 914x514 TR3 notice board: no cut words at text 1.00 on (914, 514): 1, cut Window/Column/Content/NoticeBoardViewWrapGround/NoticeBoardViewWrapScroll/NoticeBoardViewWrap/NoticeBoardView/Columns/Writs/WritScroll/WritCards/Writ_1359811559071397516/@HBoxContainer@6485/@VBoxContainer@6487/@Label@6488 'Bounty warrant · Open' (196 > 194)
  FAIL: 1.25 914x514 TR3 notice board: no cut words at text 1.25 on (914, 514): 1, cut Window/Column/Content/NoticeBoardViewWrapGround/NoticeBoardViewWrapScroll/NoticeBoardViewWrap/NoticeBoardView/Columns/Writs/WritScroll/WritCards/Writ_1359811559071397516/@HBoxContainer@11043/@VBoxContainer@11045/@Label@11046 'Bounty warrant · Open' (196 > 194)
  FAIL: 1.50 914x514 TR3 notice board: no cut words at text 1.50 on (914, 514): 1, cut Window/Column/Content/NoticeBoardViewWrapGround/NoticeBoardViewWrapScroll/NoticeBoardViewWrap/NoticeBoardView/Columns/Writs/WritScroll/WritCards/Writ_1359811559071397516/@HBoxContainer@15137/@VBoxContainer@15139/@Label@15140 'Bounty warrant · Open' (196 > 194)
  FAIL: 1.75 914x514 TR3 notice board: no cut words at text 1.75 on (914, 514): 1, cut Window/Column/Content/NoticeBoardViewWrapGround/NoticeBoardViewWrapScroll/NoticeBoardViewWrap/NoticeBoardView/Columns/Writs/WritScroll/WritCards/Writ_1359811559071397516/@HBoxContainer@19155/@VBoxContainer@19157/@Label@19158 'Bounty warrant · Open' (196 > 194)
```

### test_pack_dungeon_e2e_again: failing lines
```
  [FAIL] DK1 the region places a site of a kind looked for (-, -, slot -1)
SUMMARY: 4/5 PASS, 1 FAIL
```

### test_pack_dungeon_e2e_on_base_86ae5988: failing lines
```
  [FAIL] DK1 the region places a site of a kind looked for (-, -, slot -1)
SUMMARY: 4/5 PASS, 1 FAIL
```

### test_text_fit_world_cards_on_base_86ae5988: failing lines
```
  FAIL: 1.00 914x514 TR3 notice board: no cut words at text 1.00 on (914, 514): 1, cut Window/Column/Content/NoticeBoardViewWrapGround/NoticeBoardViewWrapScroll/NoticeBoardViewWrap/NoticeBoardView/Columns/Writs/WritScroll/WritCards/Writ_1359811559071397516/@HBoxContainer@7229/@VBoxContainer@7231/@Label@7232 'Bounty warrant · Open' (196 > 194)
  FAIL: 1.25 914x514 TR3 notice board: no cut words at text 1.25 on (914, 514): 1, cut Window/Column/Content/NoticeBoardViewWrapGround/NoticeBoardViewWrapScroll/NoticeBoardViewWrap/NoticeBoardView/Columns/Writs/WritScroll/WritCards/Writ_1359811559071397516/@HBoxContainer@11601/@VBoxContainer@11603/@Label@11604 'Bounty warrant · Open' (196 > 194)
  FAIL: 1.50 914x514 TR3 notice board: no cut words at text 1.50 on (914, 514): 1, cut Window/Column/Content/NoticeBoardViewWrapGround/NoticeBoardViewWrapScroll/NoticeBoardViewWrap/NoticeBoardView/Columns/Writs/WritScroll/WritCards/Writ_1359811559071397516/@HBoxContainer@15774/@VBoxContainer@15776/@Label@15777 'Bounty warrant · Open' (196 > 194)
  FAIL: 1.75 914x514 TR3 notice board: no cut words at text 1.75 on (914, 514): 1, cut Window/Column/Content/NoticeBoardViewWrapGround/NoticeBoardViewWrapScroll/NoticeBoardViewWrap/NoticeBoardView/Columns/Writs/WritScroll/WritCards/Writ_1359811559071397516/@HBoxContainer@19949/@VBoxContainer@19951/@Label@19952 'Bounty warrant · Open' (196 > 194)
```

### test_site_content: failing lines
```
  [FAIL] SC1 8 of 2352 plans fall short
```

### test_site_content_on_base_86ae5988: failing lines
```
  [FAIL] SC1 8 of 2352 plans fall short
```

### test_valley_town_voices: failing lines
```
CHECK FAIL TV3 passers-by bark about the fire (4 of 4 barks in 6 hours) [["town.bark.fire.here", "Buckets! Quick!"], ["town.bark.fire.here", "Wet the roofs!"], ["town.bark.fire.here", "It\'s spreading!"], ["town.bark.fire.here", "Fire! Buckets!"]]
TEST valley_town_voices FAIL (18 checks, 1 failed)
```

### test_valley_town_voices_again: failing lines
```
CHECK FAIL TV3 passers-by bark about the fire (4 of 4 barks in 6 hours) [["town.bark.fire.here", "Buckets! Quick!"], ["town.bark.fire.here", "Wet the roofs!"], ["town.bark.fire.here", "It\'s spreading!"], ["town.bark.fire.here", "Fire! Buckets!"]]
TEST valley_town_voices FAIL (18 checks, 1 failed)
```

### test_valley_town_voices_on_base_86ae5988: failing lines
```
CHECK FAIL TV3 passers-by bark about the fire (4 of 4 barks in 6 hours) [["town.bark.fire.here", "Buckets! Quick!"], ["town.bark.fire.here", "Wet the roofs!"], ["town.bark.fire.here", "It\'s spreading!"], ["town.bark.fire.here", "Fire! Buckets!"]]
TEST valley_town_voices FAIL (18 checks, 1 failed)
```

### test_old_deeds_live: failing lines
```
CHECK FAIL the same marks after a save and load ["[@interact] Hilde\'s Granary", ["You\'ll not pay for bread at my table. Not after the grain, ten years ago."]]
TEST old_deeds_live FAIL (17 checks, 1 failed)
```

### test_old_deeds_live_again: failing lines
```
CHECK FAIL the same marks after a save and load ["[@interact] Hilde\'s Granary", ["You\'ll not pay for bread at my table. Not after the grain, ten years ago."]]
TEST old_deeds_live FAIL (17 checks, 1 failed)
```

### PROBE_old_deeds_live_on_6cde8006: 5 lines
```
PROBE before the look: chronicle day 4322, lives day 3966, post {"first":"Sibley","home":"cottage_nw","late":"Wendel","n":16,"name":"Sibley Sallow","rel":"","sex":"f","since":1675,"speaker":"Sibley Sallow","sworn":false,"was":["Old Wendel Marsh"]}, empty null
PROBE after the look, before the save: chronicle day 4322, lives day 4322, post {"first":"Orabel","home":"cottage_nw","late":"Sibley","n":54,"name":"Orabel Sallow","rel":"sister","sex":"f","since":4186,"speaker":"Orabel Sallow","sworn":false,"was":["Old Wendel Marsh","Sibley Sallow"]}, empty null
PROBE just loaded: chronicle day 4322, lives day 4322, post {"first":"Orabel","home":"cottage_nw","late":"Sibley","n":54,"name":"Orabel Sallow","rel":"sister","sex":"f","since":4186,"speaker":"Orabel Sallow","sworn":false,"was":["Old Wendel Marsh","Sibley Sallow"]}, empty null
PROBE loaded, before the look: chronicle day 4322, lives day 4322, post {"first":"Orabel","home":"cottage_nw","late":"Sibley","n":54,"name":"Orabel Sallow","rel":"sister","sex":"f","since":4186,"speaker":"Orabel Sallow","sworn":false,"was":["Old Wendel Marsh","Sibley Sallow"]}, empty null
PROBE loaded, after the look: chronicle day 4322, lives day 4322, post {"first":"Orabel","home":"cottage_nw","late":"Sibley","n":54,"name":"Orabel Sallow","rel":"sister","sex":"f","since":4186,"speaker":"Orabel Sallow","sworn":false,"was":["Old Wendel Marsh","Sibley Sallow"]}, empty null
```

### PROBE_old_deeds_live_on_6cde8006: failing lines
```
CHECK FAIL the same marks after a save and load ["[@interact] Hilde\'s Granary", ["You\'ll not pay for bread at my table. Not after the grain, ten years ago."]]
TEST old_deeds_live FAIL (17 checks, 1 failed)
```

### PROBE_old_deeds_live_on_86ae5988: 5 lines
```
PROBE before the look: chronicle day 4322, lives day 3966, post {"first":"Bettris","home":"cottage_nw","late":"Wendel","n":19,"name":"Bettris Marsh","rel":"granddaughter","sex":"f","since":1832,"speaker":"Bettris Marsh","sworn":false,"was":["Old Wendel Marsh"]}, empty null
PROBE after the look, before the save: chronicle day 4322, lives day 4322, post {"first":"Bettris","home":"cottage_nw","late":"Wendel","n":19,"name":"Bettris Marsh","rel":"granddaughter","sex":"f","since":1832,"speaker":"Bettris Marsh","sworn":false,"was":["Old Wendel Marsh"]}, empty null
PROBE just loaded: chronicle day 4322, lives day 4322, post {"first":"Bettris","home":"cottage_nw","late":"Wendel","n":19,"name":"Bettris Marsh","rel":"granddaughter","sex":"f","since":1832,"speaker":"Bettris Marsh","sworn":false,"was":["Old Wendel Marsh"]}, empty null
PROBE loaded, before the look: chronicle day 4322, lives day 4322, post {"first":"Bettris","home":"cottage_nw","late":"Wendel","n":19,"name":"Bettris Marsh","rel":"granddaughter","sex":"f","since":1832,"speaker":"Bettris Marsh","sworn":false,"was":["Old Wendel Marsh"]}, empty null
PROBE loaded, after the look: chronicle day 4322, lives day 4322, post {"first":"Bettris","home":"cottage_nw","late":"Wendel","n":19,"name":"Bettris Marsh","rel":"granddaughter","sex":"f","since":1832,"speaker":"Bettris Marsh","sworn":false,"was":["Old Wendel Marsh"]}, empty null
```

### test_key_as_told: failing lines
```
  [FAIL] [KT2] at the words E asks first, with the price and the hour of waking  ['' | ]
  [FAIL] [KT2b] "Not now" and Esc cost nothing  [1039320 min, 120 copper, 0 nights, window false, talk false, mounted false, below false | 1039320 min, 120 copper, 0 nights, window false, talk false, mounted false, below false | 1039320 min, 120 copper, 0 nights, window true, talk false, mounted false, below false]
  [FAIL] [KT3] a purse of 6 cannot press sleep  [1039320 min, 6 copper, 0 nights, window true, talk false, mounted false, below false]
  [FAIL] [KT4] he sleeps when he says so: one price, awake at the hour named  [120 -> 120 copper, 0 min on, 18:00]
  [FAIL] [KT7] standing still he costs ten askings a second at most, and the words stay  [18 in 102 frames, 2.0 s, '']
  [FAIL] [KT8] the key asks the world itself before it acts: the words are those of the act  ['']
```

### test_life_house_inside: failing lines
```
FAIL HI0 New Journey boots; each house has an inside with a bed, a chest and a hearth  [without: ["s216172782113783831:settlement_hamlet_1_b24", "s216172782113783847:settlement_hamlet_2_b12", "s216172782113783836:settlement_hamlet_3_b9"]]
```

### test_life_house_inside_on_base_86ae5988: failing lines
```
FAIL HI0 New Journey boots; each house has an inside with a bed, a chest and a hearth  [without: ["s216172782113783831:settlement_hamlet_1_b24", "s216172782113783847:settlement_hamlet_2_b12", "s216172782113783836:settlement_hamlet_3_b9"]]
```

### test_life_house_inside_again: failing lines
```
FAIL HI0 New Journey boots; each house has an inside with a bed, a chest and a hearth  [without: ["s216172782113783831:settlement_hamlet_1_b24", "s216172782113783847:settlement_hamlet_2_b12", "s216172782113783836:settlement_hamlet_3_b9"]]
```

### test_sk_acts_keys: failing lines
```
SCRIPT ERROR: Invalid call. Nonexistent function 'fight_archetype (via call)' in base 'Node3D (Yard)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'fight_archetype (via call)' in base 'Node3D (Yard)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'fight_archetype (via call)' in base 'Node3D (Yard)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'fight_archetype (via call)' in base 'Node3D (Yard)'.
FAIL ACTK1 unarmed.act_dirty: a reeling man is kicked back once; the other side's shove passes him by  [[[false, 0.0, 0.4, false], [false, 0.0, 0.4, false]]]
SCRIPT ERROR: Invalid call. Nonexistent function 'fight_archetype (via call)' in base 'Node3D (Yard)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'fight_archetype (via call)' in base 'Node3D (Yard)'.
FAIL ACTK2 unarmed.act_dirty: dirt breaks his blow and he begins none until he sees again, then he does; without the perk he strikes  [[{ "was": "windup", "got": false, "in_the_blow_ticks": 44, "after": "windup", "swings": 1 }, { "was": "windup", "got": false, "in_the_blow_ticks": 44, "after": "windup", "swings": 1 }]]
SCRIPT ERROR: Invalid call. Nonexistent function 'fight_archetype (via call)' in base 'Node3D (Yard)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'fight_archetype (via call)' in base 'Node3D (Yard)'.
FAIL ACTK3 unarmed.act_strip: a reeling man's weapon is out of his hand and off his body, and he fights with fists; one who is not reeling keeps it  [[{ "ok": false, "reach": [1.4, 1.4], "armed": true, "dmg": 10.0, "drop_bare": false }, { "ok": false, "reach": [1.4, 1.4], "armed": true, "dmg": 10.0, "drop_bare": false }]]
SCRIPT ERROR: Invalid call. Nonexistent function 'fight_archetype (via call)' in base 'Node3D (Yard)'.
FAIL ACTK4 blade.act_bind: in the opening of one's own parry the parried man loses his weapon, and the opening is spent; nowhere else  [[["perk", false, false, true], ["other side", false, false, true], ["no parry", false, false, false], ["another man", false, false, true]]]
SCRIPT ERROR: Invalid call. Nonexistent function 'fight_archetype (via call)' in base 'Node3D (Yard)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'fight_archetype (via call)' in base 'Node3D (Yard)'.
```

### test_town_trade_rooms: failing lines
```
FAIL VR3 smithy the keeper's own card, and one job done:   ['[@interact] Look at the small anvil' ]
```

### test_war_preset_dark: failing lines
```
FAIL [DARK] MARCH: at 08:00 the host asks him to fall in
```

### test_war_preset_dark_again: failing lines
```
FAIL [DARK] MARCH: at 08:00 the host asks him to fall in
```

### test_war_preset_dark_on_base_86ae5988: failing lines
```
FAIL [DARK] MARCH: at 08:00 the host asks him to fall in
```

## Notes
- GT5 has part 3 of 6 from the beginning upwards: rows 3, 9, 15 and so on. Named now: rows 3 to 243 (41 rows, those under 'Still to come' and in the table). From row 249 on part 3 is GT10's, from the end down, until I name more here. Each suite as the CI runs it, with its --fixed-fps where its header asks; a SCRIPT ERROR counts as red whatever the exit. A red runs once more, then on 86ae5988, and stands here: my orders let me push to RES pages and STATUS_GT5 only, not to INBOX_Z. Row 3 (mouse_capture_lint check): 0 errors.
- GT10: row 1023 test_n_water_rules is answered here (top), please leave it. I go on upwards from row 249 when row 243 is done and name them first.
- test_valley_town_voices: a known red (below at the top), so only 86ae5988 is asked, not a second run and not fed5ee5c.
- test_town_trade_rooms: no second run needed, GT6 has the same smithy row red on 36028d9e and b69aa59e and green on 160fd36d.
- Three suites still ask for the bed at the Flagon's door and know nothing of the bar, on 6cde8006 and on claude/prod-ui-r29-second b7bd3dea alike (by a search for the words, none of them read or run for it): test_flagon_night_counts, test_map_stall, test_enlist_journey. test_flagon_night_counts is green on 160fd36d, so asking there is not always a fault.
