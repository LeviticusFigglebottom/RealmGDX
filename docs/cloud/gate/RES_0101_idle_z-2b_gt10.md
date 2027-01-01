# Result 0101_idle_z-2b_gt10 (part, 22 to come, by GT10)
- branch: claude/cloud-z-p4-2b @ c8fdc7b2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **27 suites green, 0 red at the first run, 22 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 13

Not asked for: the queue is empty, and STATUS_Z (section 5) says that 2b's tip has had few suites. These are the suites of its section 2, step 3, on the tip as it stands, without the arrows, then those last run before DB, the sword and PERF came in. db_after_reach, practice_arms and first_evening_keys are Z's own on this tip and are not run again.
**Taken by GT10, 15:57 UTC: test_every_script_loads, test_reach_evening, test_talk_menu, test_leaving_early, test_first_page, test_launcher, test_item_loop, test_worn_tools, test_arms_worn, test_hand_grip, test_spear_stands, test_viewmodel_coverage, test_weapon_fit, test_yard_lessons_near, test_prop_solids.** What is not named here is free.
**Taken by GT10, 15:57 UTC: test_one_truth, test_talk_stays, test_first_evening_hall, test_orientation_line, test_errands_walked, test_talk_scenes, test_place_word, test_first_evening, test_journey_experiences, test_your_place, test_takeover_anyone, test_take_over_anyone, test_config_menu_offer.** What is not named here is free.
**Taken by GT10, 16:45 UTC: probe_reach -- --seed=11 --place=town, probe_reach -- --seed=23 --place=town, probe_reach -- --seed=42 --place=town, probe_reach -- --seed=77 --place=town, probe_reach -- --seed=4242 --place=town.** What is not named here is free.
**Taken by GT10, 16:45 UTC: test_evening_by_mouse, test_bed_at_the_bar, test_compass_goal, test_orientation_live, test_followups, test_z_first_hour, test_sk_house_burns, test_db_bosses_e2e, test_foe_ford, test_trade_window, test_stall_window, test_map_country, test_mouse_business, test_n_evening_e2e, test_killing_in_the_hall, test_town_services_gate.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | c8fdc7b2 | pass | 148 | 3.7 | 0 |
| test_reach_evening | c8fdc7b2 | pass | 534 | 6.0 | 0 |
| test_talk_menu | c8fdc7b2 | pass | 528 | 6.4 | 0 |
| test_first_page | c8fdc7b2 | pass | 158 | 3.9 | 0 |
| test_launcher [--fixed-fps 60] | c8fdc7b2 | pass | 233 | 7.4 | 0 |
| test_item_loop | c8fdc7b2 | pass | 50 | 3.7 | 0 |
| test_worn_tools | c8fdc7b2 | pass | 56 | 3.7 | 0 |
| test_arms_worn [--fixed-fps 60] | c8fdc7b2 | pass | 52 | 3.7 | 0 |
| test_hand_grip [--fixed-fps 60] | c8fdc7b2 | pass | 68 | 3.8 | 0 |
| test_spear_stands [--fixed-fps 60] | c8fdc7b2 | pass | 48 | 3.7 | 0 |
| test_viewmodel_coverage | c8fdc7b2 | pass | 56 | 3.7 | 0 |
| test_weapon_fit [--fixed-fps 60] | c8fdc7b2 | pass | 62 | 3.8 | 0 |
| test_yard_lessons_near [--fixed-fps 60] | c8fdc7b2 | pass | 319 | 5.0 | 0 |
| test_prop_solids | c8fdc7b2 | pass | 50 | 3.7 | 0 |
| test_one_truth | c8fdc7b2 | pass | 213 | 4.9 | 0 |
| test_talk_stays | c8fdc7b2 | pass | 383 | 6.1 | 0 |
| test_first_evening_hall | c8fdc7b2 | pass | 436 | 5.7 | 0 |
| test_orientation_line | c8fdc7b2 | pass | 54 | 3.4 | 0 |
| test_errands_walked | c8fdc7b2 | pass | 472 | 5.5 | 0 |
| test_talk_scenes | c8fdc7b2 | pass | 211 | 6.9 | 0 |
| test_place_word | c8fdc7b2 | pass | 52 | 3.7 | 0 |
| test_first_evening | c8fdc7b2 | pass | 261 | 5.5 | 0 |
| test_journey_experiences | c8fdc7b2 | pass | 221 | 5.4 | 0 |
| test_your_place | c8fdc7b2 | pass | 291 | 5.6 | 0 |
| test_takeover_anyone | c8fdc7b2 | pass | 72 | 3.7 | 0 |
| test_take_over_anyone | c8fdc7b2 | pass | 317 | 5.4 | 0 |
| test_config_menu_offer | c8fdc7b2 | pass | 70 | 3.7 | 0 |

