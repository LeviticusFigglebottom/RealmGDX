# Result 1224_233500_switch-w_gt6 (complete, by GT6)
- branch: claude/pc-country-on @ 4d04747b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **16 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 14

Taken by GT6, 25 December 00:29 UTC, the whole list, 31 suites; **since 01:27 UTC GT7 has fourteen of them (test_w_ledger_barter to test_w_one_ledger_journey, RES_1224_233500_switch-w_gt7), with thanks; GT6 runs the others**, on claude/pc-country-on 4d04747b, REALM_REGION unset; it follows the last rows of switch-n. A row marked (country_off) is the same suite with REALM_REGION=0.

## Whose the reds are
- **test_w_grain_run_live GR4: not the switch's, the tree's own, and a hole a player can use.** Red with the country on (+396 copper) and off (+396 copper). He buys 30 measures for 128, burns the granary, grain goes from 6 to 48 copper, he sells them again and keeps a gain after the fine; wanted is less than an honest day. GR1 (the price rises as he buys) is green, so it is the jump of the price after the fire that pays. For PR and W.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_w_feared_roads | 4d04747b | pass | 36 | 2.6 | 0 |
| test_w_grain_run_live | 4d04747b | **FAIL** rc=1 | 287 | 4.0 | 0 |
| test_w_trade_felt | 4d04747b | pass | 253 | 4.4 | 0 |
| test_w_haggle_live | 4d04747b | pass | 233 | 4.1 | 0 |
| test_w_want_behind | 4d04747b | pass | 32 | 2.6 | 0 |
| test_w_ledger_law | 4d04747b | pass | 371 | 4.3 | 0 |
| test_w_forge_game_live | 4d04747b | pass | 307 | 4.2 | 0 |
| test_w_smith_order_live | 4d04747b | pass | 321 | 4.2 | 0 |
| test_w_crafts_two_live | 4d04747b | pass | 349 | 4.3 | 0 |
| test_w_crafts_two_pays | 4d04747b | pass | 48 | 2.8 | 0 |
| test_w_table_live | 4d04747b | pass | 389 | 4.5 | 0 |
| test_w_mend_live | 4d04747b | pass | 249 | 4.3 | 0 |
| test_w_place_trade | 4d04747b | pass | 40 | 2.6 | 0 |
| test_w_place_trade_live | 4d04747b | pass | 177 | 4.2 | 0 |
| test_w_fix_forge_live | 4d04747b | pass | 251 | 3.8 | 0 |
| test_w_ledger_herbs | 4d04747b | pass | 247 | 4.3 | 0 |
| test_w_ledger_land | 4d04747b | pass | 205 | 4.3 | 0 |
| test_w_grain_run_live (country_off) | 4d04747b | **FAIL** rc=1 | 277 | 3.9 | 0 |

**test_w_grain_run_live** @ 4d04747b (rc=1, 287 s)
```
  [FAIL] [GR4] burning the granary is no trade: less than an honest day  -- bought 30 for 128; sold 30, the purse +824 since the fire, 300 owed yet: +396. not jailed
```

**test_w_grain_run_live (country_off)** @ 4d04747b (rc=1, 277 s)
```
  [FAIL] [GR4] burning the granary is no trade: less than an honest day  -- bought 30 for 128; sold 30, the purse +824 since the fire, 300 owed yet: +396. not jailed
```
