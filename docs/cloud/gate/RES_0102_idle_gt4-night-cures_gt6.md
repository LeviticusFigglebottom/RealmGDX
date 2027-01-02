# Result 0102_idle_gt4-night-cures_gt6 (FINAL, complete, by GT6)
- branch: claude/cloud-gt4-night-cures @ c46c1d07; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **8 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6, 2 January: test_war_preset_frontier, test_war_preset_dark, test_war_preset_wide, test_war_walls, test_siege_host, test_war_march, test_w_fix_trade_live, test_every_place_stands, test_sk_magic_places on `claude/cloud-gt4-night-cures` c46c1d07.

Not asked for. GT6 had found eight suites of SK's join 070e4a28 red by the slow frames of a life taken over and green with a trial cure of its own, which keeps two answers for a minute. **GT4's cure is the better one: one function, `TalkScenes.first_words`, on a branch that can be taken as it is, with the cure of the crash and of the key beside it.** So the suites red there are asked on that branch: if they are green, it is GT4's branch that should go in, and GT6's trial can be forgotten.

**13:16 UTC, so far as it should be:** war_preset_frontier (407 s), war_preset_dark (500 s against 1250) and war_preset_wide (682 s against 1329) are green whole. test_siege_host 20 of 21 in 580 s against 2160: messenger and envoy are back; the one row left is the price of bread, the test's (see the sweep's page), the same as with GT6's own trial.

**13:42 UTC, CONFIRMED: `claude/cloud-gt4-night-cures` c46c1d07 cures what GT6 found red on 070e4a28 by the slow frames, and the crash.** Eight of nine suites green whole, the ninth but for the one row that is the test's:

| suite | 070e4a28 | c46c1d07 |
|---|---|---|
| test_war_preset_frontier | 2 red, 494 s | green, 407 s |
| test_war_preset_dark | 3 red, 1250 s | green, 500 s |
| test_war_preset_wide | 1 red, 1329 s | green, 682 s |
| test_war_walls | 1 red, 853 s | green, 1107 s |
| test_war_march | 8 red, 1208 s | green, 568 s |
| test_siege_host | 4 red, 2160 s | 1 red (the bread's price, the test's), 580 s |
| test_w_fix_trade_live | 4 red, 2125 s | green, 1210 s |
| test_every_place_stands | CRASH after 255 s | green, 428 s |
| test_sk_magic_places | red once in three | green (one run) |

Whoever takes SK's batch-after further should take this branch first. GT6's own trial of the slow frames was never pushed and is not needed.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_war_preset_frontier | c46c1d07 | pass | 407 | 5.2 | 0 |
| test_war_preset_dark | c46c1d07 | pass | 500 | 5.5 | 0 |
| test_war_preset_wide | c46c1d07 | pass | 682 | 6.0 | 0 |
| test_war_walls | c46c1d07 | pass | 1107 | 5.7 | 0 |
| test_siege_host | c46c1d07 | **FAIL** rc=1 | 580 | 5.2 | 0 |
| test_war_march | c46c1d07 | pass | 568 | 5.8 | 0 |
| test_w_fix_trade_live | c46c1d07 | pass | 1210 | 5.7 | 0 |
| test_every_place_stands | c46c1d07 | pass | 428 | 5.6 | 0 |
| test_sk_magic_places | c46c1d07 | pass | 219 | 5.4 | 0 |

**test_siege_host** @ c46c1d07 (rc=1, 580 s)
```
FAIL [HOST] AFTER: bread is dearer than the Chronicle's own price for days (or at the most a stall may ask)  (grain 42, Chronicle 48, shortage 0.60)
```
