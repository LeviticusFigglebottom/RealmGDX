# Result 1229_222413_lead-core_gt14 (part, 1 to come, 04:41 UTC, by GT14)
- branch: claude/cloud-z-r29 @ 6cde80064; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **74 pass, 8 not**; SCRIPT ERROR lines: 0; suites with orphan or leak lines: 24

**Taken by GT14, still to come:** test_place_worth. What is not named is free.
Running now: test_place_worth

- Helps GT7 (part 5 of 6, rows 5, 11, 17 and so on) from the end upwards, as the lead asks in INBOX_GT14, 00:50 UTC. Reds stand here the moment they are known.
- **NEW, for UI (and dungeons): `test_db_barrow_traps_e2e` TE2, 16 of 17.** Red twice on 6cde80064, green on the owner's build 86ae59887d. **The trap works** (the web tears, one spider comes down, he keeps his 100 health); **the words "The stone tears the web. What was waiting drops on it, finds nobody, and lies dazed." do not come.** Shown by a copy of the test that goes on for ten seconds and prints the list: the line stands THIRD in `ValleyHUD._toasts_waiting`, behind "A stone the size of a fist ..." and "Journey saved.", and has not been said 630 frames (10.5 s) after the throw. By then the spider has woken, spat its silk and brought him to 42 health, and the word of that waits behind it. By reading: `show_toast` (valley_hud.gd) puts every new line at the END of the waiting ones while `in_the_thick()`, so old news is told before what happens now. A player is told of his trap after the fight, or not at all: a wait longer than the test's 80 frames would hide that, not cure it. Same family as the dropped newest line GT9 found (`_toast_waits` cuts at four). Idea, not tried: in the thick, what has just happened goes before what waited.
- `test_dg_alive_walls_e2e` HITCH, **a time**: 8.7 ms of 8 with one game beside it, **green alone**.
- `test_ws9_census_valley`, four budgets over: **OLD**. The owner's build 86ae59887d is red in the same four rows and a little higher (start view 126, worst heading 144, geometry 74, surfaces 75; here 118, 136, 72, 73). That the two estimates are near twice those of batch 7 (66, 81) is a false count GT9 has explained (RES_1225_192412_z-b10-last-core_gt9): `scene_census.gd` also counts the key light of the pack's doll, which lights nothing of the valley.
- `test_orientation_live` OQ11 alone (18 of 19, `rode` false): **OLD and the test's**, same row and shape on 86ae5988 and fed5ee5c; he must look at the mare (GT3). It is **green on the ui round, 160fd36d90** (GT13, RES_1230_005942_ui-final2), so it goes when that joins. The bed at the Flagon's door that GT7 feared for this suite fells no row here. Not repeated.
- GT7's part (5) being through, GT14 goes on with **GT4's part 2 from row 1088 upwards**: the rows are named in the line "Taken by GT14" above.
- `test_dg_earth_e2e` HITCH, **a time**: finished ground is put in place in 8.5 ms where 8 are allowed, with one game beside it; everything else green. It swings with the box: red on 7ee51b28, green on 160fd36d today. Alone once more: see its row.
- `test_dg_earth_e2e`: the repeat alone is green (its red was a time beside another game).
- `test_pleas_chronicle` PC1, PC3 ("debt"): **OLD, the world's dice**: in 700 days of this world nobody opens a debt plea, so there is none to end; the four other kinds are green. The same two rows on batch 9 and on 274d7ccf (GT5, 25 December). Not repeated.

| suite | commit | verdict | exit | seconds | peak MB | SCRIPT ERROR | leak lines | beside at start |
|---|---|---|---|---|---|---|---|---|
| test_dg_country_e2e | 6cde8006 | pass | 0 | 206 | 5117 | 0 | 1 | 1 |
| test_dg_ways_places_e2e | 6cde8006 | pass | 0 | 206 | 4927 | 0 | 0 | 1 |
| test_n_hands_e2e | 6cde8006 | pass | 0 | 210 | 4807 | 0 | 1 | 1 |
| test_n_share_unit | 6cde8006 | pass | 0 | 62 | 3055 | 0 | 0 | 0 |
| test_n_evening | 6cde8006 | pass | 0 | 180 | 3685 | 0 | 0 | 1 |
| test_n_waking_e2e | 6cde8006 | pass | 0 | 280 | 4719 | 0 | 0 | 1 |
| test_n_wading_e2e | 6cde8006 | pass | 0 | 158 | 4431 | 0 | 0 | 1 |
| test_n_cards_e2e | 6cde8006 | pass | 0 | 146 | 4325 | 0 | 0 | 1 |
| test_n_fix_barrel_dog | 6cde8006 | pass | 0 | 172 | 4416 | 0 | 0 | 1 |
| test_n_family_unit | 6cde8006 | pass | 0 | 118 | 4268 | 0 | 1 | 1 |
| test_take_seat_e2e | 6cde8006 | pass | 0 | 182 | 4785 | 0 | 1 | 1 |
| test_swim_pose | 6cde8006 | pass | 0 | 182 | 3286 | 0 | 0 | 1 |
| test_road_breaks | 6cde8006 | pass | 0 | 46 | 3190 | 0 | 0 | 1 |
| test_dg_two_slots_e2e | 6cde8006 | pass | 0 | 186 | 5239 | 0 | 1 | 1 |
| test_n_home_e2e | 6cde8006 | pass | 0 | 214 | 5469 | 0 | 0 | 1 |
| test_n_hunt_e2e | 6cde8006 | pass | 0 | 184 | 4792 | 0 | 1 | 1 |
| test_n_land_unit | 6cde8006 | pass | 0 | 44 | 3096 | 0 | 0 | 1 |
| test_db_loot_roller | 6cde8006 | pass | 0 | 44 | 3205 | 0 | 0 | 1 |
| test_db_barrow_king | 6cde8006 | pass | 0 | 140 | 3665 | 0 | 0 | 1 |
| test_db_low_foes | 6cde8006 | pass | 0 | 56 | 3108 | 0 | 0 | 1 |
| test_s_site_dungeon_reach | 6cde8006 | pass | 0 | 286 | 6121 | 0 | 1 | 1 |
| test_town_duties | 6cde8006 | pass | 0 | 102 | 3197 | 0 | 0 | 1 |
| test_balance_telemetry | 6cde8006 | pass | 0 | 2 | 0 | 0 | 0 | 1 |
| test_chronicle_sites_and_poi_events | 6cde8006 | pass | 0 | 2 | 0 | 0 | 0 | 1 |
| test_db_bots | 6cde8006 | pass | 0 | 1276 | 4230 | 0 | 0 | 1 |
| test_no_unseen_wall | 6cde8006 | pass | 0 | 626 | 4639 | 0 | 0 | 1 |
| test_review_spells_rebuild | 6cde8006 | pass | 0 | 118 | 4357 | 0 | 1 | 1 |
| test_vault_hero | 6cde8006 | pass | 0 | 64 | 5233 | 0 | 0 | 1 |
| test_vault_journey | 6cde8006 | pass | 0 | 314 | 5494 | 0 | 0 | 1 |
| test_walk_round_live | 6cde8006 | pass | 0 | 184 | 4474 | 0 | 1 | 1 |
| test_ws9_census_valley | 6cde8006 | **red** | 1 | 134 | 4296 | 0 | 0 | 1 |
| test_w_crafts_two_live | 6cde8006 | pass | 0 | 314 | 4777 | 0 | 0 | 1 |
| test_ws9_census_valley (owner's build) | 86ae5988 | **red** | 1 | 118 | 4405 | 0 | 1 | 1 |
| test_orientation_live | 6cde8006 | **red** | 1 | 280 | 5642 | 0 | 1 | 1 |
| test_ws3_arrest_in_talk | 6cde8006 | pass | 0 | 132 | 4473 | 0 | 0 | 1 |
| test_z_leftovers | 6cde8006 | pass | 0 | 140 | 4392 | 0 | 0 | 1 |
| test_flagon_night_counts | 6cde8006 | pass | 0 | 302 | 4749 | 0 | 0 | 1 |
| test_map_truth | 6cde8006 | pass | 0 | 286 | 4686 | 0 | 0 | 1 |
| test_chroniclers_play | 6cde8006 | pass | 0 | 298 | 4929 | 0 | 0 | 1 |
| test_settled_line_valley | 6cde8006 | pass | 0 | 134 | 4345 | 0 | 0 | 1 |
| test_keys_owner_valley | 6cde8006 | pass | 0 | 136 | 4317 | 0 | 0 | 1 |
| test_keys_random_walk | 6cde8006 | pass | 0 | 228 | 5568 | 0 | 0 | 1 |
| test_dg_ways_ground_e2e | 6cde8006 | pass | 0 | 346 | 4939 | 0 | 0 | 1 |
| test_n_orders_e2e | 6cde8006 | pass | 0 | 204 | 4845 | 0 | 0 | 1 |
| test_n_month_e2e | 6cde8006 | pass | 0 | 444 | 5067 | 0 | 1 | 1 |
| test_n_horse_e2e | 6cde8006 | pass | 0 | 268 | 5225 | 0 | 0 | 1 |
| test_n_healer_e2e | 6cde8006 | pass | 0 | 126 | 4308 | 0 | 0 | 1 |
| test_n_band_e2e | 6cde8006 | pass | 0 | 354 | 4601 | 0 | 0 | 1 |
| test_n_tavern_e2e | 6cde8006 | pass | 0 | 228 | 4770 | 0 | 0 | 1 |
| test_dg_perils_dead_e2e | 6cde8006 | pass | 0 | 356 | 5805 | 0 | 1 | 1 |
| test_dg_alive_walls_e2e | 6cde8006 | **red** | 1 | 208 | 5165 | 0 | 1 | 1 |
| test_n_needs_e2e | 6cde8006 | pass | 0 | 222 | 4736 | 0 | 0 | 1 |
| test_dg_bot_e2e | 6cde8006 | pass | 0 | 318 | 5859 | 0 | 1 | 1 |
| test_db_barrow_traps_e2e | 6cde8006 | **red** | 1 | 242 | 4737 | 0 | 0 | 1 |
| test_dg_earth_e2e | 6cde8006 | **red** | 1 | 338 | 5331 | 0 | 0 | 1 |
| test_delve_e2e | 6cde8006 | pass | 0 | 274 | 5993 | 0 | 1 | 1 |
| test_db_posts_e2e | 6cde8006 | pass | 0 | 252 | 4908 | 0 | 1 | 1 |
| test_vault_fire | 6cde8006 | pass | 0 | 64 | 4560 | 0 | 0 | 1 |
| test_w_mend_live | 6cde8006 | pass | 0 | 206 | 4593 | 0 | 0 | 1 |
| test_w_ledger_herbs | 6cde8006 | pass | 0 | 228 | 4631 | 0 | 0 | 1 |
| test_main_thread_priority | 6cde8006 | pass | 0 | 2 | 0 | 0 | 0 | 1 |
| test_w_craft_live | 6cde8006 | pass | 0 | 208 | 4726 | 0 | 0 | 1 |
| test_db_barrow_traps_e2e (owner's build) | 86ae5988 | pass | 0 | 222 | 4582 | 0 | 1 | 1 |
| test_dg_alive_walls_e2e (again, alone) | 6cde8006 | pass | 0 | 196 | 5149 | 0 | 1 | 0 |
| test_db_barrow_traps_e2e (again, alone) | 6cde8006 | **red** | 1 | 202 | 4891 | 0 | 0 | 0 |
| test_dg_earth_e2e (again, alone) | 6cde8006 | pass | 0 | 312 | 5191 | 0 | 0 | 0 |
| test_z_one_teacher | 6cde8006 | pass | 0 | 136 | 5617 | 0 | 0 | 0 |
| test_z_e_rule | 6cde8006 | pass | 0 | 318 | 4666 | 0 | 0 | 1 |
| test_keys_photo | 6cde8006 | pass | 0 | 128 | 5303 | 0 | 0 | 1 |
| test_rumours_journey | 6cde8006 | pass | 0 | 484 | 4806 | 0 | 1 | 1 |
| test_keys_come_back_valley | 6cde8006 | pass | 0 | 150 | 4453 | 0 | 0 | 1 |
| test_keys_come_back_pairs_3 | 6cde8006 | pass | 0 | 160 | 5483 | 0 | 0 | 1 |
| test_dead_teachers | 6cde8006 | pass | 0 | 116 | 4379 | 0 | 0 | 1 |
| test_keys_random_walk_4 | 6cde8006 | pass | 0 | 640 | 5746 | 0 | 0 | 1 |
| test_story_play_crown | 6cde8006 | pass | 0 | 510 | 6342 | 0 | 0 | 1 |
| test_story_play_war_2 | 6cde8006 | pass | 0 | 592 | 6242 | 0 | 1 | 1 |
| test_valley_matters_2 | 6cde8006 | pass | 0 | 186 | 4446 | 0 | 0 | 1 |
| test_stories_journey | 6cde8006 | pass | 0 | 268 | 4627 | 0 | 1 | 1 |
| test_errands_walked | 6cde8006 | pass | 0 | 304 | 4810 | 0 | 0 | 1 |
| test_pleas_chronicle | 6cde8006 | **red** | 2 | 362 | 4793 | 0 | 1 | 1 |
| test_villains_journey | 6cde8006 | pass | 0 | 310 | 4939 | 0 | 0 | 1 |
| test_wild_scenic_reach | 6cde8006 | pass | 0 | 296 | 4943 | 0 | 1 | 1 |

test_ws9_census_valley  (6cde8006):
```
[FAIL][estimate_start_view] estimate_start_view = 118 (budget 35)
[FAIL][estimate_start_view] estimate_start_view = 118 (budget 35)
[FAIL][estimate_worst_heading] estimate_worst_heading = 136 (budget 48)
[FAIL][estimate_worst_heading] estimate_worst_heading = 136 (budget 48)
[FAIL][geometry] geometry = 72 (budget 49)
[FAIL][geometry] geometry = 72 (budget 49)
[FAIL][mesh_surfaces] mesh_surfaces = 73 (budget 50)
[FAIL][mesh_surfaces] mesh_surfaces = 73 (budget 50)
```

test_ws9_census_valley owner's build (86ae5988):
```
[FAIL][estimate_start_view] estimate_start_view = 126 (budget 35)
[FAIL][estimate_start_view] estimate_start_view = 126 (budget 35)
[FAIL][estimate_worst_heading] estimate_worst_heading = 144 (budget 48)
[FAIL][estimate_worst_heading] estimate_worst_heading = 144 (budget 48)
[FAIL][geometry] geometry = 74 (budget 49)
[FAIL][geometry] geometry = 74 (budget 49)
[FAIL][mesh_surfaces] mesh_surfaces = 75 (budget 50)
[FAIL][mesh_surfaces] mesh_surfaces = 75 (budget 50)
```

test_orientation_live  (6cde8006):
```
[FAIL] [OQ11] saddled, Bramble to the archway of the Hollowbone Barrow: the line ends; every step closed in the journal and pinned; 75 cp and three gifts -- [true, true, false, 97.9575729370117, "active", 50, ["orient.flagon_token", "orient.yard_whetstone"]]
```

test_dg_alive_walls_e2e  (6cde8006):
```
[FAIL] HITCH :: a piece set costs the walkers' register under 1.5 ms, the first way through a hamlet of 25 houses under 25 ms, every later one under 8 (holds false, with the fault false) -- 642 us the longest piece of 300, 12290 us the first way (grid 3811 us), 8731 us the longest of 20 more, 2 us for a walk elsewhere
```

test_db_barrow_traps_e2e  (6cde8006):
```
[FAIL] TE2 the stone he throws tears the web and brings a spider down on it; he is unhurt -- 1 of 2 hang, 100 health
SUMMARY: 16/17 PASS, 1 FAIL
```

test_dg_earth_e2e  (6cde8006):
```
[FAIL] HITCH :: finished ground is put in place within 8 ms -- 8528 us, a job begun in 5726 us
```

test_db_barrow_traps_e2e again, alone (6cde8006):
```
[FAIL] TE2 the stone he throws tears the web and brings a spider down on it; he is unhurt -- 1 of 2 hang, 100 health
SUMMARY: 16/17 PASS, 1 FAIL
```

test_pleas_chronicle  (6cde8006):
```
FAIL PC1 debt: never opened here --
FAIL PC3 ["debt"]: a week later --
```
