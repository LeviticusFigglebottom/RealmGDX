# Result 1229_222413_lead-core_gt14 (part, 9 to come, 02:42 UTC, by GT14)
- branch: claude/cloud-z-r29 @ 6cde80064; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **31 pass, 2 not**; SCRIPT ERROR lines: 0; suites with orphan or leak lines: 10

**Taken by GT14, still to come:** test_orientation_live, test_flagon_night_counts, test_ws3_arrest_in_talk, test_z_leftovers, test_map_truth, test_chroniclers_play, test_settled_line_valley, test_keys_owner_valley, test_keys_random_walk. What is not named is free.
Running now: test_orientation_live, test_flagon_night_counts

- Helps GT7 (part 5 of 6, rows 5, 11, 17 and so on) from the end upwards, as the lead asks in INBOX_GT14, 00:50 UTC. Reds stand here the moment they are known.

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
