# Result 0102_idle_sk-after-sweep5_gt8 (part, 43 to come, 07:29 UTC, by GT8)
- branch: claude/cloud-sk-after@070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_awareness_eye | PASS | 0 | 143 | 0 | 0 |
| test_city_hours | **FAIL** | 1 | 359 | 0 | 0 |
| test_country_errand | PASS | 0 | 562 | 0 | 1 |
| test_crime_notice | PASS | 0 | 42 | 0 | 0 |
| test_fix_crime | PASS | 0 | 287 | 0 | 2 |
| test_key_as_told | **FAIL** | 5 | 438 | 0 | 1 |
| test_key_by_the_look | PASS | 0 | 345 | 0 | 1 |

**test_awareness_eye** (rc=0, 143 s)
```
AWARENESS EYE: 17 passed, 0 failed
```

**test_city_hours** (rc=1, 359 s)
```
  [FAIL] CH3 plain day 19:00: whoever goes in at an open door finds somebody -- 17 open ["temple settlement_hamlet_5_b3 (0 on the way)"]
  [FAIL] CH3 plain day 19:30: whoever goes in at an open door finds somebody -- 17 open ["temple settlement_hamlet_5_b3 (0 on the way)", "guard_tower settlement_hamlet_5_b19 (1 on the way)", "hospital settlement_hamlet_5_b8 (1 on the way)"]
  [FAIL] CH3 market day 19:30: whoever goes in at an open door finds somebody -- 24 open ["guard_tower settlement_hamlet_5_b19 (1 on the way)", "hospital settlement_hamlet_5_b8 (1 on the way)"]
CITY_HOURS_SUMMARY: passed=43 failed=3
```

**test_country_errand** (rc=0, 562 s)
```
SUMMARY 8/8
```

**test_crime_notice** (rc=0, 42 s)
```
CRIME NOTICE: 5/5 passed
```

**test_fix_crime** (rc=0, 287 s)
```
FIX CRIME: 14/14 passed
```

**test_key_as_told** (rc=5, 438 s)
```
  [FAIL] [KT5c] a fighter steps into reach between two askings: his words come up with the press, and it is his  [[screen empty, bout, his words up] [true, false, true]]
  [FAIL] [KT5c] PLANTED FAULT: a bout begins under an empty screen  [[true, false, false]]
  [FAIL] [KT5d] somebody steps before the forge whose words stand there: the press is the forge's  [words false, bout false, the forge's card false]
  [FAIL] [KT5d] PLANTED FAULT: without the screen's word the press is his  [bout false]
  [FAIL] [KT9] a fighter who walks into reach of a hero standing still has his words within a tenth of a second, and loses them so when he leaves  [ms late { "in": 213, "out": 22 }, longest frame 50 ms, hero moved 0.00 m, on his post true]
KEY AS TOLD: 14 passed, 5 failed
```

**test_key_by_the_look** (rc=0, 345 s)
```
```

**Taken by GT8, 06:35 UTC: test_awareness_eye, test_city_hours, test_country_errand, test_crime_notice, test_fix_crime, test_key_by_the_look, test_life_bond, test_life_family_home, test_life_regard, test_life_regard_station, test_life_wanted, test_map_stall, test_n_city_e2e, test_n_family_e2e, test_n_own_bar, test_n_quarter_hours, test_n_village_day, test_n_villages_e2e, test_q6_morning_errand, test_siege_seen, test_sk_finesse, test_sk_magic_tutor, test_sk_presence, test_sk_wits, test_stall_window, test_taken_by_the_watch, test_text_fit_world_cards, test_theme_data, test_town_every_house, test_town_life_journey, test_town_market_day, test_town_services_gate, test_town_towns_journey, test_trade_met, test_two_cards_a_door, test_valley_matters, test_w_country_run_live, test_w_far_haggle_live, test_w_fix_trade_live, test_w_grain_run_live, test_w_haggle_live, test_w_ledger_law, test_w_no_money_loop, test_w_own_trade_live, test_w_trade_felt, test_w_trading_days_live, test_w_watch_comes, test_walk_smooth, test_we_horse_e2e, test_key_as_told.** What is not named here is free.

The fifth part of GT8's idle work on SK's join 070e4a28, behind every request: the suites that have to do with a stall or its goods and that no page of this join names, because there a stall opens its trade window at once, without a card, and three suites were red by it in part 4. test_key_as_told with them.

**Reds, one by one:**

