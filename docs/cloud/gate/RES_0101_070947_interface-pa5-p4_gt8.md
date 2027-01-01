# Result 0101_070947_interface-pa5-p4_gt8 (part, 2 to come, 07:59 UTC, by GT8)
- branch: claude/prod-interface-p4@65c32f75; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_country_errand | PASS | 0 | 589 | 0 | 1 |
| test_life_law_country | PASS | 0 | 761 | 0 | 1 |
| test_life_thief_country | **FAIL** | 1 | 1153 | 0 | 1 |
| test_siege_seen | PASS | 0 | 234 | 0 | 1 |
| test_town_market_day | PASS | 0 | 184 | 0 | 0 |

**test_country_errand** (rc=0, 589 s)
```
SUMMARY 8/8
```

**test_life_law_country** (rc=0, 761 s)
```
SUMMARY 16/16
```

**test_life_thief_country** (rc=1, 1153 s)
```
FAIL TH6 a forced shutter is charged, or talked of in the morning without a name  [: seen false, a loss false]
FAIL TH7 the town's own watch keeps its curfew, with a word first  [after 200 s, lost, told ["A door opens down the street, and a lantern comes out of it. Coinneach Drumbane of the watch: \"Who\'s that?\"", "The watchman stops and lowers his lantern. He never saw your face.", "White fog lies over the witchwood ahead."]]
SUMMARY 7/9
```

**test_siege_seen** (rc=0, 234 s)
```
SIEGE SEEN: 14/14 passed
```

**test_town_market_day** (rc=0, 184 s)
```
TOWN MARKET DAY: 12/12 passed
```

**Taken by GT8, 07:10 UTC: test_w_trading_days_live, test_siege_seen, test_country_errand, test_life_law_country, test_life_thief_country, test_town_services_gate, test_town_market_day.** What is not named here is free.

