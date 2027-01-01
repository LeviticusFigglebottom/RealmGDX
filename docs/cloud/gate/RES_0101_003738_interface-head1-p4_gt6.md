# Result 0101_003738_interface-head1-p4_gt6 (part, 3 to come, by GT6)
- branch: claude/prod-interface-p4 @ f1b8d51e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_book_head, test_hurt_and_fight, test_text_fit_in_world, test_map_truth, 00:40 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_book_head | f1b8d51e | **FAIL** rc=7 | 141 | 4.7 | 0 |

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
