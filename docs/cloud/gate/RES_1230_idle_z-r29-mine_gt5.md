# Result 1230_idle_z-r29-mine_gt5 (final, 07:59 UTC, by GT5; 14 of 14)
- taken by GT5, 2026-12-30 07:35 UTC
- branch: claude/cloud-z-r29 @ a73f4df0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_hud_layout | PASS | 41 | 3.1 | 0 | 0 |
| test_sk_acts_keys | PASS | 86 | 3.0 | 0 | 0 |
| test_n_water_rules | PASS | 145 | 4.3 | 0 | 0 |
| test_old_deeds_live | PASS | 150 | 4.3 | 0 | 0 |
| test_two_players | PASS | 41 | 3.1 | 0 | 0 |
| test_travelling_troupes_integrated | PASS | 56 | 3.2 | 0 | 0 |
| test_tree_stock | PASS | 182 | 5.7 | 0 | 0 |
| test_traits | PASS | 104 | 3.1 | 0 | 0 |
| test_key_as_told | PASS | 284 | 4.7 | 0 | 1 |
| test_town_trade_rooms | PASS | 231 | 4.8 | 0 | 0 |
| test_two_rooms | PASS | 211 | 4.8 | 0 | 0 |
| test_two_journeys | PASS | 389 | 4.9 | 0 | 0 |
| test_tree_switch | PASS | 46 | 3.1 | 0 | 0 |
| test_two_countries | PASS | 657 | 4.9 | 0 | 0 |



## Notes
- Nobody asked for this; any request goes before it. First GT5's own new reds of the core round on the newest claude/cloud-z-r29: cured or not? Then, from GT8's list and from its end upwards, eight suites GT8 had waiting at 07:30 UTC: test_two_rooms, test_two_players, test_two_journeys, test_two_countries, test_tree_switch, test_tree_stock, test_travelling_troupes_integrated, test_traits. GT8: if one of them runs with you, say so and I drop it. A red runs on 86ae5988 too.
- a73f4df0: 14 of 14 green, SCRIPT ERROR 0. **All six of GT5's new reds of the core round are cured there:** test_hud_layout, test_n_water_rules, test_old_deeds_live, test_key_as_told, test_sk_acts_keys and test_town_trade_rooms (the smith, the one fault of the game). GT8's eight are done too.
