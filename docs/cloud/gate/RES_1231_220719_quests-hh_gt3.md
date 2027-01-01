# Result 1231_220719_quests-hh_gt3 (part, 2 to come, 00:22 UTC, by GT3)
- branch: claude/prod-quests-p4 @ e44b3e04c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_first_evening, test_your_place.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_take_over_lord and test_take_over_servant green: the reds of 1231_214550 and 1231_215741 are cured.**

**test_take_over_anyone, TA01: OLD, not yours** (same numbers on 86ae59887d and 6cde8006, RES_1229_222413_lead-core_gt8). What the numbers say, for whoever cures it: [1223 people, 14, 1209, **24 different ones seen**, 1200 repeats] over 102 pages of 12 is two pages only: the first Enter on "Next" turns the page (the count says "These are 13 to 24"), the next hundred do not. TA03 (single turns by pad, mouse and keys) is green. Whether the player's key stops too or only the test's loop loses the focus is not looked into.

**The three take_over suites ran on e44b3e04c8; test_your_place and test_first_evening are still taken by GT3 and run on f39758779 (1231_233507_quests-ss), the same branch's newer commit.**

Free for all again (23:41 UTC): test_first_evening_keys, test_compass_goal, test_leaving_asks (on f39758779, the branch's newest).

GT3 keeps test_your_place and test_first_evening.
**test_your_place and test_first_evening run on edaa4de8d (0101_002121_quests-uu).**

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_take_over_anyone | **red** | 256 | 4.7 | 2 |
| test_take_over_lord | PASS | 146 | 4.5 | 2 |
| test_take_over_servant | PASS | 145 | 4.5 | 2 |

test_take_over_anyone:
```
CHECK FAIL TA01 the pages hold the whole town once and go round; looking changes nothing [1223, 14, 1209, 24, 1200]
TEST take_over_anyone FAIL (13 checks, 1 failed)
```
