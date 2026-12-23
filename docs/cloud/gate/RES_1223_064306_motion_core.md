# Result 1223_064306_motion_core (part, 07:26 UTC, by GT3; 33 of 387)
- **Superseded by 1223_102741_motion (68115b1e): the core list goes on there, on the newer commit. The 33 rows below stand for 382f325d.**
- branch: claude/prod-motion-swim @ 382f325d, the core list; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds | peak GB |
|---|---|---|---|
| test_foes_come | killed for memory by this box | 209 | 2.9 |
| test_bout_and_guard | PASS | 261 | 2.9 |
| test_yard_lessons_near | PASS | 256 | 3.1 |
| test_every_foe_hurts | PASS | 109 | 3.1 |
| test_bare_foes_aim | PASS | 103 | 2.8 |
| test_shots_and_shrubs | PASS | 69 | 2.8 |
| lint_player_singleton | PASS | 2 | 0.0 |
| test_overhaul_p4_valley_world | PASS | 92 | 5.1 |
| test_step0_core | PASS | 30 | 2.1 |
| test_water_query_wired | PASS | 32 | 1.9 |
| test_mod_pack_multi_layer_stress | PASS | 2 | 0.0 |
| test_commands | PASS | 2 | 0.0 |
| test_theme_data | PASS | 30 | 1.9 |
| test_theme_fantasy_digest | PASS | 8 | 0.2 |
| test_data_packs | PASS | 99 | 1.9 |
| test_b5_second_theme_journey | PASS | 81 | 3.1 |
| test_m10_prehistoric_session_e2e | PASS | 38 | 2.0 |
| test_theme_data_layers_ops | PASS | 2 | 0.0 |
| test_m10_second_theme_gate | PASS | 32 | 0.3 |
| test_zero_raw_rng_determinism | PASS | 4 | 0.3 |
| test_world_grammar | PASS | 30 | 1.9 |
| test_w_ledger_barter | PASS | 153 | 3.2 |
| test_craft_cache_roundtrip | PASS | 44 | 2.2 |
| test_day_clock | PASS | 6 | 0.3 |
| test_valley_load_stress | PASS | 93 | 2.9 |
| test_load_paths | PASS | 36 | 1.9 |
| test_tavern_interior | PASS | 46 | 2.6 |
| test_valley_ground | PASS | 111 | 1.9 |
| test_landmarks_dry | PASS | 48 | 2.5 |
| test_living_clock | PASS | 36 | 1.9 |
| test_config_validator_and_calendar_hud | PASS | 6 | 0.3 |
| test_config_menu_offer | PASS | 40 | 2.0 |
| test_living_clock_valley | PASS | 77 | 2.9 |

test_foes_come:
```
region settlement hamlet_1 "Fenunmere" at (-320, -520): timber, green round timber_yard, 11 buildings, fenfolk, mixed_forest
region settlement hamlet_2 "Evilmund" at (640, -260): grain, street round green, 21 buildings, clanfolk, birch_hills
region settlement hamlet_3 "Belofell" at (100, -720): fish, cross round well_square, 21 buildings, clanfolk, mixed_forest
    slot 2 is site_2 of kind mine
  [PASS] [FC1] slot 0: a way from the door to each of 6 foes, but 0 behind a locked door (10080 places) []
```
