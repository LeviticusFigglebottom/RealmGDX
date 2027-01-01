# Result 0101_035500_t-talk-box-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/cloud-t-talk-box-p4 @ 0a1cf634; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

1 name(s) not on the branch, not run.

**Taken by GT9, 03:50 UTC: test_trade_and_talk_small, test_talk_after_a_farewell, test_talk_room, test_trade_window, test_loot_by_hand; 04:08 UTC also test_text_fit_inn_talk, test_text_fit_largest, test_every_script_loads.** What is not named here is free.

**test_trade_and_talk_small is green, whole** (41 passed and 7 failed on 0da9deaa). So the two talks whose rows the wheel could not reach at 1.75 were the talk box that stood two to four screens high, and this commit cures it.

**test_trade_window: 84 of 85, one row, TW11:** at 1.75 the list changes its width with what the pointer is on, 349 and 362 wide.
It was green on 5ee154bc (GT3). The row "z tip cbfbd58e" says whether the joined tree has it without the talk box.

**Answer, and it matters before this goes into the build: TW11 came with this commit.** cbfbd58e7c, the joined tree without the talk box, is 85 of 85. With 0a1cf634 the trade window's list is 349 or 362 wide at 1.75, by what the pointer is on. Everything else here is green: the small trade and talk, the farewell, the talk's room, both text fits and every script.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_trade_and_talk_small | 0a1cf634 | pass | 391 | 5.4 | 0 |
| test_talk_after_a_farewell | 0a1cf634 | pass | 50 | 3.6 | 0 |
| test_talk_room | 0a1cf634 | pass | 44 | 3.6 | 0 |
| test_trade_window | 0a1cf634 | **FAIL** rc=1 | 50 | 3.7 | 0 |
| test_loot_by_hand | 0a1cf634 | **NOT RUN** | 0 |  | 0 |
| test_trade_window (z_tip_cbfbd58e) | cbfbd58e | pass | 56 | 3.7 | 0 |
| test_text_fit_inn_talk | 0a1cf634 | pass | 78 | 5.5 | 0 |
| test_text_fit_largest | 0a1cf634 | pass | 102 | 3.7 | 0 |
| test_every_script_loads | 0a1cf634 | pass | 148 | 3.6 | 0 |

**test_trade_window** @ 0a1cf634 (rc=1, 50 s)
```
CHECK FAIL TW11 the list keeps its width whatever the pointer is on at 1.75 [349, 362]
TEST trade_window FAIL (85 checks, 1 failed)
```

**test_loot_by_hand** @ 0a1cf634 (rc=-2, 0 s)
```
no such suite on this commit
```
