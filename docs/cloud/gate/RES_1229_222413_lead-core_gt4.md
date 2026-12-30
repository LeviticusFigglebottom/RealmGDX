# Result 1229_222413_lead-core_gt4 (final)
- branch: claude/cloud-z-r29; run on 6cde8006, 86ae5988, fed5ee5c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 131 pass, 38 not green; SCRIPT ERROR 8

# PART 2 IS THROUGH (06:01 UTC, 30 December): 182 rows on 6cde8006
**127 green and 18 not green here; 37 rows are GT14's (RES_1229_222413_lead-core_gt14). Of my 18: 4 NEW since 86ae59887d, 14 old.**
The four new ones, two of them faults of the game:
1. **row 512: after a theft the watch never comes** (all four guards are after Brannoc): PEOPLE.
2. **row 212: whistled for at Maud's rail, the horse cannot be mounted with X**, the stable's card opens: MOTION.
3. row 44: test_data_packs wants `gen_expected.py`, the bake alone does not cure it: whoever bakes.
4. row 482: a test's made-up river is passed by since 8126f7c5: a line in the test.
Old, but seen by a player: row 662 (the Chronicle opens at another year), row 530 (a night's save is not the same twice).

**Taken by GT4: part 2 of 6: rows 2, 8, 14 and so on to 1088 of the core list on 6cde8006 (182 rows).** Before all else I hold. **I go from the beginning (small ones slip ahead); whoever helps takes from row 1088 upwards: name your rows in a RES_1229_222413_lead-core page and I drop them at my next look.** A red runs once more alone and then on 86ae59887d.
My orders let me push to RES pages and STATUS_GT4 only, not to INBOX_Z: **every red stands here at the top the moment it is known**, and in one line in STATUS_GT4.

**Reds so far:**
- **NEW** **row 44 test_data_packs: 28 of its 29 red rows are NOT the bake.** The bake cures one (cache.no_pack_still_hits_the_shipped_files, inn). The 28 are `parity.*` on data/ai (the folder's list, combat_enemies, mounts, belorgard_places): `tools/mod_lint/tests/fixtures/expected.json` was last written on batch 9 and data/ai has changed since (flagon_hall.json and flagon_house.json are new, six files changed). `python3 tools/mod_lint/tests/gen_expected.py --check` says so itself; **cure: run it without --check and commit the file.** Not the game's fault; the Python gate of mod_lint will be red by the same.
- **NEW** **row 212 test_pad_first_hour, for MOTION: whistled for at Maud's rail, the horse cannot be mounted with X: the stable's card opens instead.** Twice red here; on 86ae59887d the key means the horse there. Measured in a copy: she has come up to him and stands 0.29 m from him (centre to centre), 19 degrees off his body's facing; the rail is 1.94 m off, straight ahead (0 degrees); the target is the card, and stays it 3 s later. `ValleyMounts._means_rail` (valley_mounts.gd:1366, since e0b35b2e07) goes by the angle of what he looks at, and so near the angle says little: he stands against her flank. Cure by reading, not tried: whoever touches her (under a metre from her trunk) means her, unless he faces away. H10 "the map by pad" is only its consequence: the card is still open. Beside it an OLD one: H09 asks for the saddle ten frames after the key (red on 86ae59887d), and he climbs up now: the test must wait.
- **NEW** **row 512 test_w_watch_comes WC4, for PEOPLE: after a theft seen in the square the watch knows, and never comes to him.** Twice red here (150 s, 116 minutes of the game); on 86ae59887d the guard is with him after 12 s, 9 minutes. The test is the same file. **Green on fed5ee5cde too (13 s), so it is not the ten audited commits: it came with the lanes' joins after them.** Shown by a copy: there is NO warrant: the watch "knows" (WC3 green), but `arrest_goal` is empty for the whole 150 s, so nobody is sent; he is not in a fight and no card is open (my first suspicion of 8b32a83b81 was wrong). **THE CAUSE, shown by copies on both builds: all four guards of the town are out after Brannoc Ashby, the dice cheat, and no guard takes a second warrant.** At the moment of the player's theft: here torwald_reed, garren_pike, lyra_fenwick and night_watch each hold the goal "arrest" against Brannoc for one old theft of his (deed_kind 4 at tick 1037640; all four since tick 1039920); on fed5ee5cde no guard holds any, and torwald_reed takes the player's at once. They never finish with him (still so 116 minutes of the game later). The theft is the event `dice_cheat` of data/ai/flagon_house.json ("deed": "Theft", "secret": true, 1500 ticks ago, Tobble cheated of his money; Brannoc and Wendel Marsh know of it). In the inn's own small world it stayed there; in the town's it reaches the watch, most likely by Wendel's telling (`nightly`: honest witnesses report). It came with a1f15caa74, by which the four of the Flagon's old room, Brannoc among them, are people of the town. Two things to mend, both by reading and not tried: (1) his old theft should not be a warrant of the town's watch (or be settled when he moves in); (2) "one warrant per crime" does not hold within one tick: PeopleSim gathers `_guard_intent` of all guards before any is applied (people_sim.gd:55 to 59), so all who know of a crime take it together. Either cure sets the watch free; without (2) any crime all guards hear of at once empties the town of its watch.
- **NEW** row 482 test_sk_river_keys RK9 ("one on his way home swims it", lowest 0.00 for -1.05): red here twice and on fed5ee5cde, green on 86ae59887d: from the ten commits, 8126f7c5a2. **The test's world, not the game:** `ValleyWorld.stand_y_at` asked `ground_y_at` before; the quick way asks the landscape itself, and the test's MadeWorld (the only class that extends ValleyWorld) puts its river in `ground_y_at`. By reading, the real valley gets the same height by both. Cure: MadeWorld overrides stand_y_at too, or the last lines of stand_y_at end in `return ground_y_at(x, z)`.
- **OLD** row 32 test_bare_foes_aim, nine rows (BF1 to BF4) of the staff's spell: the same nine with the same figures on 86ae59887d and fed5ee5cde; the test's, not the game's: GT3 has shown why (RES_1229_181704_weapons_gt3).
- **OLD** row 92 test_news_has_words NW2: the same on 86ae59887d and on a repeat. The lines are good English for a lost caravan ("the wagons never came through", "a line of wheel marks"); the row looks for the words caravan or carts alone. The test's; "wagons" added to it cures it.
- **OLD** row 56 test_pack_preset_off_e2e, 7 of 8: S7 the notice of a pack that is off: the same on 86ae59887d and on a repeat. By reading, the test's: it takes the FIRST line of the notice that holds "which is off", and that line is now the watchman's ("A watchman calls after the last cart ..."): two notices stand in one. The sentence itself is there, else the row's text would be empty. Let _said_off() take the line that holds the words.
- **OLD** row 194 test_world_key_receivers_saddle KR3: dig_tool alone, which the row's list of actions unseen for a reason does not hold (it wants a spade in the pack). The sister test_world_key_receivers is red with the same one word on 86ae59887d and fed5ee5cde (GT8, RES_1229_181437_people_gt8). The test's; this saddle half itself was not run on 86ae59887d.
- **OLD** row 632 test_town_own_card: every row green, exit 0, but 5 SCRIPT ERRORs: the townlife asks ensure_election_sim of the session (town_election.gd:160) and the test's own small Sess has no such function. The same five on 8858bd92, which 86ae59887d holds (GT7, 25 December, RES_1225_111441_z-b9-core_gt7, with test_town_credit beside it). The test's: one line in Sess.
- **OLD** row 866 test_ws3_talk T3, two rows (the clerk's hook: "Bad Blood at Draidor" on the board, errand_guild_timber in the journal): the same two in batch 10, 267183680, which 86ae59887d holds (GT7, RES_1225_182733_z-b10-gate_gt7). MQ's (errands) or T's; nobody has said yet whether the game or the test is right.
- **OLD** row 176 test_pack_story_play M1, two rows: the row counts eight story lines, the game has twelve (beams, below, count, crown, drum, faith, guilds, halls, past, petition, war, wild); the same twelve files stand in data/stories/lines on 86ae59887d (compared, not run there), and with the mod there are thirteen, one more, as meant. The test's: 12 and 13 for 8 and 9, or better the difference alone.
- **OLD** row 218 test_journey_continuity JC15 (F7 to the inn and back changes the Chronicle's hash): the same row with the very same two values on 9ea60e94, 25 December, in T's table of known reds (RES_1225_111441_z-b9-core_gt4).
- **OLD** row 518 test_fix_defeat DW1 (the pack downs him, standing still at the den): falls out differently from run to run, on 86ae59887d too: red there with GT3 (RES_1229_225045_weapons-round2_gt3), green there with GT6 (RES_1229_235501_weapons-round2b_gt6). The other 13 rows are green here.
- **OLD** row 566 test_war_preset_old, 0 of 2 and a SCRIPT ERROR of the test (test_war_presets.gd:151): the same in every line on 86ae59887d. The crown "A Beset Crown" of this seed is at peace ("If war comes ..."), so the row that wants a war on the card fails and no envoy ever sets out. No earlier verdict on the hub: nobody has said yet whether the preset ought to begin at war (then it is the game's) or the test's seed has drifted.
- **OLD** row 554 test_war_brought [LATE], 24 of 25: red on 86ae59887d in the same way, and twice here. The test's: to let three hours pass it waits in the Flagon hour by hour (`_flagon("wait_hour")`), but the herald has by then come up to the ruler at the inn's door, the key there means "Hear the herald" and not the rest, so the hours do not pass (once it pressed the key and heard him). Whether the card opens by itself after three hours is therefore not shown by it, right or wrong. Cure: let the hours pass away from the herald, or by the clock (ValleyOrientation.pass_minutes). It was green on 25 December (093efc5f).
- **OLD** row 662 test_valley_memory_journey MJ3 (the Chronicle's book does not open at the leaf of the stone's event, but at Leafshed, Year 2): the same row with the same page on 9ea60e94, 25 December, which 86ae59887d holds (GT7, RES_1225_111441_z-b9-core_gt7). A player sees it: he asks the book from the carved stone and stands before another year. Nobody seems to have it yet: MQ's or whoever has the chronicle's book.
- **OLD** row 668 test_wild_country_nests: as it stands no verdict: line 217 asks stats["ms"], which the planner of the dens no longer writes; SCRIPT ERROR, and the test stands idle for ever (46 minutes here; the same on 9ea60e94's descendants, GT7 and GT3 on 25 December). Two words of it: stats.get("ms", 0.0) and stats.get("tried", 0). **With both mended, in a copy, it is green, 8 of 8 (row below).**
- **OLD** row 530 test_sleep_frame SF1 and SF1b: a night's sleep does not end the same twice: green in my first run, red in the second (section PLYR/0/spell_craft), red on 86ae59887d too, with the same two hashes the other way round. GT6 had it in PLYR/0/road_life. A fault of the game's determinism, small and old: two saves of one night can differ. SF3 (frames under 100 ms) was load here: alone 6cde8006 keeps the limit; 86ae59887d does not (135 ms in the wait).

Row 2, raw_rng_lint check (Python): pass: 0 errors; 0 global or unseeded uses in 0 files

Row 308 test_db_riddle_reach is green: 77 minutes; its first try was cut by my limit of an hour. Give it two hours.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| row 8: test_life_lock_purse | - | PASS | 481 | 4.4 | 0 | - | 6cde8006 |
| row 884: test_ws9_prop_baker | - | PASS | 3 | 0 | 0 | - | 6cde8006 |
| row 908: test_ws9b_casters | - | PASS | 78 | 3.0 | 0 | - | 6cde8006 |
| row 20: test_we_horse_unit | - | PASS | 73 | 3.1 | 0 | - | 6cde8006 |
| row 14: test_we_shelter | - | PASS | 293 | 3.1 | 0 | - | 6cde8006 |
| row 80: test_config_live_magic | - | PASS | 180 | 3.2 | 0 | - | 6cde8006 |
| row 26: test_door_in_a_fight | - | PASS | 299 | 4.4 | 0 | - | 6cde8006 |
| row 32: test_bare_foes_aim | --fixed-fps 60 | RED (exit 1) | 306 | 4.3 | 0 | - | 6cde8006 |
| row 50: test_theme_town_build | - | PASS | 197 | 3.2 | 0 | - | 6cde8006 |
| row 38: test_snow_rule | - | PASS | 234 | 3.8 | 0 | - | 6cde8006 |
| row 62: test_zero_raw_rng_determinism | - | PASS | 61 | 3.0 | 0 | - | 6cde8006 |
| row 44: test_data_packs | - | RED (exit 1) | 224 | 3.1 | 0 | - | 6cde8006 |
| row 86: test_first_rules | - | PASS | 74 | 3.1 | 0 | 2 | 6cde8006 |
| row 92: test_news_has_words | - | RED (exit 1) | 84 | 3.1 | 0 | - | 6cde8006 |
| row 56: test_pack_preset_off_e2e | - | RED (exit 1) | 307 | 4.5 | 0 | - | 6cde8006 |
| row 74: test_living_clock_valley | - | PASS | 222 | 4.2 | 0 | - | 6cde8006 |
| row 92: test_news_has_words, once more | - | RED (exit 1) | 60 | 3.1 | 0 | - | 6cde8006 |
| row 92: test_news_has_words on 86ae5988 | - | RED (exit 1) | 61 | 3.1 | 0 | - | 86ae5988 |
| row 68: test_day_clock | - | PASS | 54 | 3.0 | 0 | - | 6cde8006 |
| row 98: test_yard_dark_age | --fixed-fps 60 | PASS | 211 | 4.5 | 0 | - | 6cde8006 |
| row 116: test_first_seeds | - | PASS | 85 | 3.1 | 0 | - | 6cde8006 |
| row 56: test_pack_preset_off_e2e, once more | - | RED (exit 1) | 293 | 4.5 | 0 | - | 6cde8006 |
| row 128: test_take_over_servant | - | PASS | 273 | 4.3 | 0 | - | 6cde8006 |
| row 134: test_config_seed_worlds | - | PASS | 57 | 3.0 | 0 | - | 6cde8006 |
| row 140: test_config_live_wave7a_world_systems | - | PASS | 67 | 3.1 | 0 | - | 6cde8006 |
| row 56: test_pack_preset_off_e2e on 86ae5988 | - | RED (exit 1) | 260 | 4.6 | 0 | 1414 | 86ae5988 |
| row 104: test_kin_greets_servant | - | PASS | 604 | 4.7 | 0 | - | 6cde8006 |
| row 146: test_config_live_wave12_rng_salts | - | PASS | 76 | 3.3 | 0 | - | 6cde8006 |
| row 152: test_deed_sounds | - | PASS | 53 | 3.0 | 0 | - | 6cde8006 |
| row 170: test_extended_panel_models | - | PASS | 62 | 3.0 | 0 | - | 6cde8006 |
| row 164: test_ui_safe_zone | - | PASS | 89 | 3.1 | 0 | 2 | 6cde8006 |
| row 182: test_valley_extended_wiring_save | - | PASS | 58 | 3.0 | 0 | - | 6cde8006 |
| row 230: test_w_prices_move | - | PASS | 103 | 3.0 | 0 | - | 6cde8006 |
| row 260: test_w_brew_pays | - | PASS | 60 | 3.0 | 0 | - | 6cde8006 |
| row 314: test_interior_blueprints | - | PASS | 57 | 3.0 | 0 | - | 6cde8006 |
| row 320: test_valley_region_on | - | PASS | 60 | 3.1 | 0 | - | 6cde8006 |
| row 110: test_hungry_night | - | PASS | 474 | 4.8 | 0 | - | 6cde8006 |
| row 350: test_town_talk | - | PASS | 60 | 3.0 | 0 | - | 6cde8006 |
| row 410: test_core_init_counts | - | PASS | 52 | 3.1 | 0 | - | 6cde8006 |
| row 194: test_world_key_receivers_saddle | - | RED (exit 1) | 387 | 5.1 | 0 | - | 6cde8006 |
| row 488: test_sk_wits_keys | - | PASS | 56 | 3.1 | 0 | - | 6cde8006 |
| row 632: test_town_own_card | - | exit 0, but 5 SCRIPT ERROR | 49 | 3.1 | 5 | - | 6cde8006 |
| row 866: test_ws3_talk | - | RED (exit 1) | 152 | 3.0 | 0 | - | 6cde8006 |
| row 188: test_accessibility_live_reach | - | PASS | 279 | 4.1 | 0 | - | 6cde8006 |
| row 920: test_review_loot_rebuild | - | PASS | 52 | 3.3 | 0 | - | 6cde8006 |
| row 236: test_we_settlement_sky | - | PASS | 111 | 3.1 | 0 | - | 6cde8006 |
| row 536: test_wild_evenings | - | PASS | 89 | 3.0 | 0 | - | 6cde8006 |
| row 122: test_own_story_provinces | - | PASS | 623 | 4.8 | 0 | - | 6cde8006 |
| row 542: test_companion_pose | - | PASS | 52 | 3.1 | 0 | - | 6cde8006 |
| row 440: test_sk_might | - | PASS | 293 | 4.8 | 0 | - | 6cde8006 |
| row 158: test_score_in_inn | - | PASS | 84 | 4.6 | 0 | - | 6cde8006 |
| row 272: test_rig | --fixed-fps 60 | PASS | 72 | 3.0 | 0 | - | 6cde8006 |
| row 584: test_roadside_clear | - | PASS | 197 | 3.1 | 0 | - | 6cde8006 |
| row 590: test_service_rules | - | PASS | 48 | 3.0 | 0 | - | 6cde8006 |
| row 602: test_realm_law_book | - | PASS | 70 | 3.0 | 0 | - | 6cde8006 |
| row 626: test_town_crises | - | PASS | 52 | 3.1 | 0 | - | 6cde8006 |
| row 242: test_we_snow_seen | - | PASS | 299 | 4.8 | 0 | - | 6cde8006 |
| row 656: test_wild_hunt | - | PASS | 59 | 3.2 | 0 | - | 6cde8006 |
| row 680: test_sk_old_rites | - | PASS | 109 | 3.2 | 0 | - | 6cde8006 |
| row 200: test_text_fit_in_world | - | PASS | 541 | 4.6 | 0 | - | 6cde8006 |
| row 686: test_w_bodies | - | PASS | 85 | 3.0 | 0 | - | 6cde8006 |
| row 290: test_ws8b_species_hooks | - | PASS | 96 | 3.4 | 0 | - | 6cde8006 |
| row 620: test_town_kinds1 | - | PASS | 51 | 3.0 | 0 | - | 6cde8006 |
| row 248: test_we_road_ahead_e2e | - | PASS | 343 | 4.7 | 0 | - | 6cde8006 |
| row 674: test_we_camp | - | PASS | 56 | 3.1 | 0 | - | 6cde8006 |
| row 296: test_site_puzzles | - | PASS | 328 | 3.0 | 0 | - | 6cde8006 |
| row 362: test_grounded_props | - | PASS | 196 | 4.3 | 0 | - | 6cde8006 |
| row 938: test_m_realm_watch | - | PASS | 70 | 3.1 | 0 | - | 6cde8006 |
| row 944: test_qa_first_hour_and_save_fuzz_bot | - | PASS | 55 | 3.0 | 0 | - | 6cde8006 |
| row 956: test_street_net | - | PASS | 90 | 3.1 | 0 | - | 6cde8006 |
| row 254: test_w_fix_trade_live | - | PASS | 1023 | 5.0 | 0 | - | 6cde8006 |
| row 710: test_region_site_out | - | PASS | 48 | 3.0 | 0 | - | 6cde8006 |
| row 728: test_story_lines | - | PASS | 52 | 3.0 | 0 | - | 6cde8006 |
| row 746: test_town_matters | - | PASS | 50 | 3.0 | 0 | - | 6cde8006 |
| row 800: test_rooms_audit | - | PASS | 60 | 3.0 | 0 | - | 6cde8006 |
| row 848: test_goal_plate | - | PASS | 216 | 3.0 | 0 | - | 6cde8006 |
| row 872: test_orientation_line | - | PASS | 54 | 3.0 | 0 | - | 6cde8006 |
| row 878: test_onboarding_card_height | - | PASS | 48 | 3.1 | 0 | - | 6cde8006 |
| row 278: test_bow_on_his_back | --fixed-fps 60 | PASS | 229 | 4.6 | 0 | - | 6cde8006 |
| row 212: test_pad_first_hour | - | RED (exit 2) | 263 | 4.9 | 0 | - | 6cde8006 |
| row 266: test_release_dev_gate | - | PASS | 203 | 4.5 | 0 | - | 6cde8006 |
| row 212: test_pad_first_hour, once more | - | RED (exit 2) | 306 | 5.0 | 0 | - | 6cde8006 |
| row 212: test_pad_first_hour on 86ae5988 | - | RED (exit 1) | 257 | 5.0 | 0 | 1414 | 86ae5988 |
| row 212, a copy of test_pad_first_hour that waits till he is in the saddle (trial) | - | RED (exit 2) | 347 | 4.9 | 0 | - | 6cde8006 |
| row 206: test_every_place_page_inn | - | PASS | 237 | 5.3 | 0 | - | 6cde8006 |
| row 176: test_pack_story_play | - | RED (exit 2) | 860 | 6.0 | 0 | - | 6cde8006 |
| row 212, the copy with the angles printed (trial 2) | - | RED (exit 2) | 392 | 5.0 | 0 | - | 6cde8006 |
| row 218: test_journey_continuity | - | RED (exit 1) | 315 | 5.6 | 0 | - | 6cde8006 |
| row 284: test_anim_events | - | PASS | 50 | 3.2 | 0 | - | 6cde8006 |
| row 224: test_w_day_enough_live | - | PASS | 364 | 5.6 | 0 | - | 6cde8006 |
| row 302: test_near_things | - | PASS | 135 | 3.6 | 0 | - | 6cde8006 |
| row 368: test_ws5c_one_purse | - | PASS | 217 | 4.2 | 0 | - | 6cde8006 |
| row 512: test_w_watch_comes | - | RED (exit 1) | 374 | 4.6 | 0 | - | 6cde8006 |
| row 518: test_fix_defeat | - | RED (exit 1) | 796 | 4.6 | 0 | - | 6cde8006 |
| row 422: test_life_betrayal | - | PASS | 979 | 4.6 | 0 | - | 6cde8006 |
| row 692: test_places_apart | - | PASS | 217 | 3.3 | 0 | - | 6cde8006 |
| row 794: test_audit11_fixes | - | PASS | 63 | 3.1 | 0 | - | 6cde8006 |
| row 512: test_w_watch_comes, once more | - | RED (exit 1) | 356 | 4.6 | 0 | - | 6cde8006 |
| row 926: test_region_plan | - | PASS | 123 | 3.1 | 0 | - | 6cde8006 |
| row 950: test_settlement_people | - | PASS | 128 | 3.1 | 0 | - | 6cde8006 |
| row 512: test_w_watch_comes on 86ae5988 | - | PASS | 201 | 4.2 | 0 | 1414 | 86ae5988 |
| row 986: test_db_history | - | PASS | 67 | 3.1 | 0 | - | 6cde8006 |
| row 788: test_bow_draw | --fixed-fps 60 | PASS | 92 | 3.3 | 0 | - | 6cde8006 |
| row 992: test_m13_sdk_scaffold_roundtrip | - | PASS | 59 | 3.0 | 0 | - | 6cde8006 |
| row 1028: test_ledge | - | PASS | 99 | 3.2 | 0 | - | 6cde8006 |
| row 332: test_we_fire_journey | - | PASS | 313 | 4.6 | 0 | - | 6cde8006 |
| row 1034: test_styles_agree | - | PASS | 60 | 3.0 | 0 | - | 6cde8006 |
| row 374: test_horse_river | - | PASS | 187 | 4.3 | 0 | - | 6cde8006 |
| row 1064: test_n_city_day | - | PASS | 170 | 3.1 | 0 | - | 6cde8006 |
| row 1070: test_n_horse_market | - | PASS | 259 | 3.2 | 0 | - | 6cde8006 |
| row 338: test_war_band_journey | - | PASS | 422 | 4.9 | 0 | - | 6cde8006 |
| row 512: test_w_watch_comes on fed5ee5c | - | PASS | 227 | 4.2 | 0 | - | fed5ee5c |
| row 512, a copy that prints the guard on his way (trial) | - | RED (exit 1) | 394 | 4.5 | 0 | - | 6cde8006 |
| row 428: test_w_one_ledger_journey | - | PASS | 528 | 4.9 | 0 | - | 6cde8006 |
| row 932: test_border_walk_3 | - | PASS | 440 | 4.9 | 0 | - | 6cde8006 |
| row 308: test_db_riddle_reach | - | TIME LIMIT | 3602 | 3.7 | 0 | - | 6cde8006 |
| row 512, the copy that asks each guard why (trial 2) | - | RED (exit 1) | 369 | 4.5 | 0 | - | 6cde8006 |
| row 434: test_sk_reach_player | - | PASS | 328 | 4.3 | 0 | - | 6cde8006 |
| row 392: test_play_log | - | PASS | 223 | 4.2 | 0 | - | 6cde8006 |
| row 512, the copy that says whom the guards are after (trial 3) | - | RED (exit 1) | 352 | 4.7 | 0 | - | 6cde8006 |
| row 512, the same copy on fed5ee5c (trial 3) | - | PASS | 202 | 4.2 | 0 | - | fed5ee5c |
| row 458: test_sk_magic_foes_keys | - | PASS | 85 | 3.6 | 0 | - | 6cde8006 |
| row 470: test_sk_marks_rules | - | PASS | 61 | 3.0 | 0 | - | 6cde8006 |
| row 476: test_sk_magic_rain | - | PASS | 283 | 4.4 | 0 | - | 6cde8006 |
| row 482: test_sk_river_keys | - | RED (exit 1) | 65 | 3.1 | 0 | - | 6cde8006 |
| row 500: test_witness_rule | - | PASS | 61 | 3.0 | 0 | - | 6cde8006 |
| row 482: test_sk_river_keys, once more | - | RED (exit 1) | 74 | 3.1 | 0 | - | 6cde8006 |
| row 482: test_sk_river_keys on 86ae5988 | - | PASS | 71 | 3.0 | 0 | - | 86ae5988 |
| row 482: test_sk_river_keys on fed5ee5c | - | RED (exit 1) | 83 | 3.2 | 0 | - | fed5ee5c |
| row 560: test_war_worlds_same | - | PASS | 87 | 3.1 | 0 | - | 6cde8006 |
| row 974: test_db_first_room | - | PASS | 1612 | 4.3 | 0 | - | 6cde8006 |
| row 566: test_war_preset_old | - | RED (exit 1) | 741 | 4.8 | 1 | - | 6cde8006 |
| row 380: test_whistle_town | --fixed-fps 60 | PASS | 990 | 4.6 | 0 | - | 6cde8006 |
| row 566: test_war_preset_old, once more | - | RED (exit 1) | 610 | 5.0 | 1 | - | 6cde8006 |
| row 566: test_war_preset_old on 86ae5988 | - | RED (exit 1) | 611 | 4.8 | 1 | 1414 | 86ae5988 |
| row 356: test_creator_pregens | - | PASS | 46 | 3.0 | 0 | - | 6cde8006 |
| row 386: test_valley_saddle | - | PASS | 334 | 4.8 | 0 | - | 6cde8006 |
| row 398: test_told_spell_keys | - | PASS | 259 | 4.7 | 0 | - | 6cde8006 |
| row 572: test_road_routes | - | PASS | 3 | 0 | 0 | - | 6cde8006 |
| row 308: test_db_riddle_reach, again with a longer clock | - | PASS | 4645 | 3.7 | 0 | - | 6cde8006 |
| row 404: test_journey_card | - | PASS | 227 | 4.7 | 0 | - | 6cde8006 |
| row 638: test_town_niches | - | PASS | 157 | 3.1 | 0 | - | 6cde8006 |
| row 776: test_wayside_model | - | PASS | 3 | 0 | 0 | - | 6cde8006 |
| row 416: test_life_property | - | PASS | 264 | 4.4 | 0 | - | 6cde8006 |
| row 782: test_pages_ahead | - | PASS | 181 | 4.1 | 0 | - | 6cde8006 |
| row 608: test_collector_absent | - | PASS | 718 | 4.8 | 0 | - | 6cde8006 |
| row 548: test_war_stay | - | PASS | 566 | 4.5 | 0 | - | 6cde8006 |
| row 446: test_sk_magic_core | - | PASS | 493 | 5.0 | 0 | - | 6cde8006 |
| row 452: test_sk_schools_live | - | PASS | 338 | 5.2 | 0 | - | 6cde8006 |
| row 464: test_sk_magic_saves | - | PASS | 719 | 5.3 | 0 | - | 6cde8006 |
| row 494: test_life_law_country | - | PASS | 750 | 5.3 | 0 | - | 6cde8006 |
| row 506: test_we_horse_e2e | - | PASS | 215 | 4.4 | 0 | - | 6cde8006 |
| row 524: test_town_home_journey | - | PASS | 280 | 4.7 | 0 | - | 6cde8006 |
| row 530: test_sleep_frame | - | RED (exit 1) | 325 | 4.5 | 0 | - | 6cde8006 |
| row 578: test_trade_met | - | PASS | 226 | 4.8 | 0 | - | 6cde8006 |
| row 596: test_enlist_fell | - | PASS | 362 | 4.6 | 0 | - | 6cde8006 |
| row 554: test_war_brought | - | RED (exit 1) | 1029 | 5.0 | 0 | - | 6cde8006 |
| row 644: test_town_work_time | - | PASS | 230 | 4.4 | 0 | - | 6cde8006 |
| row 614: test_plot_warned | - | PASS | 806 | 4.8 | 0 | - | 6cde8006 |
| row 554: test_war_brought, once more | - | RED (exit 1) | 1037 | 4.9 | 0 | - | 6cde8006 |
| row 554: test_war_brought on 86ae5988 | - | RED (exit 1) | 1216 | 5.2 | 0 | 2828 | 86ae5988 |
| row 650: test_town_givers | - | PASS | 367 | 4.7 | 0 | - | 6cde8006 |
| row 662: test_valley_memory_journey | --fixed-fps 60 | RED (exit 1) | 527 | 4.7 | 0 | - | 6cde8006 |
| row 698: test_country_horse | - | PASS | 343 | 4.6 | 0 | - | 6cde8006 |
| row 326: test_creator_rules | - | PASS | 52 | 3.0 | 0 | - | 6cde8006 |
| row 668: test_wild_country_nests, a copy with both words of line 218 mended | - | PASS | 512 | 4.9 | 0 | - | 6cde8006 |
| row 344: test_valley_vitality | - | PASS | 60 | 3.0 | 0 | - | 6cde8006 |
| row 530: test_sleep_frame, once more | - | RED (exit 1) | 310 | 4.6 | 0 | - | 6cde8006 |
| row 530: test_sleep_frame on 86ae5988 | - | RED (exit 1) | 277 | 4.6 | 0 | 2828 | 86ae5988 |

row 32: test_bare_foes_aim, the failing lines:
```
  [FAIL] BF2 tp, spell, assist on: behind the wall he is neither picked up nor hurt (hp 990)
  [FAIL] BF3 tp, spell, assist on: behind the hero's back he is neither picked up nor hurt (hp 993)
  [FAIL] BF2 tp, spell, assist off: behind the wall he is neither picked up nor hurt (hp 993)
  [FAIL] BF3 tp, spell, assist off: behind the hero's back he is neither picked up nor hurt (hp 995)
  [FAIL] BF4 tp, spell, assist off: a dead Skeleton in the way does not catch his shot (hp 1000)
  [FAIL] BF2 fp, spell, assist on: behind the wall he is neither picked up nor hurt (hp 993)
  [FAIL] BF3 fp, spell, assist on: behind the hero's back he is neither picked up nor hurt (hp 993)
  [FAIL] BF1 fp, spell, assist off: one step before a wall he is hurt: { "1 m": false, "2 m": false, "4 m": false }
  [FAIL] BF4 fp, spell, assist off: a dead Skeleton in the way does not catch his shot (hp 1000)
SUMMARY: 24/33 PASS, 9 FAIL
```

row 44: test_data_packs, the failing lines:
```
FAIL [parity.no_packs.list.ai]
FAIL [parity.example.list.ai]
FAIL [parity.two_packs.list.ai]
FAIL [parity.broken_rows.list.ai]
FAIL [parity.broken_rows.doc.ai/combat_enemies.json]: lengths 11423 vs 11097
FAIL [parity.hostile_script.list.ai]
FAIL [parity.hostile_traversal.list.ai]
FAIL [parity.hostile_malformed.list.ai]
FAIL [parity.hostile_malformed.doc.ai/mounts.json]: lengths 15236 vs 14988
FAIL [parity.hostile_resource.list.ai]
FAIL [parity.wrong_manifest.list.ai]
FAIL [parity.bad_folder_name.list.ai]
FAIL [parity.other_theme.list.ai]
FAIL [parity.hostile_strings.list.ai]
FAIL [parity.hostile_strings.doc.ai/belorgard_places.json]: lengths 16199 vs 13086
FAIL [parity.hostile_strings.doc.ai/mounts.json]: lengths 15236 vs 14988
FAIL [parity.append_only.list.ai]
FAIL [parity.everything.list.ai]
FAIL [parity.everything.doc.ai/combat_enemies.json]: lengths 11423 vs 11097
FAIL [parity.everything.doc.ai/mounts.json]: lengths 15236 vs 14988
FAIL [parity.hostile_shape.list.ai]
FAIL [parity.hostile_shape.doc.ai/mounts.json]: lengths 15236 vs 14988
FAIL [parity.hostile_report.list.ai]
FAIL [parity.hostile_dupkeys.list.ai]
FAIL [parity.hostile_dupkeys.doc.ai/mounts.json]: lengths 15236 vs 14988
FAIL [parity.hostile_manifest.list.ai]
FAIL [parity.hostile_siblings.list.ai]
FAIL [parity.remove_then_add.list.ai]
FAIL [cache.no_pack_still_hits_the_shipped_files]: inn='' key='cbe60c2b'
```

row 92: test_news_has_words, the failing lines:
```
CHECK FAIL NW2 a caravan lost is told as one ["There\'s a line of wheel marks on Belorgard that goes off into the trees and doesn\'t come out. Mark my words, there\'s more to it.", "Someone says the wagons never came through at Belorgard. The men on the crag had them, everybody says so."]
```

row 56: test_pack_preset_off_e2e, the failing lines:
```
CHECK FAIL S7: A watchman calls after the last cart: "Lamps are lit. Whoever stays out now is out with them. No torch holds in this rain. A lantern will, and so will four walls." 
```

row 92: test_news_has_words, once more, the failing lines:
```
CHECK FAIL NW2 a caravan lost is told as one ["There\'s a line of wheel marks on Belorgard that goes off into the trees and doesn\'t come out. Mark my words, there\'s more to it.", "Someone says the wagons never came through at Belorgard. The men on the crag had them, everybody says so."]
```

row 92: test_news_has_words on 86ae5988, the failing lines:
```
CHECK FAIL NW2 a caravan lost is told as one ["There\'s a line of wheel marks on Belorgard that goes off into the trees and doesn\'t come out. Mark my words, there\'s more to it.", "Someone says the wagons never came through at Belorgard. The men on the crag had them, everybody says so."]
```

row 56: test_pack_preset_off_e2e, once more, the failing lines:
```
CHECK FAIL S7: A watchman calls after the last cart: "Lamps are lit. Whoever stays out now is out with them. No torch holds in this rain. A lantern will, and so will four walls." 
```

row 56: test_pack_preset_off_e2e on 86ae5988, the failing lines:
```
CHECK FAIL S7: A watchman calls after the last cart: "Lamps are lit. Whoever stays out now is out with them. No torch holds in this rain. A lantern will, and so will four walls." 
```

row 194: test_world_key_receivers_saddle, the failing lines:
```
  FAIL: KR3 every other action does something of its own; unseen, with a reason: lock_on_switch_right, dig_tool, call_horse, steal, companion_order (dig_tool)
WORLD_KEY_RECEIVERS_SUMMARY: passed=5 failed=1
```

row 632: test_town_own_card, the failing lines:
```
SCRIPT ERROR: Invalid call. Nonexistent function 'ensure_election_sim (via call)' in base 'RefCounted (Sess)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'ensure_election_sim (via call)' in base 'RefCounted (Sess)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'ensure_election_sim (via call)' in base 'RefCounted (Sess)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'ensure_election_sim (via call)' in base 'RefCounted (Sess)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'ensure_election_sim (via call)' in base 'RefCounted (Sess)'.
```

row 866: test_ws3_talk, the failing lines:
```
CHECK FAIL T3 the clerk's request hook names the work on the board and offers to take it Bad Blood at Draidor
CHECK FAIL T3 "I'll take it on" accepts it via accept_from_hook into the journal ["errand_guild_timber", ""]
```

row 212: test_pad_first_hour, the failing lines:
```
  FAIL [H09] X mounts -- 
  FAIL [H10] View + D-Pad ↑ opens the map -- atlas false page ''
```

row 212: test_pad_first_hour, once more, the failing lines:
```
  FAIL [H09] X mounts -- 
  FAIL [H10] View + D-Pad ↑ opens the map -- atlas false page ''
```

row 212: test_pad_first_hour on 86ae5988, the failing lines:
```
  FAIL [H09] X mounts -- 
```

row 212, a copy of test_pad_first_hour that waits till he is in the saddle (trial), the failing lines:
```
  FAIL [H09] X mounts -- 
  FAIL [H10] View + D-Pad ↑ opens the map -- atlas false page ''
```

row 212, a copy of test_pad_first_hour that waits till he is in the saddle (trial), the lines asked for:
```
  PASS [H09] the horse is the player's (Bramble, from the road's start)
  PASS [H09] steered by the sticks to Maud's rail, X opens the stable's card
  PASS [H09] the card offers 'saddle'
  PASS [H09] the d-pad reaches 'saddle'
  PASS [H09] RB + A calls the horse ('You whistle for Bramble.')
  FAIL [H09] X mounts -- 
  FAIL [H10] View + D-Pad ↑ opens the map -- atlas false page ''
  PASS [H10] B closes the map
  PASS [H10] a tap of View opens the satchel
  PASS [H10] B closes the satchel
  PASS [H10] View + D-Pad ↓ opens the journal
  PASS [H10] B closes the journal
```

row 176: test_pack_story_play, the failing lines:
```
FAIL M1 without the mod the game's eight lines (PR's halls is the eighth)  [["beams", "below", "count", "crown", "drum", "faith", "guilds", "halls", "past", "petition", "war", "wild"]]
FAIL M1 with it one more  [[["beams", "below", "count", "crown", "drum", "faith", "guilds", "halls", "last_dry_peat", "past", "petition", "war", "wild"], {  }]]
```

row 212, the copy with the angles printed (trial 2), the failing lines:
```
  FAIL [H09] X mounts -- 
  FAIL [H10] View + D-Pad ↑ opens the map -- atlas false page ''
```

row 212, the copy with the angles printed (trial 2), the lines asked for:
```
  PASS [H09] the horse is the player's (Bramble, from the road's start)
  PASS [H09] steered by the sticks to Maud's rail, X opens the stable's card
  PASS [H09] the card offers 'saddle'
  PASS [H09] the d-pad reaches 'saddle'
  PASS [H09] RB + A calls the horse ('You whistle for Bramble.')
GT4 0 hero (15.1639, 2.331468, 41.78798) horse (15.39721, 2.29664, 41.96465) (0.29 m, speed 0.00) rail 1.94 m; body to horse -19 deg, to rail -0; interact_forward to horse -19, to rail -0; cam_yaw -2.23 face_yaw 0.59; target { "kind": "card", "distance_m": 1.93803453445435 }
GT4 1 hero (15.1639, 2.331468, 41.78798) horse (15.39721, 2.29664, 41.96465) (0.29 m, speed 0.00) rail 1.94 m; body to horse -19 deg, to rail -0; interact_forward to horse -19, to rail -0; cam_yaw -2.23 face_yaw 0.59; target { "kind": "card", "distance_m": 1.93803453445435 }
  FAIL [H09] X mounts -- 
  FAIL [H10] View + D-Pad ↑ opens the map -- atlas false page ''
  PASS [H10] B closes the map
  PASS [H10] a tap of View opens the satchel
  PASS [H10] B closes the satchel
  PASS [H10] View + D-Pad ↓ opens the journal
  PASS [H10] B closes the journal
```

row 218: test_journey_continuity, the failing lines:
```
  [FAIL] [JC15] F7 back to the valley keeps the Chronicle hash -- 0xa38321b9b5a048 -> 0x7b55d857ac053b
SLICE_WS1_JOURNEY_SUMMARY: passed=17 failed=1 total=18
```

row 512: test_w_watch_comes, the failing lines:
```
  [FAIL] [WC4] the watch comes for him where he stands  -- 150 s, 116 game minutes
```

row 518: test_fix_defeat, the failing lines:
```
FAIL DW1 the pack downs him (standing still at the den)  [seq 1]
FIX DEFEAT: 13/14 passed (walks: keys 57, step 3)
```

row 512: test_w_watch_comes, once more, the failing lines:
```
  [FAIL] [WC4] the watch comes for him where he stands  -- 150 s, 116 game minutes
```

row 512, a copy that prints the guard on his way (trial), the failing lines:
```
  [FAIL] [WC4] the watch comes for him where he stands  -- 150 s, 110 game minutes
```

row 512, a copy that prints the guard on his way (trial), the lines asked for:
```
GT4 7 s goal { "key": <null>, "here": <null> } | guard at <null>, -1.0 m, mode <null> | card false hold <null> grace 0.0 in_a_fight false
GT4 21 s goal { "key": <null>, "here": <null> } | guard at <null>, -1.0 m, mode <null> | card false hold <null> grace 0.0 in_a_fight false
GT4 29 s goal { "key": <null>, "here": <null> } | guard at <null>, -1.0 m, mode <null> | card false hold <null> grace 0.0 in_a_fight false
GT4 37 s goal { "key": <null>, "here": <null> } | guard at <null>, -1.0 m, mode <null> | card false hold <null> grace 0.0 in_a_fight false
GT4 48 s goal { "key": <null>, "here": <null> } | guard at <null>, -1.0 m, mode <null> | card false hold <null> grace 0.0 in_a_fight false
GT4 55 s goal { "key": <null>, "here": <null> } | guard at <null>, -1.0 m, mode <null> | card false hold <null> grace 0.0 in_a_fight false
GT4 61 s goal { "key": <null>, "here": <null> } | guard at <null>, -1.0 m, mode <null> | card false hold <null> grace 0.0 in_a_fight false
GT4 71 s goal { "key": <null>, "here": <null> } | guard at <null>, -1.0 m, mode <null> | card false hold <null> grace 0.0 in_a_fight false
GT4 81 s goal { "key": <null>, "here": <null> } | guard at <null>, -1.0 m, mode <null> | card false hold <null> grace 0.0 in_a_fight false
GT4 89 s goal { "key": <null>, "here": <null> } | guard at <null>, -1.0 m, mode <null> | card false hold <null> grace 0.0 in_a_fight false
GT4 100 s goal { "key": <null>, "here": <null> } | guard at <null>, -1.0 m, mode <null> | card false hold <null> grace 0.0 in_a_fight false
GT4 112 s goal { "key": <null>, "here": <null> } | guard at <null>, -1.0 m, mode <null> | card false hold <null> grace 0.0 in_a_fight false
GT4 126 s goal { "key": <null>, "here": <null> } | guard at <null>, -1.0 m, mode <null> | card false hold <null> grace 0.0 in_a_fight false
GT4 144 s goal { "key": <null>, "here": <null> } | guard at <null>, -1.0 m, mode <null> | card false hold <null> grace 0.0 in_a_fight false
  [FAIL] [WC4] the watch comes for him where he stands  -- 150 s, 110 game minutes
```

row 308: test_db_riddle_reach, the failing lines:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

```

row 512, the copy that asks each guard why (trial 2), the failing lines:
```
  [FAIL] [WC4] the watch comes for him where he stands  -- 150 s, 109 game minutes
```

row 512, the copy that asks each guard why (trial 2), the lines asked for:
```
GT4W torwald_reed knows { "conf": 220, "from": 72057594037927941 } | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W garren_pike knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W lyra_fenwick knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W night_watch knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4H hue {  } called false charges 1 outlaw flags 57
GT4W torwald_reed knows { "conf": 220, "from": 72057594037927941 } | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W garren_pike knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W lyra_fenwick knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W night_watch knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4H hue {  } called false charges 1 outlaw flags 57
GT4W torwald_reed knows { "conf": 220, "from": 72057594037927941 } | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W garren_pike knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W lyra_fenwick knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W night_watch knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4H hue {  } called false charges 1 outlaw flags 57
GT4W torwald_reed knows { "conf": 220, "from": 72057594037927941 } | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W garren_pike knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W lyra_fenwick knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W night_watch knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4H hue {  } called false charges 1 outlaw flags 57
GT4W torwald_reed knows { "conf": 220, "from": 72057594037927941 } | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W garren_pike knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W lyra_fenwick knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W night_watch knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4H hue {  } called false charges 1 outlaw flags 57
GT4W torwald_reed knows { "conf": 220, "from": 72057594037927941 } | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W garren_pike knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W lyra_fenwick knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W night_watch knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4H hue {  } called false charges 1 outlaw flags 57
GT4W torwald_reed knows { "conf": 220, "from": 72057594037927941 } | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W garren_pike knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W lyra_fenwick knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W night_watch knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4H hue {  } called false charges 1 outlaw flags 57
GT4W torwald_reed knows { "conf": 220, "from": 72057594037927941 } | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W garren_pike knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W lyra_fenwick knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W night_watch knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4H hue {  } called false charges 1 outlaw flags 57
GT4W torwald_reed knows { "conf": 220, "from": 72057594037927941 } | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W garren_pike knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W lyra_fenwick knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W night_watch knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4H hue {  } called false charges 1 outlaw flags 57
GT4W torwald_reed knows { "conf": 220, "from": 72057594037927941 } | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W garren_pike knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W lyra_fenwick knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W night_watch knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4H hue {  } called false charges 1 outlaw flags 57
GT4W torwald_reed knows { "conf": 220, "from": 72057594037927941 } | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W garren_pike knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W lyra_fenwick knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W night_watch knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4H hue {  } called false charges 1 outlaw flags 57
GT4W torwald_reed knows { "conf": 220, "from": 72057594037927941 } | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W garren_pike knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W lyra_fenwick knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4W night_watch knows nothing | crime true quiet false handled false holder 0 goal { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } npc_active true intent {  }
GT4H hue {  } called false charges 1 outlaw flags 57
  [FAIL] [WC4] the watch comes for him where he stands  -- 150 s, 109 game minutes
```

row 512, the copy that says whom the guards are after (trial 3), the failing lines:
```
  [FAIL] [WC4] the watch comes for him where he stands  -- 150 s, 115 game minutes
```

row 512, the copy that says whom the guards are after (trial 3), the lines asked for:
```
GT4S at the theft: goals { 72057594037927947: { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 }, 72057594037927948: { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 }, 72057594037927949: { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 }, 72057594037927960: { "goal": &"arrest", "target": 72057594037927955, "cause": 648518346341351426, "since": 1039920 } }
GT4G torwald_reed after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G garren_pike after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G lyra_fenwick after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G night_watch after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4T tick 1040400, he is person 72057594037927959
GT4G torwald_reed after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G garren_pike after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G lyra_fenwick after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G night_watch after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4T tick 1040400, he is person 72057594037927959
GT4G torwald_reed after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G garren_pike after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G lyra_fenwick after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G night_watch after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4T tick 1040400, he is person 72057594037927959
GT4G torwald_reed after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G garren_pike after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G lyra_fenwick after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G night_watch after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4T tick 1040400, he is person 72057594037927959
GT4G torwald_reed after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G garren_pike after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G lyra_fenwick after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G night_watch after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4T tick 1040400, he is person 72057594037927959
GT4G torwald_reed after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G garren_pike after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G lyra_fenwick after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G night_watch after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4T tick 1040400, he is person 72057594037927959
GT4G torwald_reed after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G garren_pike after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G lyra_fenwick after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G night_watch after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4T tick 1040400, he is person 72057594037927959
GT4G torwald_reed after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G garren_pike after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G lyra_fenwick after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G night_watch after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4T tick 1040400, he is person 72057594037927959
GT4G torwald_reed after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G garren_pike after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G lyra_fenwick after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G night_watch after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4T tick 1040400, he is person 72057594037927959
GT4G torwald_reed after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G garren_pike after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G lyra_fenwick after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G night_watch after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4T tick 1040400, he is person 72057594037927959
GT4G torwald_reed after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G garren_pike after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G lyra_fenwick after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G night_watch after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4T tick 1040460, he is person 72057594037927959
GT4G torwald_reed after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G garren_pike after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G lyra_fenwick after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G night_watch after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4T tick 1040460, he is person 72057594037927959
GT4G torwald_reed after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G garren_pike after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G lyra_fenwick after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G night_watch after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4T tick 1040460, he is person 72057594037927959
GT4G torwald_reed after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G garren_pike after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G lyra_fenwick after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G night_watch after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4T tick 1040460, he is person 72057594037927959
GT4G torwald_reed after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G garren_pike after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G lyra_fenwick after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G night_watch after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4T tick 1040460, he is person 72057594037927959
GT4G torwald_reed after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G garren_pike after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G lyra_fenwick after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G night_watch after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4T tick 1040460, he is person 72057594037927959
GT4G torwald_reed after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G garren_pike after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G lyra_fenwick after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4G night_watch after Brannoc Ashby (key brannoc, player false, flags 19) for event { "id": 648518346341351426, "tick": 1037640, "kind": 47, "subkind": 13, "place": 792633534417207297, "actors": [[72057594037927955, 0], [72057594037927958, 1]], "causes": [0, 0], "magnitude": 19660, "base_importance": 19660, "payload": [0, 0], "flags": 13, "origin": 0, "deed_kind": 4 }
GT4T tick 1040460, he is person 72057594037927959
  [FAIL] [WC4] the watch comes for him where he stands  -- 150 s, 115 game minutes
```

row 512, the same copy on fed5ee5c (trial 3), the lines asked for:
```
GT4S at the theft: goals {  }
GT4G torwald_reed after the stranger (key , player true, flags 57) for event { "id": 648518346341351428, "tick": 1040280, "kind": 47, "subkind": 13, "place": 792633534417207298, "actors": [[72057594037927955, 0], [72057594037927941, 1]], "causes": [0, 0], "magnitude": 39322, "base_importance": 39322, "payload": [8, 0], "flags": 30, "origin": 1, "deed_kind": 4 }
GT4T tick 1040400, he is person 72057594037927955
  [PASS] [WC4] the watch comes for him where he stands  -- 13 s, 9 game minutes
```

row 482: test_sk_river_keys, the failing lines:
```
FAIL RK9 one on his way home swims it  [at -8.2, lowest 0.00 (the bed is at -2.6)]
```

row 482: test_sk_river_keys, once more, the failing lines:
```
FAIL RK9 one on his way home swims it  [at -8.2, lowest 0.00 (the bed is at -2.6)]
```

row 482: test_sk_river_keys on fed5ee5c, the failing lines:
```
FAIL RK9 one on his way home swims it  [at -8.2, lowest 0.00 (the bed is at -2.6)]
```

row 566: test_war_preset_old, the failing lines:
```
FAIL [OLD] the crown's card said it is at war  (A Beset Crown / The Duchy of Loreric, under Odo of Caelarstead / One town, 1,166 people, 1,154 in the treasury. / One neighbour outweighs you: the Kingdom of Caelowick can call out 290 men to your 116. If war comes, be ready to pay for peace: you have no land to give.)
FAIL [OLD] ENVOY: their envoy walks up to the ruler, and the interact key opens the terms  (prompt '', set out 0 m off, alone true, opened by itself false, card '', state '', pending [])
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array')
```

row 566: test_war_preset_old, once more, the failing lines:
```
FAIL [OLD] the crown's card said it is at war  (A Beset Crown / The Duchy of Loreric, under Odo of Caelarstead / One town, 1,166 people, 1,154 in the treasury. / One neighbour outweighs you: the Kingdom of Caelowick can call out 290 men to your 116. If war comes, be ready to pay for peace: you have no land to give.)
FAIL [OLD] ENVOY: their envoy walks up to the ruler, and the interact key opens the terms  (prompt '', set out 0 m off, alone true, opened by itself false, card '', state '', pending [])
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array')
```

row 566: test_war_preset_old on 86ae5988, the failing lines:
```
FAIL [OLD] the crown's card said it is at war  (A Beset Crown / The Duchy of Loreric, under Odo of Caelarstead / One town, 1,166 people, 1,154 in the treasury. / One neighbour outweighs you: the Kingdom of Caelowick can call out 290 men to your 116. If war comes, be ready to pay for peace: you have no land to give.)
FAIL [OLD] ENVOY: their envoy walks up to the ruler, and the interact key opens the terms  (prompt '', set out 0 m off, alone true, opened by itself false, card '', state '', pending [])
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array')
```

row 530: test_sleep_frame, the failing lines:
```
FAIL SF3 no frame of the sleep, the wake, its save or the wait over 100 ms  [sleep 117 ms, wait 201 ms]
SLEEP FRAME: 14/15 passed
```

row 554: test_war_brought, the failing lines:
```
FAIL [LATE] a herald nobody hears for three hours: his card opens by itself, and nothing is lost  (after 6 h, card '', ["brought here at (-21.13869, 3.0, -16.45709)"])
```

row 554: test_war_brought, once more, the failing lines:
```
FAIL [LATE] a herald nobody hears for three hours: his card opens by itself, and nothing is lost  (after 6 h, card '', ["brought leaving at (-26.39338, 3.0, -10.88164)"])
```

row 554: test_war_brought on 86ae5988, the failing lines:
```
FAIL [LATE] a herald nobody hears for three hours: his card opens by itself, and nothing is lost  (after 6 h, card '', ["brought leaving at (-21.26868, 3.0, -16.29388)"])
```

row 662: test_valley_memory_journey, the failing lines:
```
FAIL MJ3 the book opens at the leaf where the same event stands under its year  [The Chronicle of Pellaemund / The Empire of Osuric · 17 Ciderfall, Year 5 · 1,277 souls / The treasury holds 30,790 · taxes at 2 in the hundred · no host in the field · at peace /  / Written by Yvain of Halilwyn, scholar of Pellaemund: hard, and proud of it. Holds with the Empire of Osuric. / 25 Leafshed, Year 2 / The missing caravan at Pellaemund came to nothing. May all our troubles learn from it. / Because of this: Leafshed, Year 2 — A missing caravan reaches Pellaemund / 25 Leafshed, Year 2 / A missing caravan
VALLEY MEMORY JOURNEY: 10/11 passed
```

row 530: test_sleep_frame, once more, the failing lines:
```
FAIL SF1 sleeps and a wait behind the card leave the world the single call leaves  [3: { "hash": "0x467ae27a7a4bd623", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 } WANT { "hash": "0xa4780baddcf317ef", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 }]
FAIL SF1b and the same save, section by section  [3:PLYR/0/spell_craft]
SLEEP FRAME: 13/15 passed
```

row 530: test_sleep_frame on 86ae5988, the failing lines:
```
FAIL SF1 sleeps and a wait behind the card leave the world the single call leaves  [3: { "hash": "0xa4780baddcf317ef", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 } WANT { "hash": "0x467ae27a7a4bd623", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 }]
FAIL SF3 no frame of the sleep, the wake, its save or the wait over 100 ms  [sleep 94 ms, wait 135 ms]
SLEEP FRAME: 13/15 passed
```
