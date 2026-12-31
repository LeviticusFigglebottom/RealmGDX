# Result 1231_223707_people-base-takeover_gt6 (FINAL, complete, by GT6)
- branch: claude/cloud-au-p4 @ fab4e31a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_take_over_anyone, 22:40 UTC. **What is not named here is free.**

**On the base fab4e31a test_take_over_anyone is red as well: TA01, 12 of 13 green, no other row.** The same five numbers as on the quests branch (GT3, 1231_220719_quests-hh): [1223, 14, 1209, 24, 1200]. So TA01 is no branch's of tonight.
**What the numbers say** (corrected 23:06 UTC; my first reading, "51 pages, never turned", was wrong): 1223 people, all counted right (14 named, 1209 common), on 102 pages of 12. "Next" had the focus and Enter was pressed 102 times, yet only two pages were ever seen, 24 people, and at the end the list says "These are 13 to 24". So **the page turns once by Enter and then no further**: most likely "Next" loses the focus when the page is laid out anew (`turn_folk_page` calls `_rebuild_wizard_step_body`, main_menu.gd). To and fro between the first two it is not: 102 presses are even and would end on the first. So by keys alone he chooses among 24 of 1223; a click should go on, for the button turns one page each time (read, not tried).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_take_over_anyone | fab4e31a | **FAIL** rc=1 | 279 | 5.1 | 0 |

**test_take_over_anyone** @ fab4e31a (rc=1, 279 s)
```
CHECK FAIL TA01 the pages hold the whole town once and go round; looking changes nothing [1223, 14, 1209, 24, 1200]
TEST take_over_anyone FAIL (13 checks, 1 failed)
```
