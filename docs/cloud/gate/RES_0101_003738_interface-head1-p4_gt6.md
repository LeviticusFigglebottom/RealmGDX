# Result 0101_003738_interface-head1-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-interface-p4 @ f1b8d51e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_book_head, test_hurt_and_fight, test_text_fit_in_world, test_map_truth, 00:40 UTC. **What is not named here is free.**

**test_book_head on f1b8d51e: 14 of 21; no press of the mouse lands at all** (BH1 "covered by nothing the pointer finds" for every page, at both sizes), nor E and Q. That is the test's stage: the lane's next commit 192c48a7 adds `Host.for_mouse = true` to it. **So test_book_head runs again on 192c48a7, and what had not begun (test_text_fit_in_world, test_map_truth) runs there too**, not on f1b8d51e.
Green already on f1b8d51e: one row of seven words without loss at 1.00 and 1.75 (BH3), every old key opens its page (BH2), the notes' count (BH5).

**01:48 UTC: test_book_head on 192c48a7: 21 of 21.** Every page and book in two presses of the mouse, at both text sizes; E and Q go round; "All tasks" leads to the list.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_book_head | f1b8d51e | **FAIL** rc=7 | 141 | 4.7 | 0 |
| test_hurt_and_fight | f1b8d51e | pass | 104 | 4.6 | 0 |
| test_text_fit_in_world | 192c48a7 | pass | 227 | 5.1 | 0 |
| test_map_truth | 192c48a7 | pass | 241 | 5.1 | 0 |
| test_book_head | 192c48a7 | pass | 157 | 4.9 | 0 |

**test_book_head** @ f1b8d51e (rc=7, 141 s)
```
  FAIL: BH1 1.00 1600x900: fourteen pages and books, each in two presses of the mouse LOST [[&"journal", "covered by nothing the pointer finds", &"journal"], [&"inventory", "covered by nothing the pointer finds", &"journal"], [&"map", "covered by nothing the pointer finds", &"journal"], [&"market", "covered by nothing the pointer finds", &"journal"], [&"crafting", "covered by nothing the pointer finds", &"journal"], [&"chronicle", "covered by nothing the pointer finds", &"journal"], [&"character", "covered by nothing the pointer finds", &"journal"], [&"companions", "covered by nothing the poin
  FAIL: BH4 1.00 1600x900: E goes through all pages and round: [&"journal"]
  FAIL: BH4 1.00 1600x900: Q goes back
  FAIL: BH1 1.75 914x514: fourteen pages and books, each in two presses of the mouse LOST [[&"journal", "covered by nothing the pointer finds", &"journal"], [&"inventory", "covered by nothing the pointer finds", &"journal"], [&"map", "covered by nothing the pointer finds", &"journal"], [&"market", "covered by nothing the pointer finds", &"journal"], [&"crafting", "covered by nothing the pointer finds", &"journal"], [&"chronicle", "covered by nothing the pointer finds", &"journal"], [&"character", "covered by nothing the pointer finds", &"journal"], [&"companions", "covered by nothing the point
  FAIL: BH4 1.75 914x514: E goes through all pages and round: [&"journal"]
  FAIL: BH4 1.75 914x514: Q goes back
  FAIL: BH6 "All tasks" leads to the list
```
