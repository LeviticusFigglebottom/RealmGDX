# Result 0101_070947_interface-pa5-p4_gt8 (FINAL, 09:41 UTC, by GT8)
- branch: claude/prod-interface-p4@65c32f75; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_country_errand | PASS | 0 | 589 | 0 | 1 |
| test_life_law_country | PASS | 0 | 761 | 0 | 1 |
| test_life_thief_country | **FAIL** | 1 | 1153 | 0 | 1 |
| test_siege_seen | PASS | 0 | 234 | 0 | 1 |
| test_town_market_day | PASS | 0 | 184 | 0 | 0 |
| test_w_trading_days_live | PASS | 0 | 626 | 0 | 1 |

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

**test_w_trading_days_live** (rc=0, 626 s)
```
TRADING DAYS: 4 passed, 0 failed
```

**Taken by GT8, 07:10 UTC: test_w_trading_days_live, test_siege_seen, test_country_errand, test_life_law_country, test_life_thief_country, test_town_services_gate, test_town_market_day.** What is not named here is free.

**test_life_thief_country: 7 of 9 on 65c32f75, TH6 and TH7.** TH6: he forced a shutter, and it was neither charged nor talked of (seen false, a loss false). TH7: the watchman came out with his lantern, called, and lost him in the fog after 200 s without a word first. **Both are old, not this branch's:** TH7 stands word for word on 86ae59887d (GT7, GT13); TH6 was red in the core round of 29 December, green on 30 December, and red with the same words on PEOPLE's ea6e93cc (GT10, 0101_000127). TH8, red till then, is green.

Green on 65c32f75: test_country_errand (now it plays, 589 s), life_law_country, siege_seen, town_market_day.

**test_town_services_gate has no verdict on 65c32f75:** my box killed it for memory after some 15 minutes, and it goes on the newer 2d0ea7b3 (0101_094049_interface-gate6-p4) instead. test_w_trading_days_live is green. GT8 is through with this list.

