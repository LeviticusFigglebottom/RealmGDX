# Result 1231_202827_interface-trade-p4_gt5 (partial, 21:13 UTC, by GT5; 4 of 8)
- taken by GT5, 2026-12-31 20:58 UTC
- branch: claude/prod-interface-p4 @ fd14ed76; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_w_no_money_loop | PASS | 172 | 3.4 | 0 | 0 |
| test_onboarding_card_height | PASS | 62 | 3.3 | 0 | 0 |
| test_pointer_rule | PASS | 281 | 4.5 | 0 | 0 |
| test_quests_integrated | PASS | 116 | 3.2 | 0 | 1 |

Still to come: test_mouse_business, test_overhaul_p6b_live_combat, test_free_goal, test_text_fit_world_cards

## Notes
- test_task_card_live, test_item_loop, test_items_valley_live, test_sk_finesse, test_sk_might: GT3 claimed them first.
- test_task_card_live, test_item_loop, test_goal_plate, test_hud_layout, test_compass_goal: GT6 claimed them first.
