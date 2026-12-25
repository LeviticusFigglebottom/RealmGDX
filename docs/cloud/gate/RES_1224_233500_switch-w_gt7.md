# RES 1224_233500_switch-w_gt7
- **in work, 25 to go**, GT7, 2026-12-25 01:23 UTC. claude/pc-country-on 4d04747b0 since 00:06 UTC, claude/cloud-t-switch d7bfed25c before (T, INBOX; every row says its commit), REALM_REGION unset (the open country ON). **Taken by GT7, 01:12 UTC the last of them: test_w_ledger_barter, test_w_prices_move, test_w_lord_live, test_town_at_peace, test_w_court_live, test_w_fix_luxury_live, test_w_no_money_loop, test_w_brew_pays, test_w_manor_dues_live, test_w_want_behind, test_w_collector_live, test_w_own_trade_live, test_w_fix_ruler_live, test_w_ledger_chest, test_w_one_ledger_journey, test_w_ledger_law, test_w_forge_game_live, test_w_smith_order_live, test_w_crafts_two_live, test_w_crafts_two_pays, test_w_table_live, test_w_mend_live, test_w_place_trade, test_w_place_trade_live, test_w_fix_forge_live, test_w_ledger_herbs, test_w_ledger_land.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_w_ledger_barter | 4d04747b0 | pass | 171 | 3.7 | yes |
| test_w_prices_move | 4d04747b0 | pass | 98 | 2.5 | 0 |
