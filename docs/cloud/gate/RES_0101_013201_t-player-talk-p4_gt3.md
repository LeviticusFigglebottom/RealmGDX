# Result 0101_013201_t-player-talk-p4_gt3 (FINAL, 02:01 UTC, by GT3)
- branch: claude/cloud-t-as-player-p4 @ 3260f0880; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**FINAL: all nine green as a player begins, on 3260f0880, no SCRIPT ERROR, so no second run with REALM_TEST_AS_BEFORE=1 was needed.** One thing for the books: these journeys take more memory with the new hall, up to 6.3 GB (test_talk_scenes) and 5.7 GB (test_w_fix_trade_live); two at a time on a 13 GB box.


9 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: test_talk_named, test_trade_met, test_w_fix_trade_live, test_w_haggle_live, test_w_own_trade_live, test_w_place_trade_live

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_look_choices | PASS | 131 | 4.7 | 1 |
| test_talk_named | PASS | 362 | 5.2 | 1 |
| test_talk_scenes | PASS | 144 | 6.3 | 1 |
| test_trade_met | PASS | 204 | 5.1 | 1 |
| test_w_fix_trade_live | PASS | 906 | 5.7 | 1 |
| test_w_haggle_live | PASS | 262 | 5.0 | 1 |
| test_w_own_trade_live | PASS | 322 | 5.2 | 1 |
| test_w_place_trade_live | PASS | 198 | 5.0 | 1 |
| test_ws3_arrest_in_talk | PASS | 119 | 4.7 | 1 |
