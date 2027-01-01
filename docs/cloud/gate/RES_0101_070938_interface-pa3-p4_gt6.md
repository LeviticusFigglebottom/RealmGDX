# Result 0101_070938_interface-pa3-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-interface-p4 @ 65c32f75; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

taken by GT6: suites test_sk_wits, test_w_ledger_law, test_w_one_ledger_journey, test_taken_by_the_watch, test_w_own_trade_live, test_town_voices_live, 07:12 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_sk_wits | 65c32f75 | pass | 508 | 5.1 | 0 |
| test_w_ledger_law | 65c32f75 | pass | 349 | 5.3 | 0 |
| test_w_one_ledger_journey | 65c32f75 | pass | 281 | 5.5 | 0 |
| test_taken_by_the_watch | 65c32f75 | pass | 664 | 5.3 | 0 |
| test_w_own_trade_live | 65c32f75 | pass | 337 | 5.3 | 0 |
| test_town_voices_live | 65c32f75 | **FAIL** rc=1 | 724 | 6.0 | 0 |

**test_town_voices_live** @ 65c32f75 (rc=1, 724 s)
```
FAIL TV1 in 3 places each says a thing of their own, once a day  [["Draunbrook day 0: Petra of Kelaemund: ", "Draunbrook day 0: Hilde of Moruric: ", "Draunbrook day 1: Petra of Kelaemund: ", "Draunbrook day 1: Hilde of Moruric: ", "Ithenholt day 0: Rhona Torbane: "]]
FAIL TV2 one in three names something one can go and see  [["Draunbrook day 1: 6 of 20"]]
TOWN VOICES: 2 FAILED
SUMMARY 8/10
```
