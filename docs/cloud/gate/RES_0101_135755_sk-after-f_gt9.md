# Result 0101_135755_sk-after-f_gt9 (FINAL, complete, by GT9)
- branch: claude/cloud-sk-after @ 070e4a28; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 14:00 UTC: The cure is four lines in the test's `_trade_window`; with them all five rows are green on 5d29774c, and the pad buys at the stall (same page).

test_errands_walked, test_compass_goal, test_z_first_hour, test_pad_first_hour.** What is not named here is free.

**test_pad_first_hour, five rows (H06 twice, H07 three times): not SK's.** The same five as on INTERFACE's 00abe216 and 5d29774c, where I have looked at the cause: the pad's X opens the stall's new trade window, the test knows only the old card, goes on and stands there with the window open until B closes it (RES_0101_134733_interface-py1-p4_gt9; proved there, here by the same words). 66d7fd8655 has that window too, so the row is to be expected there; not run. H09, H11 and H12, red elsewhere, are green on this sha.

test_errands_walked, test_compass_goal and test_z_first_hour are green. The Chronicle's library was built from this sha.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_errands_walked | 070e4a28 | pass | 436 | 5.6 | 0 |
| test_compass_goal | 070e4a28 | pass | 161 | 5.2 | 0 |
| test_z_first_hour | 070e4a28 | pass | 213 | 5.4 | 0 |
| test_pad_first_hour | 070e4a28 | **FAIL** rc=5 | 550 | 6.2 | 0 |

**test_pad_first_hour** @ 070e4a28 (rc=5, 550 s)
```
  FAIL [H06] RB + L3 opens the wait card -- 
  FAIL [H06] steered by the sticks to a kept stall, X opens its card and the pad buys -- 
  FAIL [H07] RT strikes (simple style) -- IDLE
  FAIL [H07] RB + RT swings a heavy blow -- state IDLE heavy false
  FAIL [H07] LT raises the guard -- IDLE
```
