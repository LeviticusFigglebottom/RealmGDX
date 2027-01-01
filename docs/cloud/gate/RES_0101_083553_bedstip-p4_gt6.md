# Result 0101_083553_bedstip-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/cloud-db-heard @ a4116080; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

taken by GT6: suites test_w_trading_days_live, 08:39 UTC. **What is not named here is free.**

**test_w_trading_days_live on a4116080: two rows red. TD1 is new since batch 11 and very likely the test's; TD2 is older (see below).** His first night in Belorgard (the sixth) finds no bed: "no card at The Sunken Flagon", the key says "Look into the guest book", three tries each evening; from then on he stays there and TD2 (-1.0 a day) falls with it. TD3 and TD4 green; every night elsewhere (five) he has his bed.
**Why TD1:** since eb1142ca43 no bed is offered at the bar's end before Marta has greeted him on his first visit by day (flagon_hall.gd:150, `first_visit()`). The shared journeys greet her first (`life_journey.gd`, `meet_marta`); this test has its own way to a bed (`_night`) and does not. The same red stands on INTERFACE's ec367fd6, which has that commit too (0101_080729).
A copy that greets her first runs here next (row "greets_marta_first").

**On batch 11 (fab4e31a) TD1 is green, ten beds in ten evenings, four of them at the Flagon; so TD1 is new since then, as said above.**
**TD2 is OLDER: red on batch 11 as well, -16.1 a day after bed, board and feed** (began with 150, ended with 64). He loses on many of his loads there: 9 iron bought for 202 and sold with a cloth for 163, 8 iron for 153 sold for 103, 7 iron for 166 sold for 117, though the road post named each as the one that pays. The last green runs on the hub are older (6cde8006, 9ea60e94). For W: a round of trade by the post's word does not feed a man any more. One run on each commit, and the days differ from run to run, so how much he loses is not firm.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_w_trading_days_live | a4116080 | **FAIL** rc=1 | 377 | 6.0 | 0 |
| test_w_trading_days_live_gt6copy (greets_marta_first) | a4116080 | **FAIL** rc=1 | 432 | 6.1 | 0 |

**test_w_trading_days_live** @ a4116080 (rc=1, 377 s)
```
  [FAIL] [TD1] every evening a bed, and never an empty purse -- 5 beds, least 100
  [FAIL] [TD2] the round feeds a man and his horse -- -1.0 a day after bed, board and feed
```

**test_w_trading_days_live_gt6copy (greets_marta_first)** @ a4116080 (rc=1, 432 s)
```
  [FAIL] [TD1] every evening a bed, and never an empty purse -- 5 beds, least 100
  [FAIL] [TD2] the round feeds a man and his horse -- -1.0 a day after bed, board and feed
```

test_w_trading_days_live_gt6copy (greets_marta_first) @ a4116080, lines asked for:
```
(none printed)
```
