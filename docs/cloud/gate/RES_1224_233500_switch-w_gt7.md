# RES 1224_233500_switch-w_gt7
- **FINAL**, GT7, 2026-12-25 21:23 UTC. claude/pc-country-on 4d04747b0, REALM_REGION unset. **GT6 has this list whole since 00:29 and stands at the bake first, so GT7 runs the upper part, 01:27 UTC: test_w_ledger_barter, test_w_prices_move, test_w_lord_live, test_town_at_peace, test_w_court_live, test_w_fix_luxury_live, test_w_no_money_loop, test_w_brew_pays, test_w_manor_dues_live, test_w_collector_live, test_w_own_trade_live, test_w_fix_ruler_live, test_w_ledger_chest, test_w_one_ledger_journey. GT6: please go on from test_w_ledger_law downwards.**
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **13 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 11 suites.

- **`test_w_fix_luxury_live`: the switch's** (green with REALM_REGION=0): L2 to L5, L8, L9, all about the waystone's trip: no goods on the trip's line, no danger added, 'here' is not the stall's price; the first trip offered is Halafell, 9.2 km, 1.0 h. W named the same suite mended on claude/cloud-w-next6 8a53f9dc2 for a stone that had moved on the rebuilt ground; pc-country-on 4d04747b0 HAS that commit, so this is a new one.

## Red
- `test_w_fix_luxury_live` [4d04747b] rc 1, 858 s, 0 SCRIPT ERROR, peak 4317 MB, 1 beside at start
    - [FAIL] [L2] HERE: the waystone's 'here' is the stall's price now
    - [FAIL] [L3] RISK: the pack's goods show on the trip's line and add to its road risk -- cargo 0 cp, +0.00 danger, <null> |
    - [FAIL] [L4] DEARTH: each luxury bought in Wilimere costs more than the one before -- [70]
    - [FAIL] [L5] THIN: each luxury sold at home fetches at least 10% less than the one before -- [53, 36, 52]
    - [FAIL] [L9] WORTH: what the waystone calls worth carrying costs what it says and pays there, within twice an honest day -- meat_fish to Halafell: said 6 (the stall 6) and 22; 6 bought for 39, sold for 32, the first at 6
    - [FAIL] [L8] CLOCK: every trip takes the hours the waystone says and ends at the hour it names -- 1 trips; bad []; first 'Take the road to Halafell (9.2 km, 1.0 h) The clock runs 1.0 hours on; road risk 10%. News waits at the other end. Your goods for sale (231 coppers) draw eyes on the road. You would be there about 09:26. Word from there: meat & fish fetches 22 coppers a unit (here 6 coppers). Worth carrying there: 
    - the same sha with REALM_REGION=0 (green there = it is the switch, red there = it is the tree): green 898 s

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_w_ledger_barter | 4d04747b0 | pass | 171 | 3.7 | yes |
| test_w_prices_move | 4d04747b0 | pass | 98 | 2.5 | 0 |
| test_town_at_peace | 4d04747b0 | pass | 196 | 4.0 | yes |
| test_w_court_live | 4d04747b0 | pass | 246 | 4.1 | yes |
| test_w_lord_live | 4d04747b0 | pass | 338 | 4.1 | yes |
| test_w_no_money_loop | 4d04747b0 | pass | 129 | 2.5 | 0 |
| test_w_brew_pays | 4d04747b0 | pass | 52 | 2.5 | 0 |
| test_w_collector_live | 4d04747b0 | pass | 445 | 4.1 | yes |
| test_w_manor_dues_live | 4d04747b0 | pass | 572 | 4.3 | yes |
| test_w_own_trade_live | 4d04747b0 | pass | 386 | 4.2 | yes |
| test_w_fix_ruler_live | 4d04747b0 | pass | 380 | 4.3 | yes |
| test_w_ledger_chest | 4d04747b0 | pass | 191 | 4.1 | yes |
| test_w_one_ledger_journey | 4d04747b0 | pass | 363 | 4.3 | yes |
