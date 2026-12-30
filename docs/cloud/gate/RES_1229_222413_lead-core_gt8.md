# Result 1229_222413_lead-core_gt8 (final, 30 December 06:07 UTC, by GT8)
- branch: claude/cloud-z-r29@6cde8006; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

Taken by GT8, 22:41 UTC (late: my watcher did not wake me for it): part 6 of 6, every sixth row from row 6 on, 182 suites. Each row is run as the CI runs it, with its own --fixed-fps. A red one runs again (AGAIN_) and on 86ae59887d (BASE86AE_).
**For Z: I may push only to RES files and my own status page, so my reds do not go into INBOX_Z; they stand here, at the top, as they come.**

**GT13 takes this part from its end upwards (the lead, 00:50 UTC); I go from the front and leave out what GT13 names in its page.**

### In short
**NEW against 86ae59887d, three:** test_town_at_peace T5 (from the ten commits), test_valley_deeds_live (from a lane joined later), test_sk_magic_law ML12 (from a lane joined later). **All three are green on the newer head 11fb704d; for test_valley_deeds_live and test_sk_magic_law because the tests now wait for what comes a moment later on purpose, so those two were no faults of the game (RES_1230_idle_z-r29-full_gt8).** A fourth, from the end of GT3's part: test_wild_country_places, see RES_1229_222413_lead-core-part1-end_gt8. **Turned and not proved new:** test_country_parties CP1, test_world_key_receivers KR1 and KR2, test_sk_finesse FIN9. **All the other reds are OLD.**

### Reds, as they come
- **test_theme_fantasy_digest: OLD.** 86ae59887d gives the very same four digests, letter for letter, and is red against the same EXPECTED. So the quest and rumour texts are the same in both builds; only the pins of 22 December are behind. Whoever knows that the changes before 86ae59887d were meant: rerun with `-- --print` and pin anew.
- **test_config_live_people: OLD.** On 86ae59887d the same row (`dialogue.quirk_tics`) and the same 13 SCRIPT ERRORs. ValleyDeeds.dialogue_reasons (valley_deeds.gd:141) does `int(s.get(&"active_settlement_id"))` on the test's session, which has none; a line of 23 December.
- **test_camp_pay_e2e: OLD.** The same six rows, word for word, on 86ae59887d (P6: a page that does not open with F1, two that do not shut, "A copper says that crow goes first.", the word purse in the overlay, and the plant).
- **test_take_over_anyone: OLD.** TA01 with the same numbers [1223, 14, 1209, 24, 1200] on 86ae59887d.
- **test_world_audio_bridge: OLD.** The same five (parry, block metal, block wood, guard break, downed: `count=0`) and the same digest on 86ae59887d.
- **test_pad_pages: OLD.** The same two of 89 on 86ae59887d (shut shops; notice board, A).
- **test_world_key_receivers: OLD in KR3** (`dig_tool` unseen, red on 86ae59887d). KR1 (`move_forward`, first run) and KR2 (`lock_on` by the pad, second run) turned red once each and were green in the other runs, both green in the third: what turns is whether a look or a pitch falls into the moment of the key.
- **test_town_at_peace: T5 is NEW against 86ae59887d, red twice of twice here and green there.** The rest is OLD: T1, T2 and its 8 SCRIPT ERRORs** (the test calls `PoiBodyStand.held` with a StringName where it wants a Dictionary), the same on 86ae59887d. T5: "a companion keeps it put away beside a player at peace" is red here (calm false, at ease for 0 half seconds) and green there (8). **fed5ee5cde is red in it as well, with the same numbers: one of the ten audited commits brought it, not the join.** The row waits up to 30 s after the bout for the player's `anim.ready` to fall, and it never does. Where to look, not proved: `ready` is `readiness.tick(.., is_locked(), lock, ..)` in player_controller.gd:1214, and of what feeds it dc921def2c changed the lock (lock_on_targeter.gd) and the FSM.
- **test_valley_deeds_live: NEW against 86ae59887d.** 17 of 18, red twice of twice here and green there: "the quest is in the player's journal", story:petition. fed5ee5cde is green in it too, so not the ten commits: it came with a lane that was joined after them. The board says the notice is taken, the journal's entry is not "active". Where to look, not proved: the people lane's 8eb2e343a8 (an errand goes on by the living or closes with the dead; valley_errands.gd, quest_director.gd), the largest change of quests between the two. (test_pad_pages misses the same quest on 86ae59887d already, but there it is the pad's A that should take it.)
- **test_mouths_walked: OLD.** The same mouth, cave_mouth entrance_site_3, 2.25 m short at the same point on 86ae59887d. It is a real hole in the country of seed 2, only not a new one.
- **test_ruler_save, RS9 to RS11:** the ruler is not the heir by name ("heir_too_small"), no succession in the annals. **OLD:** the same three rows with the same names on 86ae59887d.
- **test_fix_companions: OLD.** FC8 (a night at the Flagon: "slept 0 min") with the same words on 86ae59887d.
- **test_sk_magic_knobs_live: OLD.** KL3 with the same words on 86ae59887d.
- **test_sk_magic_law, ML12: NEW against 86ae59887d, red twice of twice here.** There Edyth says "Don't let it touch me! Somebody fetch the watch!"; here nobody says a word. fed5ee5cde is green in it ("Garren: ..."), so it came with a lane joined after the ten commits. magic_law.gd is not it: there it is again what it was on 86ae59887d, and crime, bounty and opinion are all right; only the word is missing on the screen (the row counts the toasts and wants exactly one). Where to look, not proved: the voices' turns (cf9cc2c8c2, f4b551b5cb) and the cries of 542cf20a7d. Rot seen is forbidden magic, bounty 40, 5 of 5 think less of him, but nothing is said ([]).
- **test_sk_magic_words: OLD.** MG1, the prehistoric theme lacks refuse.cast_bowl and refuse.bowl on 86ae59887d as well.
- **test_sk_finesse: OLD in FIN4** (the lead's list; red on 86ae59887d). FIN9, the whistle from 232 m, turns: red in the first run here (not arrived in 60 s), green in the second (47 s) and on 86ae59887d (7 s). The time she needs is the box's or the way's, 60 s is close to it.
- **test_sk_magic_lich: OLD.** ML1 with the same words on 86ae59887d.
- **test_country_parties turns:** CP1 red in the first run (two parties "Belunford" to "Belorgard" that travel Belorgard to Belorgard), green in the second, and green on 86ae59887d in its one run. No verdict that it is new; the first run had two others beside.
- **test_toll_takers_strike: OLD, and it hangs.** On 86ae59887d too it speaks up to "leg 6, ghost (1) waits ahead" (1027 s; here 1055 s) and then never again; the guard cut both at 2700 s. On 4d04747b (25 December) it was through in 802 s, so it broke between that commit and 86ae59887d.

**All 182 suites of part 6 are placed:** 112 have run with GT8, 70 are GT13's (its page).

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| AGAIN_FED5EE5C_test_town_at_peace | **FAIL** | 1 | 176 | 8 | 0 |
| AGAIN_test_camp_pay_e2e | **FAIL** | 1 | 370 | 0 | 0 |
| AGAIN_test_sk_finesse | **FAIL** | 1 | 350 | 0 | 1 |
| AGAIN_test_sk_magic_law | **FAIL** | 1 | 254 | 0 | 0 |
| AGAIN_test_take_over_anyone | **FAIL** | 1 | 296 | 0 | 0 |
| AGAIN_test_town_at_peace | **FAIL** | 1 | 165 | 8 | 0 |
| AGAIN_test_valley_deeds_live | **FAIL** | 1 | 104 | 0 | 1 |
| AGAIN_test_world_key_receivers | **FAIL** | 2 | 328 | 0 | 0 |
| BASE86AE_test_camp_pay_e2e | **FAIL** | 1 | 390 | 0 | 1 |
| BASE86AE_test_config_live_people | **FAIL** | 1 | 38 | 13 | 0 |
| BASE86AE_test_fix_companions | **FAIL** | 1 | 242 | 0 | 2 |
| BASE86AE_test_mouths_walked | **FAIL** | 1 | 486 | 0 | 1 |
| BASE86AE_test_pad_pages | **FAIL** | 1 | 128 | 0 | 2 |
| BASE86AE_test_ruler_save | **FAIL** | 1 | 224 | 0 | 1 |
| BASE86AE_test_sk_finesse | **FAIL** | 1 | 315 | 0 | 2 |
| BASE86AE_test_sk_magic_knobs_live | **FAIL** | 1 | 171 | 0 | 1 |
| BASE86AE_test_sk_magic_lich | **FAIL** | 1 | 423 | 0 | 1 |
| BASE86AE_test_sk_magic_words | **FAIL** | 1 | 0 | 0 | 0 |
| BASE86AE_test_take_over_anyone | **FAIL** | 1 | 272 | 0 | 1 |
| BASE86AE_test_theme_fantasy_digest | **FAIL** | 1 | 54 | 0 | 0 |
| BASE86AE_test_toll_takers_strike | guard (2700 s) | 124 | 2701 | 0 | 0 |
| BASE86AE_test_town_at_peace | **FAIL** | 1 | 154 | 8 | 1 |
| BASE86AE_test_world_audio_bridge | **FAIL** | 5 | 75 | 0 | 1 |
| THIRD_test_world_key_receivers | **FAIL** | 1 | 294 | 0 | 0 |
| test_camp_pay_e2e | **FAIL** | 1 | 368 | 0 | 0 |
| test_config_live_people | **FAIL** | 1 | 51 | 13 | 0 |
| test_country_parties | **FAIL** | 1 | 122 | 0 | 0 |
| test_fix_companions | **FAIL** | 1 | 288 | 0 | 1 |
| test_mouths_walked | **FAIL** | 1 | 558 | 0 | 1 |
| test_pad_pages | **FAIL** | 1 | 171 | 0 | 1 |
| test_ruler_save | **FAIL** | 1 | 216 | 0 | 0 |
| test_sk_finesse | **FAIL** | 1 | 387 | 0 | 1 |
| test_sk_magic_knobs_live | **FAIL** | 1 | 232 | 0 | 0 |
| test_sk_magic_law | **FAIL** | 1 | 309 | 0 | 0 |
| test_sk_magic_lich | **FAIL** | 1 | 437 | 0 | 1 |
| test_sk_magic_words | **FAIL** | 1 | 1 | 0 | 0 |
| test_take_over_anyone | **FAIL** | 1 | 358 | 0 | 0 |
| test_theme_fantasy_digest | **FAIL** | 1 | 43 | 0 | 0 |
| test_toll_takers_strike | guard (2700 s) | 124 | 2700 | 0 | 0 |
| test_town_at_peace | **FAIL** | 1 | 187 | 8 | 0 |
| test_valley_deeds_live | **FAIL** | 1 | 159 | 0 | 1 |
| test_world_audio_bridge | **FAIL** | 5 | 51 | 0 | 0 |
| test_world_key_receivers | **FAIL** | 1 | 382 | 0 | 0 |
| AGAIN_FED5EE5C_test_sk_magic_law | PASS | 0 | 288 | 0 | 0 |
| AGAIN_FED5EE5C_test_valley_deeds_live | PASS | 0 | 89 | 0 | 1 |
| AGAIN_test_country_parties | PASS | 0 | 115 | 0 | 0 |
| BASE86AE_test_country_parties | PASS | 0 | 104 | 0 | 1 |
| BASE86AE_test_sk_magic_law | PASS | 0 | 295 | 0 | 1 |
| BASE86AE_test_sk_teachers_live | PASS | 0 | 402 | 0 | 1 |
| BASE86AE_test_valley_deeds_live | PASS | 0 | 152 | 0 | 2 |
| test_awareness_eye | PASS | 0 | 212 | 0 | 0 |
| test_barrow_pieces | PASS | 0 | 62 | 0 | 0 |
| test_bow_draw_pose | PASS | 0 | 53 | 0 | 0 |
| test_combat_brains | PASS | 0 | 69 | 0 | 1 |
| test_config_live_phase_b_reach | PASS | 0 | 38 | 0 | 0 |
| test_config_live_road_sims | PASS | 0 | 38 | 0 | 0 |
| test_config_live_wave9_society_factions | PASS | 0 | 37 | 0 | 1 |
| test_config_live_world | PASS | 0 | 42 | 0 | 0 |
| test_db_judge_live | PASS | 0 | 64 | 0 | 0 |
| test_enlist_absent | PASS | 0 | 222 | 0 | 0 |
| test_enlist_field | PASS | 0 | 274 | 0 | 0 |
| test_errand_met | PASS | 0 | 222 | 0 | 0 |
| test_esc_hamlet_inn | PASS | 0 | 230 | 0 | 0 |
| test_every_place_page | PASS | 0 | 329 | 0 | 0 |
| test_every_script_loads | PASS | 0 | 148 | 0 | 0 |
| test_fair_on_its_feast | PASS | 0 | 195 | 0 | 0 |
| test_first_descent | PASS | 0 | 43 | 0 | 0 |
| test_first_ten_minutes | PASS | 0 | 447 | 0 | 0 |
| test_folk_voices | PASS | 0 | 44 | 0 | 0 |
| test_friends_rules | PASS | 0 | 36 | 0 | 0 |
| test_grammar_fixes | PASS | 0 | 37 | 0 | 0 |
| test_groom_bound | PASS | 0 | 108 | 0 | 0 |
| test_homes_inside | PASS | 0 | 103 | 0 | 0 |
| test_horse_ground | PASS | 0 | 242 | 0 | 1 |
| test_inn_hour | PASS | 0 | 61 | 0 | 0 |
| test_kin_greets_4 | PASS | 0 | 264 | 0 | 0 |
| test_landmarks_dry | PASS | 0 | 92 | 0 | 0 |
| test_ledger_pursuits_and_mods | PASS | 0 | 41 | 0 | 1 |
| test_life_curfew | PASS | 0 | 374 | 0 | 1 |
| test_life_regard_station | PASS | 0 | 344 | 0 | 1 |
| test_lives_rules | PASS | 0 | 52 | 0 | 0 |
| test_m_valley_homes_rules | PASS | 0 | 36 | 0 | 0 |
| test_mount_saved_e2e | PASS | 0 | 208 | 0 | 1 |
| test_next_day | PASS | 0 | 75 | 0 | 0 |
| test_own_story_frontier | PASS | 0 | 391 | 0 | 0 |
| test_pack_errands_e2e | PASS | 0 | 336 | 0 | 0 |
| test_pad_creator | PASS | 0 | 54 | 0 | 0 |
| test_panel_models | PASS | 0 | 44 | 0 | 1 |
| test_phase_r0_ui_triage | PASS | 0 | 40 | 0 | 1 |
| test_plot_expose | PASS | 0 | 552 | 0 | 0 |
| test_q11_law_on_the_road | PASS | 0 | 37 | 0 | 0 |
| test_region_defeat_wake | PASS | 0 | 248 | 0 | 1 |
| test_ride_beats_running | PASS | 0 | 799 | 0 | 1 |
| test_room_blueprints | PASS | 0 | 344 | 0 | 0 |
| test_siege_town | PASS | 0 | 549 | 0 | 0 |
| test_sink_chain | PASS | 0 | 37 | 0 | 0 |
| test_sk_bots | PASS | 0 | 37 | 0 | 0 |
| test_sk_grit_keys | PASS | 0 | 42 | 0 | 0 |
| test_sk_lore_keys | PASS | 0 | 36 | 0 | 0 |
| test_sk_no_will | PASS | 0 | 143 | 0 | 0 |
| test_sk_sheet | PASS | 0 | 37 | 0 | 0 |
| test_sk_teachers_live | PASS | 0 | 425 | 0 | 0 |
| test_slip_out | PASS | 0 | 270 | 0 | 0 |
| test_small_crown | PASS | 0 | 652 | 0 | 0 |
| test_snow_weather | PASS | 0 | 46 | 0 | 0 |
| test_step0_core | PASS | 0 | 38 | 0 | 0 |
| test_stop_and_ask_toll | PASS | 0 | 207 | 0 | 0 |
| test_takeover_anyone | PASS | 0 | 48 | 0 | 0 |
| test_text_fit_largest | PASS | 0 | 103 | 0 | 1 |
| test_theme_data_layers_ops | PASS | 0 | 38 | 0 | 0 |
| test_three_crowns | PASS | 0 | 266 | 0 | 0 |
| test_three_difficulties | PASS | 0 | 52 | 0 | 1 |
| test_throw_clear | PASS | 0 | 127 | 0 | 0 |
| test_torch_at_brazier | PASS | 0 | 173 | 0 | 0 |
| test_town_bank | PASS | 0 | 36 | 0 | 0 |
| test_town_blessing | PASS | 0 | 39 | 0 | 0 |
| test_town_election_session | PASS | 0 | 48 | 0 | 0 |
| test_town_kinds3 | PASS | 0 | 41 | 0 | 0 |
| test_town_model | PASS | 0 | 42 | 0 | 0 |
| test_town_reasons | PASS | 0 | 175 | 0 | 0 |
| test_valley_fire_crew | PASS | 0 | 66 | 0 | 0 |
| test_valley_s10_spell_wiring | PASS | 0 | 137 | 0 | 0 |
| test_valley_spell_barrow | PASS | 0 | 65 | 0 | 0 |
| test_w_far_haggle_live | PASS | 0 | 163 | 0 | 0 |
| test_w_feared_roads | PASS | 0 | 55 | 0 | 0 |
| test_w_one_time_live | PASS | 0 | 196 | 0 | 1 |
| test_w_own_trade_live | PASS | 0 | 357 | 0 | 0 |
| test_w_trade_felt | PASS | 0 | 374 | 0 | 0 |
| test_war_preset_wide | PASS | 0 | 339 | 0 | 0 |
| test_watch_and_century | PASS | 0 | 81 | 0 | 0 |
| test_we_roads_unit | PASS | 0 | 44 | 0 | 0 |
| test_we_sickness_unit | PASS | 0 | 39 | 0 | 0 |
| test_we_water_e2e | PASS | 0 | 240 | 0 | 0 |
| test_web_view_stub | PASS | 0 | 1 | 0 | 0 |
| test_wild_country_data | PASS | 0 | 98 | 0 | 0 |
| test_wild_director | PASS | 0 | 38 | 0 | 0 |
| test_wild_places_change | PASS | 0 | 624 | 0 | 1 |
| test_wild_places_data | PASS | 0 | 52 | 0 | 0 |
| test_wild_scenic_forms_d | PASS | 0 | 37 | 0 | 0 |
| test_world_living_politics | PASS | 0 | 51 | 0 | 0 |
| test_world_sound | PASS | 0 | 47 | 0 | 0 |
| test_ws5b_watch_pursuit | PASS | 0 | 175 | 0 | 1 |
| test_ws8b_ranged_spells | PASS | 0 | 71 | 0 | 1 |

**AGAIN_FED5EE5C_test_town_at_peace** (rc=1, 176 s)
```
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
  [FAIL] [T1] nobody in the town walks with a bare blade or a raised shield -- bare {  }, raised [], of {  }
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
  [FAIL] [T2] planted, one who is told of a fight draws and is found; at peace it is put away -- Waiting_0_comp_alden: drawn false, then bare false
  [FAIL] [T5] a companion keeps it put away beside a player at peace and draws with them -- calm false, drawn true, the player at ease for 0 half seconds
TOWN_PEACE_SUMMARY: passed=5 failed=3
(tail)
  [PASS] [T3] a blow starts at once, the blade is in the hand on the same tick -- true false
  [PASS] [T6] the stroke falls as soon from the scabbard as from the hand -- { "hand": [16, true, true], "scabbard": [16, false, true] }
  [PASS] [T4] the drill master draws for a bout and puts it away after it -- false true false
  [PASS] [T7] a band that holds has its arms put away until a foe is up near it -- [[false, false], [true, true], [false, false]]
  [FAIL] [T5] a companion keeps it put away beside a player at peace and draws with them -- calm false, drawn true, the player at ease for 0 half seconds
TOWN_PEACE_SUMMARY: passed=5 failed=3
```

**AGAIN_test_camp_pay_e2e** (rc=1, 370 s)
```
CHECK FAIL P6: and every one shuts 
CHECK FAIL P6: a page opens with F1 
CHECK FAIL P6: and every one shuts 
CHECK FAIL P6: of 679 lines that may be called across the camp none names coin, drawn or not { "A copper says that crow goes first.": "copper" }
CHECK FAIL planted: one coin word put back among them is found 
CHECK FAIL P6: under the overlay there is no coin word but the HUD's purse { "Purse: no bundles of smoked meat": "Purse", "No bundles of smoked meat in your purse.": "purse", "Your purse 0 bundles of smoked meat · the stall holds 0 bundles of smoked meat": "purse", "Your purse 0 bundles of smoked meat · the stall holds 1000 bundles of smoked meat": "purse", "Party 0 of 4 · 0 deeds held · purse 0": "purse", "Hold coin in a counting-house or land in a town, and its council will bring its ledgers and motions to you.": "coin" }
TEST camp_pay_e2e FAIL (57 checks, 6 failed)
(tail)
CHECK FAIL P6: under the overlay there is no coin word but the HUD's purse { "Purse: no bundles of smoked meat": "Purse", "No bundles of smoked meat in your purse.": "purse", "Your purse 0 bundles of smoked meat · the stall holds 0 bundles of smoked meat": "purse", "Your purse 0 bundles of smoked me
CHECK ok   planted: without the theme's list the arrest card is back 
CHECK ok   planted: one coin word put back on the ring's card is caught ["Soaked", "Bare hands", "Talk to Bodo First-Spear", "Dakun: Bring a spear. Bring two! I will throw you the knucklebones for it.\nBodo First-Spear of the watch is asking after you.", "Ama trades in the ring of posts, south-west 
CHECK ok   planted: a line with coin in it is caught ["Soaked", "Bare hands", "Barter with Ama Two-Rivers", "That will be two coppers from your purse.", "Ama trades in the ring of posts, south-west of the fire. See what your goods are worth.", "Controls", "F1: every key", "Move", "Look around", "Str
260 key presses
TEST camp_pay_e2e FAIL (57 checks, 6 failed)
```

**AGAIN_test_sk_finesse** (rc=1, 350 s)
```
FAIL FIN4 planted fault (no riding perk): from 233 m the whistle is not heard; ridden, she ran at x1.00  [mode idle toast 'Bramble is too far away to hear you. Maud's lads at Harrow's Stable fetch strays, and so does any town's ostler.']
PASS FIN11 zero orphan nodes after the launcher is torn down  [0]
SK FINESSE: 11/12 passed
(tail)
region settlement hamlet_1 "Halafell" at (220, -600): fish, strand round well_square, 25 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
PASS FIN10 quick save and quick load keep every finesse choice and its numbers  [{ "short.backstab_arc_deg": 30.0, "ranged.arrow_speed_mult": 1.2, "riding.call_radius_mult": 2.0 } -> { "short.backstab_arc_deg": 30.0, "ranged.arrow_speed_mult": 1.2, "riding.call_radius_mult": 2.0 }]
PASS FIN11 zero orphan nodes after the launcher is torn down  [0]
SK FINESSE: 11/12 passed
```

**AGAIN_test_sk_magic_law** (rc=1, 254 s)
```
FAIL ML12 Rot seen is forbidden magic at once, and people think less of the caster  [Rot Dart 'forbidden magic' bounty 40, 1 of 1 think less, said []]
(tail)
region settlement hamlet_1 "Halafell" at (220, -600): fish, strand round well_square, 66 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 28 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): iron, street round forge_yard, 25 buildings, fenfolk, pine_upland
PASS ML11 a licensed Flame costs nothing, and the licence is saved  [kept true eyes 2 { "what": "lawful", "form": "bolt", "crime": "", "regime": "licensed", "witnesses": [], "rec": {  } }]
FAIL ML12 Rot seen is forbidden magic at once, and people think less of the caster  [Rot Dart 'forbidden magic' bounty 40, 1 of 1 think less, said []]
sk_magic_law: 13 checks, 1 failed
```

**AGAIN_test_take_over_anyone** (rc=1, 296 s)
```
CHECK FAIL TA01 the pages hold the whole town once and go round; looking changes nothing [1223, 14, 1209, 24, 1200]
TEST take_over_anyone FAIL (13 checks, 1 failed)
(tail)
CHECK ok   TA07b and after F5 and F9 { "ser_aldric": ["Hello, Brana. Mind the wheels.", "Hello, Brana. Mind the wheels. / Let the Republic of Caelilwick come. We\'ll be ready. / Harvest Home, in two days. I\'ve been told to bring a pie, and I can\'t bake. / *Checks their reflection in a puddle* / I\
evening: { "maelis_coin": ["Brana. Same bowl, I see. Did you sleep dry, at least?", "Brana. Same bowl, I see. Did you sleep dry, at least? / There\'s so much in the store that they\'ve stopped locking the side door. I\'ve told them. / Harvest Home is in two days. Bring your appetite and leave your k
CHECK ok   TA08 the evening, and the Flagon [{ "maelis_coin": ["Brana. Same bowl, I see. Did you sleep dry, at least?", "Brana. Same bowl, I see. Did you sleep dry, at least? / There\'s so much in the store that they\'ve stopped locking the side door. I\'ve told them. / Harvest Home is in two days. 
planted: { 72057594037927938: "Evening.", 72057594037927940: "Good, a face I needn\'t be polite to.", 72057594037927941: "Good day.", 72057594037927942: "You. What now? *Smells faintly of ale, and also strongly of ale*" }
CHECK ok   TA11 planted: without the mark nobody knows his name { 72057594037927938: "Evening.", 72057594037927940: "Good, a face I needn\'t be polite to.", 72057594037927941: "Good day.", 72057594037927942: "You. What now? *Smells faintly of ale, and also strongly of ale*" }
TEST take_over_anyone FAIL (13 checks, 1 failed)
```

**AGAIN_test_town_at_peace** (rc=1, 165 s)
```
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
  [FAIL] [T1] nobody in the town walks with a bare blade or a raised shield -- bare {  }, raised [], of {  }
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
  [FAIL] [T2] planted, one who is told of a fight draws and is found; at peace it is put away -- Waiting_0_comp_alden: drawn false, then bare false
  [FAIL] [T5] a companion keeps it put away beside a player at peace and draws with them -- calm false, drawn true, the player at ease for 0 half seconds
TOWN_PEACE_SUMMARY: passed=5 failed=3
(tail)
  [PASS] [T3] a blow starts at once, the blade is in the hand on the same tick -- true false
  [PASS] [T6] the stroke falls as soon from the scabbard as from the hand -- { "hand": [16, true, true], "scabbard": [16, false, true] }
  [PASS] [T4] the drill master draws for a bout and puts it away after it -- false true false
  [PASS] [T7] a band that holds has its arms put away until a foe is up near it -- [[false, false], [true, true], [false, false]]
  [FAIL] [T5] a companion keeps it put away beside a player at peace and draws with them -- calm false, drawn true, the player at ease for 0 half seconds
TOWN_PEACE_SUMMARY: passed=5 failed=3
```

**AGAIN_test_valley_deeds_live** (rc=1, 104 s)
```
CHECK FAIL the quest is in the player's journal story:petition
CHECK ok   zero script errors and zero orphan nodes after teardown errors=0 orphans=0 
TEST valley_deeds_live FAIL (18 checks, 1 failed)
(tail)
CHECK ok   a spell's fire in the square (MatterDeeds shape) becomes an Arson deed with witnesses by sight line 1
CHECK ok   the presenter ticks (barks, the watch, proclamations) without error 
CHECK ok   ws6b: the valley's spell caster sends its matter deeds to ws5's presenter (on_matter_deed) Node(ValleyDeedsPresenter)::on_matter_deed
CHECK ok   ws6b: the matter steps on a worker, and the spell HUD is on the HUD orchestrator bound to the caster ValleySpellHud:<PanelContainer#2904790463997>
CHECK ok   zero script errors and zero orphan nodes after teardown errors=0 orphans=0 
TEST valley_deeds_live FAIL (18 checks, 1 failed)
```

**AGAIN_test_world_key_receivers** (rc=2, 328 s)
```
  FAIL: KR2 each of 68 pad routes does what its own action does (lock_on (JOY_BUTTON_RIGHT_STICK) does [do look, locked, yaw], the action does [pitch, yaw])
  FAIL: KR3 every other action does something of its own; unseen, with a reason: lock_on_switch_left, lock_on_switch_right, dig_tool, steal, companion_order (dig_tool)
WORLD_KEY_RECEIVERS_SUMMARY: passed=8 failed=2
(tail)
    yield: do yield
  PASS: KR1 each of 70 default keys does what its own action does ()
  FAIL: KR2 each of 68 pad routes does what its own action does (lock_on (JOY_BUTTON_RIGHT_STICK) does [do look, locked, yaw], the action does [pitch, yaw])
  FAIL: KR3 every other action does something of its own; unseen, with a reason: lock_on_switch_left, lock_on_switch_right, dig_tool, steal, companion_order (dig_tool)
  PASS: KR4 planted: photo mode on the next-spell key is caught (does [card, photo mode], the action does [line, spell])
WORLD_KEY_RECEIVERS_SUMMARY: passed=8 failed=2
```

**BASE86AE_test_camp_pay_e2e** (rc=1, 390 s)
```
CHECK FAIL P6: and every one shuts 
CHECK FAIL P6: a page opens with F1 
CHECK FAIL P6: and every one shuts 
CHECK FAIL P6: of 679 lines that may be called across the camp none names coin, drawn or not { "A copper says that crow goes first.": "copper" }
CHECK FAIL planted: one coin word put back among them is found 
CHECK FAIL P6: under the overlay there is no coin word but the HUD's purse { "Purse: no bundles of smoked meat": "Purse", "No bundles of smoked meat in your purse.": "purse", "Your purse 0 bundles of smoked meat · the stall holds 0 bundles of smoked meat": "purse", "Your purse 0 bundles of smoked meat · the stall holds 1000 bundles of smoked meat": "purse", "Party 0 of 4 · 0 deeds held · purse 0": "purse", "Hold coin in a counting-house or land in a town, and its council will bring its ledgers and motions to you.": "coin" }
TEST camp_pay_e2e FAIL (57 checks, 6 failed)
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
(tail)
CHECK ok   planted: one coin word put back on the ring's card is caught ["Soaked", "Bare hands", "Talk to Bodo First-Spear", "Bodo First-Spear of the watch is asking after you.", "Ama trades in the ring of posts, south-west of the fire. See what your goods are worth.", "Controls", "F1: every key", "
CHECK ok   planted: a line with coin in it is caught ["Ama Two-Rivers", "Good hunting.", "Soaked", "Bare hands", "Barter with Ama Two-Rivers", "That will be two coppers from your purse.", "Ama trades in the ring of posts, south-west of the fire. See what your goods are worth.", "Controls", "F1: ever
259 key presses
TEST camp_pay_e2e FAIL (57 checks, 6 failed)
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**BASE86AE_test_config_live_people** (rc=1, 38 s)
```
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
CHECK FAIL dialogue.quirk_tics: 0.0 against 1.0 changes the talk [[{ "who": 72057594037927937, "text": "Hail and well met! I  vs [[{ "who": 72057594037927937, "text": "Hail and well met! I 
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
TEST config_live_people FAIL (27 checks, 1 failed)
(tail)
              [1] _choose (res://dialogue/dialogue_service.gd:582)
              [2] choose (res://dialogue/dialogue_service.gd:120)
              [3] _observe (res://tests/config_live/test_config_live_people.gd:140)
              [4] _initialize (res://tests/config_live/test_config_live_people.gd:89)
CHECK ok   people.schedule_jitter: 2.0 against 1.0 changes the people 3e8d6d016ba05827ea43d1340c518f9f3334fbac223272b6e0b13cb29db4 vs 3ccb3fbd9adee830cd4cf65604cde0afc9d9b8a1ddfb504cd43af5bea94c
TEST config_live_people FAIL (27 checks, 1 failed)
```

**BASE86AE_test_fix_companions** (rc=1, 242 s)
```
FAIL FC8 a night at the Flagon: nobody leaves the party or the war band  [the words came: false, , slept 0 min, party ["comp_bram", "comp_hilda", "comp_maren", "comp_vespera"], band ["comp_bram", "comp_hilda", "comp_maren", "comp_vespera"]]
PASS FC10 0 orphan nodes after the valley is torn down  [delta=0]
FIX COMPANIONS: 10/11 passed
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
(tail)
FAIL FC8 a night at the Flagon: nobody leaves the party or the war band  [the words came: false, , slept 0 min, party ["comp_bram", "comp_hilda", "comp_maren", "comp_vespera"], band ["comp_bram", "comp_hilda", "comp_maren", "comp_vespera"]]
PASS FC9 after a deed, talk gives each companion's own words (two differ)  [{ "comp_bram": "Bram Ironheel: \"No order made you do it. That\'s the trouble.\"", "comp_hilda": "Hilda Brennick: \"There\'s no glory in that. Only shame.\"" }]
PASS FC10 0 orphan nodes after the valley is torn down  [delta=0]
FIX COMPANIONS: 10/11 passed
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**BASE86AE_test_mouths_walked** (rc=1, 486 s)
```
FAIL W1 11 of 12 mouths walked in and out by the forward key: cave_mouth entrance_site_3: in: 2.25 m short of point 2 of 3, at (-823.5, 35.8, 299.97); before him: nothing; ground ahead: -0.05 -0.05 -0.05 -0.05 -0.05 -0.05 -0.05 -0.05 -0.05
FAIL W1 never held up more than 3.02 s
FAIL W2 W4 at the foot of 11 of 12 there is a prompt, the key takes him into that dungeon and out before the same mouth
MOUTHS WALKED: FAILED (4 checks, 3 failed)
WARNING: 1415 ObjectDB instances were leaked at exit (run with `--verbose` for details).
(tail)
FAIL W1 never held up more than 3.02 s
FAIL W2 W4 at the foot of 11 of 12 there is a prompt, the key takes him into that dungeon and out before the same mouth
ok   W3 the plant: a wall across the way is told
MOUTHS WALKED: FAILED (4 checks, 3 failed)
WARNING: 1415 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**BASE86AE_test_pad_pages** (rc=1, 128 s)
```
CHECK FAIL shut shops: the first open choice is a theft on 0 cards, and none starts the pad on it []
CHECK FAIL notice board: A takes the focused notice into the journal story:petition
CHECK ok   zero script errors and zero orphan nodes after teardown errors=0 orphans=0 
TEST pad_pages FAIL (89 checks, 2 failed)
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
(tail)
CHECK ok   talk: B says farewell and the panel shuts 
CHECK ok   every page closed again; nothing left open 
CHECK ok   zero script errors and zero orphan nodes after teardown errors=0 orphans=0 
TEST pad_pages FAIL (89 checks, 2 failed)
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**BASE86AE_test_ruler_save** (rc=1, 224 s)
```
CHECK FAIL RS9: the realm's ruler is the heir by name ["heir_too_small", "Edda of Loriwick", "Rowan Hearthbrook", "Edda of Loriwick"]
CHECK FAIL RS10: a succession by right, in the annals with both names []
CHECK FAIL RS11: saved, loaded, and the heir rules ["", ""]
TEST ruler_save FAIL (12 checks, 3 failed)
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
(tail)
region settlement hamlet_2 "Evunric" at (460, 500): stone, green round shrine_close, 29 buildings, hearthfolk, karst
region settlement hamlet_3 "Feniwyn" at (220, -640): cloth, scatter round fold, 7 buildings, fenfolk, highland_moor
CHECK FAIL RS11: saved, loaded, and the heir rules ["", ""]
TEST ruler_save FAIL (12 checks, 3 failed)
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**BASE86AE_test_sk_finesse** (rc=1, 315 s)
```
FAIL FIN4 planted fault (no riding perk): from 232 m the whistle is not heard; ridden, she ran at x1.00  [mode idle toast 'Bramble is too far away to hear you. Maud's lads at Harrow's Stable fetch strays, and so does any town's ostler.']
PASS FIN11 zero orphan nodes after the launcher is torn down  [0]
SK FINESSE: 11/12 passed
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
(tail)
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
PASS FIN10 quick save and quick load keep every finesse choice and its numbers  [{ "short.backstab_arc_deg": 30.0, "ranged.arrow_speed_mult": 1.2, "riding.call_radius_mult": 2.0 } -> { "short.backstab_arc_deg": 30.0, "ranged.arrow_speed_mult": 1.2, "riding.call_radius_mult": 2.0 }]
PASS FIN11 zero orphan nodes after the launcher is torn down  [0]
SK FINESSE: 11/12 passed
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**BASE86AE_test_sk_magic_knobs_live** (rc=1, 171 s)
```
FAIL KL3 where there is no magic nothing teaches it and nothing answers  [[] { "ok": false, "matter": false, "substance": "heat", "form": "touch", "display_name": "Pyre Palm", "site": "", "why": "no magic here" }]
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
(tail)
PASS KL2 beside the teacher it is written, for ink and time  [met true book 1 coin 205 -> 199, 30 minutes, said 'Flame Palm is written. Ready it with Tab.']
FAIL KL3 where there is no magic nothing teaches it and nothing answers  [[] { "ok": false, "matter": false, "substance": "heat", "form": "touch", "display_name": "Pyre Palm", "site": "", "why": "no magic here" }]
PASS KL4 at the usual rules the table writes and teaches again  [{ "id": "write", "text": "Write a new spell", "enabled": true, "hint": "6 coppers, 30 minutes." }]
sk_magic_knobs_live: 4 checks, 1 failed
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**BASE86AE_test_sk_magic_lich** (rc=1, 423 s)
```
FAIL ML1 down to the lich on foot  [in true, level 6 of 6, room  false; { "keys": 8, "nudged": 2, "stairs": 5, "used": ["lock:lock0", "lock:lock0", "lock:lock0"] }]
WARNING: 1415 ObjectDB instances were leaked at exit (run with `--verbose` for details).
(tail)
INFO level 6: used lock:lock0 (the key had lock:lock0)
INFO level 6: nothing more to open; the way is shut (points ["lock:lock0", "reward:4", "mech:m_shortcut", "boss"])
FAIL ML1 down to the lich on foot  [in true, level 6 of 6, room  false; { "keys": 8, "nudged": 2, "stairs": 5, "used": ["lock:lock0", "lock:lock0", "lock:lock0"] }]
sk_magic_lich: 2 checks, 1 failed
WARNING: 1415 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**BASE86AE_test_sk_magic_words** (rc=1, 0 s)
```
FAIL MG1 every theme has every magic word  [232 words, themes ["prehistoric"], off ["prehistoric: refuse.cast_bowl", "prehistoric: refuse.bowl"]]
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

FAIL MG1 every theme has every magic word  [232 words, themes ["prehistoric"], off ["prehistoric: refuse.cast_bowl", "prehistoric: refuse.bowl"]]
PASS MG2 every word keeps its places and its keys  [[]]
PASS MG3 planted: a lost key and a lost place are seen
sk_magic_words: 3 checks, 1 failed
```

**BASE86AE_test_take_over_anyone** (rc=1, 272 s)
```
CHECK FAIL TA01 the pages hold the whole town once and go round; looking changes nothing [1223, 14, 1209, 24, 1200]
TEST take_over_anyone FAIL (13 checks, 1 failed)
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
(tail)
CHECK ok   TA08 the evening, and the Flagon [{ "maelis_coin": ["Brana. Same bowl, I see. Did you sleep dry, at least?", "Brana. Same bowl, I see. Did you sleep dry, at least? / There\'s so much in the store that they\'ve stopped locking the side door. I\'ve told them. / Harvest Home is in two days. 
planted: { 72057594037927938: "Evening.", 72057594037927940: "Good, a face I needn\'t be polite to.", 72057594037927941: "Good day.", 72057594037927942: "You. What now? *Smells faintly of ale, and also strongly of ale*" }
CHECK ok   TA11 planted: without the mark nobody knows his name { 72057594037927938: "Evening.", 72057594037927940: "Good, a face I needn\'t be polite to.", 72057594037927941: "Good day.", 72057594037927942: "You. What now? *Smells faintly of ale, and also strongly of ale*" }
TEST take_over_anyone FAIL (13 checks, 1 failed)
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**BASE86AE_test_theme_fantasy_digest** (rc=1, 54 s)
```
  [FAIL] m4 5042b659948587d1506a3af41d20631b066e7bf5450ec243c04ee60590ebcf8f (275 items) expected 739813dc1db7f7023babf57df10345cace61298f0df697568815d18b399d30b2
  [FAIL] m5 255a2073fd41a44d6d4efa668e9499e9cb7f5388e46c70d375ecb0ca49ce361f (400 items) expected 0d61820a752b0321af3525d87a8a0c65b028afc79c9ea89b39aa7258f438e346
  [FAIL] em 086581a695bd9d28afc20ae422d45ee23517bb094a1d8ba29ace6845d0e9d799 (240 items) expected f8bd41babce4ea983b328bf0630458eb2b7b6d78824451630f0b74d72075e03d
  [FAIL] tg ede0f830560feb0577ea7cab2248e04f66ecaad4fa557267c0317b700eabad19 (53 items) expected 03d25d52bdfb8cbffdf237969e6d2bf09aeeeb20728778d75b955d62b8657dce
THEME DIGEST: FAIL (0/4 sections identical)
(tail)

  [FAIL] m4 5042b659948587d1506a3af41d20631b066e7bf5450ec243c04ee60590ebcf8f (275 items) expected 739813dc1db7f7023babf57df10345cace61298f0df697568815d18b399d30b2
  [FAIL] m5 255a2073fd41a44d6d4efa668e9499e9cb7f5388e46c70d375ecb0ca49ce361f (400 items) expected 0d61820a752b0321af3525d87a8a0c65b028afc79c9ea89b39aa7258f438e346
  [FAIL] em 086581a695bd9d28afc20ae422d45ee23517bb094a1d8ba29ace6845d0e9d799 (240 items) expected f8bd41babce4ea983b328bf0630458eb2b7b6d78824451630f0b74d72075e03d
  [FAIL] tg ede0f830560feb0577ea7cab2248e04f66ecaad4fa557267c0317b700eabad19 (53 items) expected 03d25d52bdfb8cbffdf237969e6d2bf09aeeeb20728778d75b955d62b8657dce
THEME DIGEST: FAIL (0/4 sections identical)
```

**BASE86AE_test_toll_takers_strike** (rc=124, 2701 s)
```
(tail)
INFO leg 2, 503 s: beast_on_kill (3) waits ahead
INFO leg 3, 615 s: hunters (2) waits ahead
INFO leg 4, 686 s: pilgrims (2) waits ahead
INFO leg 4, 760 s: patrol (4) waits ahead
INFO leg 5, 831 s: duel (1) waits ahead
INFO leg 6, 1027 s: ghost (1) waits ahead
```

**BASE86AE_test_town_at_peace** (rc=1, 154 s)
```
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
  [FAIL] [T1] nobody in the town walks with a bare blade or a raised shield -- bare {  }, raised [], of {  }
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
  [FAIL] [T2] planted, one who is told of a fight draws and is found; at peace it is put away -- Waiting_0_comp_alden: drawn false, then bare false
TOWN_PEACE_SUMMARY: passed=6 failed=2
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
(tail)
  [PASS] [T4] the drill master draws for a bout and puts it away after it -- false true false
  [PASS] [T7] a band that holds has its arms put away until a foe is up near it -- [[false, false], [true, true], [false, false]]
  [PASS] [T5] a companion keeps it put away beside a player at peace and draws with them -- calm true, drawn true, the player at ease for 8 half seconds
TOWN_PEACE_SUMMARY: passed=6 failed=2
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**BASE86AE_test_world_audio_bridge** (rc=5, 75 s)
```
FAIL [combat.live_parry_non_silent]: count=0 log=["swing:wpn_swing_blade", "hit:hit_plate", "hurt:actor_humanoid_hurt"]
FAIL [combat.live_block_metal_non_silent]: count=0
FAIL [combat.live_block_wood_non_silent]: count=0
FAIL [combat.live_guard_break_non_silent]: count=0
FAIL [combat.live_downed_death_cue]: count=0
WORLD_AUDIO_BRIDGE_TESTS: passed=80 failed=5 digest=38bfe23b264af2ab138dd01fc4479c59a5ea196a663a4defb2be1d5b0992b8f3
WARNING: 8449 ObjectDB instances were leaked at exit (run with `--verbose` for details).
(tail)
FAIL [combat.live_block_wood_non_silent]: count=0
FAIL [combat.live_guard_break_non_silent]: count=0
FAIL [combat.live_downed_death_cue]: count=0
WORLD_AUDIO_BRIDGE_TESTS: passed=80 failed=5 digest=38bfe23b264af2ab138dd01fc4479c59a5ea196a663a4defb2be1d5b0992b8f3
WARNING: 8449 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**THIRD_test_world_key_receivers** (rc=1, 294 s)
```
  FAIL: KR3 every other action does something of its own; unseen, with a reason: lock_on_switch_left, lock_on_switch_right, dig_tool, steal, companion_order (dig_tool)
WORLD_KEY_RECEIVERS_SUMMARY: passed=9 failed=1
(tail)
    yield: do yield
  PASS: KR1 each of 70 default keys does what its own action does ()
  PASS: KR2 each of 68 pad routes does what its own action does ()
  FAIL: KR3 every other action does something of its own; unseen, with a reason: lock_on_switch_left, lock_on_switch_right, dig_tool, steal, companion_order (dig_tool)
  PASS: KR4 planted: photo mode on the next-spell key is caught (does [card, photo mode], the action does [line, spell])
WORLD_KEY_RECEIVERS_SUMMARY: passed=9 failed=1
```

**test_camp_pay_e2e** (rc=1, 368 s)
```
CHECK FAIL P6: and every one shuts 
CHECK FAIL P6: a page opens with F1 
CHECK FAIL P6: and every one shuts 
CHECK FAIL P6: of 679 lines that may be called across the camp none names coin, drawn or not { "A copper says that crow goes first.": "copper" }
CHECK FAIL planted: one coin word put back among them is found 
CHECK FAIL P6: under the overlay there is no coin word but the HUD's purse { "Purse: no bundles of smoked meat": "Purse", "No bundles of smoked meat in your purse.": "purse", "Your purse 0 bundles of smoked meat · the stall holds 0 bundles of smoked meat": "purse", "Your purse 0 bundles of smoked meat · the stall holds 1000 bundles of smoked meat": "purse", "Party 0 of 4 · 0 deeds held · purse 0": "purse", "Hold coin in a counting-house or land in a town, and its council will bring its ledgers and motions to you.": "coin" }
TEST camp_pay_e2e FAIL (57 checks, 6 failed)
(tail)
CHECK FAIL P6: under the overlay there is no coin word but the HUD's purse { "Purse: no bundles of smoked meat": "Purse", "No bundles of smoked meat in your purse.": "purse", "Your purse 0 bundles of smoked meat · the stall holds 0 bundles of smoked meat": "purse", "Your purse 0 bundles of smoked me
CHECK ok   planted: without the theme's list the arrest card is back 
CHECK ok   planted: one coin word put back on the ring's card is caught ["Soaked", "Bare hands", "Talk to Bodo First-Spear", "Bodo First-Spear of the watch is asking after you.", "Ama trades in the ring of posts, south-west of the fire. See what your goods are worth.", "Controls", "F1: every key", "
CHECK ok   planted: a line with coin in it is caught ["Soaked", "Bare hands", "Barter with Ama Two-Rivers", "That will be two coppers from your purse.", "Ama trades in the ring of posts, south-west of the fire. See what your goods are worth.", "Controls", "F1: every key", "Move", "Look around", "Str
261 key presses
TEST camp_pay_e2e FAIL (57 checks, 6 failed)
```

**test_config_live_people** (rc=1, 51 s)
```
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
CHECK FAIL dialogue.quirk_tics: 0.0 against 1.0 changes the talk [[{ "who": 72057594037927937, "text": "Hail and well met! I  vs [[{ "who": 72057594037927937, "text": "Hail and well met! I 
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
TEST config_live_people FAIL (27 checks, 1 failed)
(tail)
              [1] _choose (res://dialogue/dialogue_service.gd:584)
              [2] choose (res://dialogue/dialogue_service.gd:120)
              [3] _observe (res://tests/config_live/test_config_live_people.gd:140)
              [4] _initialize (res://tests/config_live/test_config_live_people.gd:89)
CHECK ok   people.schedule_jitter: 2.0 against 1.0 changes the people 3e8d6d016ba05827ea43d1340c518f9f3334fbac223272b6e0b13cb29db4 vs 3ccb3fbd9adee830cd4cf65604cde0afc9d9b8a1ddfb504cd43af5bea94c
TEST config_live_people FAIL (27 checks, 1 failed)
```

**test_country_parties** (rc=1, 122 s)
```
FAIL CP1 the Chronicle's own parties travel this country, whence and whither as it says  [3, 2 of them between two of its towns; wrong [[432345564227567621, "Belunford", "Belorgard", "Belorgard", "Belorgard"], [432345564227567622, "Belunford", "Belorgard", "Belorgard", "Belorgard"]]]
REGION RIDE: 5/6 passed
(tail)
    T 2885100.8, tick 2885100, s 39.1 of road_21, set down at T 2884980.0 s 189.9, held 0.13
ValleyWorld arrival: Actor1001 held at (638.59, 28.85, -81.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (638.59, 28.85, -81.00) after 0.3 s
PASS CP3 along with it over the crossroads: the same party, never out of sight  [roads ["road_21", "road_22"], lost 0 times, at most 11 m off; from 39 to 15 m, { "moving": 26 }, at minute 828]
PASS CP5 planted: without the net of roads nobody travels between the towns
REGION RIDE: 5/6 passed
```

**test_fix_companions** (rc=1, 288 s)
```
FAIL FC8 a night at the Flagon: nobody leaves the party or the war band  [the words came: false, , slept 0 min, party ["comp_bram", "comp_hilda", "comp_maren", "comp_vespera"], band ["comp_bram", "comp_hilda", "comp_maren", "comp_vespera"]]
PASS FC10 0 orphan nodes after the valley is torn down  [delta=0]
FIX COMPANIONS: 10/11 passed
(tail)
PASS FC6 Hilda's 300: shut while the purse is short; paid by her join button, she joins  [hint='Hilda Brennick wants 300 copper up front. Your purse holds 70.' paid=300]
PASS FC7 a good deed earns Alden and he is named; the party cap of 4 keeps him waiting  [told=Word of what you did reaches Ser Alden of Oakhaven. He would ride with you now, if you ask him. hint=Ser Alden of Oakhaven shakes their head. 'You already lead 4. There's no room for me.']
FAIL FC8 a night at the Flagon: nobody leaves the party or the war band  [the words came: false, , slept 0 min, party ["comp_bram", "comp_hilda", "comp_maren", "comp_vespera"], band ["comp_bram", "comp_hilda", "comp_maren", "comp_vespera"]]
PASS FC9 after a deed, talk gives each companion's own words (two differ)  [{ "comp_bram": "Bram Ironheel: \"No order made you do it. That\'s the trouble.\"", "comp_hilda": "Hilda Brennick: \"There\'s no glory in that. Only shame.\"" }]
PASS FC10 0 orphan nodes after the valley is torn down  [delta=0]
FIX COMPANIONS: 10/11 passed
```

**test_mouths_walked** (rc=1, 558 s)
```
FAIL W1 11 of 12 mouths walked in and out by the forward key: cave_mouth entrance_site_3: in: 2.25 m short of point 2 of 3, at (-823.5, 35.8, 300.0); before him: nothing; ground ahead: -0.05 -0.05 -0.05 -0.05 -0.05 -0.05 -0.05 -0.05 -0.05
FAIL W1 never held up more than 3.02 s
FAIL W2 W4 at the foot of 11 of 12 there is a prompt, the key takes him into that dungeon and out before the same mouth
MOUTHS WALKED: FAILED (4 checks, 3 failed)
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
(tail)
FAIL W1 never held up more than 3.02 s
FAIL W2 W4 at the foot of 11 of 12 there is a prompt, the key takes him into that dungeon and out before the same mouth
ok   W3 the plant: a wall across the way is told
MOUTHS WALKED: FAILED (4 checks, 3 failed)
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_pad_pages** (rc=1, 171 s)
```
CHECK FAIL shut shops: the first open choice is a theft on 0 cards, and none starts the pad on it []
CHECK FAIL notice board: A takes the focused notice into the journal story:petition
CHECK ok   zero script errors and zero orphan nodes after teardown errors=0 orphans=0 
TEST pad_pages FAIL (89 checks, 2 failed)
(tail)
CHECK ok   talk: the d-pad moves down the choices /root/LivingValley/ValleyTalk/DialoguePanel/DialogueRoot/DialogueRow/DialogueColumn/DialogueBody/ChoiceColumn/ChoiceScroll/ChoicesList/Choice2
CHECK ok   talk: A says the focused choice 
CHECK ok   talk: B says farewell and the panel shuts 
CHECK ok   every page closed again; nothing left open 
CHECK ok   zero script errors and zero orphan nodes after teardown errors=0 orphans=0 
TEST pad_pages FAIL (89 checks, 2 failed)
```

**test_ruler_save** (rc=1, 216 s)
```
CHECK FAIL RS9: the realm's ruler is the heir by name ["heir_too_small", "Edda of Loriwick", "Rowan Hearthbrook", "Edda of Loriwick"]
CHECK FAIL RS10: a succession by right, in the annals with both names []
CHECK FAIL RS11: saved, loaded, and the heir rules ["", ""]
TEST ruler_save FAIL (12 checks, 3 failed)
(tail)
CHECK FAIL RS10: a succession by right, in the annals with both names []
region settlement hamlet_1 "Gwynostead" at (-300, -580): timber, street round timber_yard, 9 buildings, fjordfolk, birch_hills
region settlement hamlet_2 "Evunric" at (460, 500): stone, green round shrine_close, 29 buildings, hearthfolk, karst
region settlement hamlet_3 "Feniwyn" at (220, -640): cloth, scatter round fold, 7 buildings, fenfolk, highland_moor
CHECK FAIL RS11: saved, loaded, and the heir rules ["", ""]
TEST ruler_save FAIL (12 checks, 3 failed)
```

**test_sk_finesse** (rc=1, 387 s)
```
FAIL FIN4 planted fault (no riding perk): from 232 m the whistle is not heard; ridden, she ran at x1.00  [mode idle toast 'Bramble is too far away to hear you. Maud's lads at Harrow's Stable fetch strays, and so does any town's ostler.']
FAIL FIN9 Far Whistle: from 232 m she hears and sets off toward him; Long Stride: ridden she runs at x1.12; Easy on Her (1b, not chosen) leaves her wind x1.0; off the saddle x1.0  [called=true arrived=false in 60.0 s; rider_speed 1.00 drain 1.00; top 12.42 -> 3.40 m/s]
PASS FIN11 zero orphan nodes after the launcher is torn down  [0]
SK FINESSE: 10/12 passed
(tail)
region settlement hamlet_1 "Halafell" at (220, -600): fish, strand round well_square, 25 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
PASS FIN10 quick save and quick load keep every finesse choice and its numbers  [{ "short.backstab_arc_deg": 30.0, "ranged.arrow_speed_mult": 1.2, "riding.call_radius_mult": 2.0 } -> { "short.backstab_arc_deg": 30.0, "ranged.arrow_speed_mult": 1.2, "riding.call_radius_mult": 2.0 }]
PASS FIN11 zero orphan nodes after the launcher is torn down  [0]
SK FINESSE: 10/12 passed
```

**test_sk_magic_knobs_live** (rc=1, 232 s)
```
FAIL KL3 where there is no magic nothing teaches it and nothing answers  [[] { "ok": false, "matter": false, "substance": "heat", "form": "touch", "display_name": "Pyre Palm", "site": "", "why": "no magic here" }]
(tail)
region settlement hamlet_3 "Beliawyn" at (-500, -520): iron, street round forge_yard, 25 buildings, fenfolk, pine_upland
PASS KL1 alone at the table nothing is written, and it says whom to ask  [{ "id": "write", "text": "Write a new spell", "enabled": false, "hint": "Not alone. Ask one who teaches: Matron Edyth Barrow, at the shrine." }]
PASS KL2 beside the teacher it is written, for ink and time  [met true book 1 coin 205 -> 199, 30 minutes, said 'Flame Palm is written. Ready it with Tab.']
FAIL KL3 where there is no magic nothing teaches it and nothing answers  [[] { "ok": false, "matter": false, "substance": "heat", "form": "touch", "display_name": "Pyre Palm", "site": "", "why": "no magic here" }]
PASS KL4 at the usual rules the table writes and teaches again  [{ "id": "write", "text": "Write a new spell", "enabled": true, "hint": "6 coppers, 30 minutes." }]
sk_magic_knobs_live: 4 checks, 1 failed
```

**test_sk_magic_law** (rc=1, 309 s)
```
FAIL ML12 Rot seen is forbidden magic at once, and people think less of the caster  [Rot Dart 'forbidden magic' bounty 40, 5 of 5 think less, said []]
(tail)
region settlement hamlet_1 "Halafell" at (220, -600): fish, strand round well_square, 66 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 28 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): iron, street round forge_yard, 25 buildings, fenfolk, pine_upland
PASS ML11 a licensed Flame costs nothing, and the licence is saved  [kept true eyes 2 { "what": "lawful", "form": "bolt", "crime": "", "regime": "licensed", "witnesses": [], "rec": {  } }]
FAIL ML12 Rot seen is forbidden magic at once, and people think less of the caster  [Rot Dart 'forbidden magic' bounty 40, 5 of 5 think less, said []]
sk_magic_law: 13 checks, 1 failed
```

**test_sk_magic_lich** (rc=1, 437 s)
```
FAIL ML1 down to the lich on foot  [in true, level 6 of 6, room  false; { "keys": 8, "nudged": 2, "stairs": 5, "used": ["lock:lock0", "lock:lock0", "lock:lock0"] }]
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
(tail)
INFO level 6: used lock:lock0 (the key had lock:lock0)
INFO level 6: nothing more to open; the way is shut (points ["lock:lock0", "reward:4", "mech:m_shortcut", "boss"])
FAIL ML1 down to the lich on foot  [in true, level 6 of 6, room  false; { "keys": 8, "nudged": 2, "stairs": 5, "used": ["lock:lock0", "lock:lock0", "lock:lock0"] }]
sk_magic_lich: 2 checks, 1 failed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_sk_magic_words** (rc=1, 1 s)
```
FAIL MG1 every theme has every magic word  [232 words, themes ["prehistoric"], off ["prehistoric: refuse.cast_bowl", "prehistoric: refuse.bowl"]]
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

FAIL MG1 every theme has every magic word  [232 words, themes ["prehistoric"], off ["prehistoric: refuse.cast_bowl", "prehistoric: refuse.bowl"]]
PASS MG2 every word keeps its places and its keys  [[]]
PASS MG3 planted: a lost key and a lost place are seen
sk_magic_words: 3 checks, 1 failed
```

**test_take_over_anyone** (rc=1, 358 s)
```
CHECK FAIL TA01 the pages hold the whole town once and go round; looking changes nothing [1223, 14, 1209, 24, 1200]
TEST take_over_anyone FAIL (13 checks, 1 failed)
(tail)
CHECK ok   TA07b and after F5 and F9 { "ser_aldric": ["Hello, Brana. Mind the wheels.", "Hello, Brana. Mind the wheels. / Let the Republic of Caelilwick come. We\'ll be ready. / Harvest Home, in two days. I\'ve been told to bring a pie, and I can\'t bake. / *Checks their reflection in a puddle* / I\
evening: { "maelis_coin": ["Brana. Same bowl, I see. Did you sleep dry, at least?", "Brana. Same bowl, I see. Did you sleep dry, at least? / There\'s so much in the store that they\'ve stopped locking the side door. I\'ve told them. / Harvest Home is in two days. Bring your appetite and leave your k
CHECK ok   TA08 the evening, and the Flagon [{ "maelis_coin": ["Brana. Same bowl, I see. Did you sleep dry, at least?", "Brana. Same bowl, I see. Did you sleep dry, at least? / There\'s so much in the store that they\'ve stopped locking the side door. I\'ve told them. / Harvest Home is in two days. 
planted: { 72057594037927938: "Evening.", 72057594037927940: "Good, a face I needn\'t be polite to.", 72057594037927941: "Good day.", 72057594037927942: "You. What now? *Smells faintly of ale, and also strongly of ale*" }
CHECK ok   TA11 planted: without the mark nobody knows his name { 72057594037927938: "Evening.", 72057594037927940: "Good, a face I needn\'t be polite to.", 72057594037927941: "Good day.", 72057594037927942: "You. What now? *Smells faintly of ale, and also strongly of ale*" }
TEST take_over_anyone FAIL (13 checks, 1 failed)
```

**test_theme_fantasy_digest** (rc=1, 43 s)
```
  [FAIL] m4 5042b659948587d1506a3af41d20631b066e7bf5450ec243c04ee60590ebcf8f (275 items) expected 739813dc1db7f7023babf57df10345cace61298f0df697568815d18b399d30b2
  [FAIL] m5 255a2073fd41a44d6d4efa668e9499e9cb7f5388e46c70d375ecb0ca49ce361f (400 items) expected 0d61820a752b0321af3525d87a8a0c65b028afc79c9ea89b39aa7258f438e346
  [FAIL] em 086581a695bd9d28afc20ae422d45ee23517bb094a1d8ba29ace6845d0e9d799 (240 items) expected f8bd41babce4ea983b328bf0630458eb2b7b6d78824451630f0b74d72075e03d
  [FAIL] tg ede0f830560feb0577ea7cab2248e04f66ecaad4fa557267c0317b700eabad19 (53 items) expected 03d25d52bdfb8cbffdf237969e6d2bf09aeeeb20728778d75b955d62b8657dce
THEME DIGEST: FAIL (0/4 sections identical)
(tail)

  [FAIL] m4 5042b659948587d1506a3af41d20631b066e7bf5450ec243c04ee60590ebcf8f (275 items) expected 739813dc1db7f7023babf57df10345cace61298f0df697568815d18b399d30b2
  [FAIL] m5 255a2073fd41a44d6d4efa668e9499e9cb7f5388e46c70d375ecb0ca49ce361f (400 items) expected 0d61820a752b0321af3525d87a8a0c65b028afc79c9ea89b39aa7258f438e346
  [FAIL] em 086581a695bd9d28afc20ae422d45ee23517bb094a1d8ba29ace6845d0e9d799 (240 items) expected f8bd41babce4ea983b328bf0630458eb2b7b6d78824451630f0b74d72075e03d
  [FAIL] tg ede0f830560feb0577ea7cab2248e04f66ecaad4fa557267c0317b700eabad19 (53 items) expected 03d25d52bdfb8cbffdf237969e6d2bf09aeeeb20728778d75b955d62b8657dce
THEME DIGEST: FAIL (0/4 sections identical)
```

**test_toll_takers_strike** (rc=124, 2700 s)
```
(tail)
INFO leg 2, 530 s: beast_on_kill (3) waits ahead
INFO leg 3, 603 s: hunters (2) waits ahead
INFO leg 3, 673 s: patrol (3) waits ahead
INFO leg 4, 748 s: duel (1) waits ahead
INFO leg 4, 822 s: pilgrims (2) waits ahead
INFO leg 6, 1055 s: ghost (1) waits ahead
```

**test_town_at_peace** (rc=1, 187 s)
```
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
  [FAIL] [T1] nobody in the town walks with a bare blade or a raised shield -- bare {  }, raised [], of {  }
SCRIPT ERROR: Invalid type in function 'held (via call)' in base 'Node3D (PoiBodyStand)'. Cannot convert argument 2 from StringName to Dictionary.
  [FAIL] [T2] planted, one who is told of a fight draws and is found; at peace it is put away -- Waiting_0_comp_alden: drawn false, then bare false
  [FAIL] [T5] a companion keeps it put away beside a player at peace and draws with them -- calm false, drawn true, the player at ease for 0 half seconds
TOWN_PEACE_SUMMARY: passed=5 failed=3
(tail)
  [PASS] [T3] a blow starts at once, the blade is in the hand on the same tick -- true false
  [PASS] [T6] the stroke falls as soon from the scabbard as from the hand -- { "hand": [16, true, true], "scabbard": [16, false, true] }
  [PASS] [T4] the drill master draws for a bout and puts it away after it -- false true false
  [PASS] [T7] a band that holds has its arms put away until a foe is up near it -- [[false, false], [true, true], [false, false]]
  [FAIL] [T5] a companion keeps it put away beside a player at peace and draws with them -- calm false, drawn true, the player at ease for 0 half seconds
TOWN_PEACE_SUMMARY: passed=5 failed=3
```

**test_valley_deeds_live** (rc=1, 159 s)
```
CHECK FAIL the quest is in the player's journal story:petition
CHECK ok   zero script errors and zero orphan nodes after teardown errors=0 orphans=0 
TEST valley_deeds_live FAIL (18 checks, 1 failed)
(tail)
CHECK ok   a spell's fire in the square (MatterDeeds shape) becomes an Arson deed with witnesses by sight line 1
CHECK ok   the presenter ticks (barks, the watch, proclamations) without error 
CHECK ok   ws6b: the valley's spell caster sends its matter deeds to ws5's presenter (on_matter_deed) Node(ValleyDeedsPresenter)::on_matter_deed
CHECK ok   ws6b: the matter steps on a worker, and the spell HUD is on the HUD orchestrator bound to the caster ValleySpellHud:<PanelContainer#2904756909565>
CHECK ok   zero script errors and zero orphan nodes after teardown errors=0 orphans=0 
TEST valley_deeds_live FAIL (18 checks, 1 failed)
```

**test_world_audio_bridge** (rc=5, 51 s)
```
FAIL [combat.live_parry_non_silent]: count=0 log=["swing:wpn_swing_blade", "hit:hit_plate", "hurt:actor_humanoid_hurt"]
FAIL [combat.live_block_metal_non_silent]: count=0
FAIL [combat.live_block_wood_non_silent]: count=0
FAIL [combat.live_guard_break_non_silent]: count=0
FAIL [combat.live_downed_death_cue]: count=0
WORLD_AUDIO_BRIDGE_TESTS: passed=80 failed=5 digest=38bfe23b264af2ab138dd01fc4479c59a5ea196a663a4defb2be1d5b0992b8f3
(tail)
FAIL [combat.live_parry_non_silent]: count=0 log=["swing:wpn_swing_blade", "hit:hit_plate", "hurt:actor_humanoid_hurt"]
FAIL [combat.live_block_metal_non_silent]: count=0
FAIL [combat.live_block_wood_non_silent]: count=0
FAIL [combat.live_guard_break_non_silent]: count=0
FAIL [combat.live_downed_death_cue]: count=0
WORLD_AUDIO_BRIDGE_TESTS: passed=80 failed=5 digest=38bfe23b264af2ab138dd01fc4479c59a5ea196a663a4defb2be1d5b0992b8f3
```

**test_world_key_receivers** (rc=1, 382 s)
```
  FAIL: KR1 each of 70 default keys does what its own action does (move_forward (KEY_W) does [do move, pitch], the action does [do look, do move])
WORLD_KEY_RECEIVERS_SUMMARY: passed=9 failed=1
(tail)
    yield: do yield
  FAIL: KR1 each of 70 default keys does what its own action does (move_forward (KEY_W) does [do move, pitch], the action does [do look, do move])
  PASS: KR2 each of 68 pad routes does what its own action does ()
  PASS: KR3 every other action does something of its own; unseen, with a reason: lock_on_switch_left, lock_on_switch_right, steal, companion_order ()
  PASS: KR4 planted: photo mode on the next-spell key is caught (does [card, photo mode], the action does [line, spell])
WORLD_KEY_RECEIVERS_SUMMARY: passed=9 failed=1
```
