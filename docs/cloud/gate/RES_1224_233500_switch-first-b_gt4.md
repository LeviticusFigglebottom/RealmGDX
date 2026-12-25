# Result 1224_233500_switch-first-b_gt4 (final)
- branch: claude/pc-country-on 4d04747b0 (rows begun before 00:06 UTC on claude/cloud-t-switch d7bfed25; the commit stands in each row); run on 4d04747b, d7bfed25; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 18 pass, 6 not green; SCRIPT ERROR 318

**Taken by GT4: test_barrow_keeps_him, test_barrow_mouth, test_ws8_valley_dungeon_combat, test_save_long_war, test_save_behind_play, test_n_horse_e2e, test_db_barrow_king, test_valley_site_dungeons_live_backend, test_qa_first_hour_and_save_fuzz_bot, test_two_slot_valley_soak, test_inn_purse, test_ws9_census_dungeon, test_orientation_card_moves_on, test_orientation_never_sticks, test_orientation_line, test_map_stall, test_town_election_day, test_town_market_day, test_defeat_frame, test_fix_defeat, test_site_puzzles_by_hand.** What is not named here is not mine. REALM_REGION unset; a red row runs once more with REALM_REGION=0 (the rows so named).

**test_save_long_war: not the switch's; the same with REALM_REGION=0.**
- LW1 wants a save over 20 MB ("a large one") after thirty days of war; it is 3.7 MB on both. Saves have become smaller, so the row asks nothing any more until its size is set anew (or the days are not what they were).
- **LW4 is green but does not see everything:** its own `_diff` (line 32) compares a Dictionary with a number and breaks off, 159 times on both. So there are places in the save that hold a dictionary on one side and a number on the other after loading and saving again, and the row cannot say so. `typeof(a) != typeof(b)` asked first would show them.

**test_save_behind_play, 30 of 31: not the switch's; S9 has no verdict here.** Its nine child games are given 30 s to write a sixth save, and none had written one ("up to save 0"), so nothing was killed in the middle of a save. The reason: a child must first load the test's own script, and that takes 37.6 s on this tree and 55 s on e9cb4dfe, which has no switch (measured on a busy box, a script that only loads it). The suite ran in 41 to 51 s on older commits and took 883 s here. The test names `GameSession`, whose scripts reach the whole game since next6 joined. S1 to S8 and S10 (killed at every single step, damaged files) are green. For the test: count the 30 s from the child's first save. The row with REALM_REGION=0 was stopped, it could not say anything else.

**test_defeat_frame DF3 (no frame over 100 ms): a timing; the number, no verdict.** Alone on the box, best of three: 120 ms with the country, 108 ms with REALM_REGION=0 (d7bfed25, 4 cores). Over the limit on this machine either way; the country adds about 12 ms. DF3 stood at 104 ms on the feeder before the switch as well. With the country its other 18 rows are green, twice. In the one run with REALM_REGION=0 DF1b was red too (the notices of player 0, `PLYR/0/notice_feed`, differ between the two journeys); not repeated, the old valley alone shows it.
**test_site_puzzles_by_hand: 65 of 65 with the country on** (45 minutes in one go; it was let run past the clock of 1500 s).

**test_inn_purse: green, all rows, the old IP09 too** (alone; it was killed for memory twice beside others).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_ws8_valley_dungeon_combat | - | PASS | 115 | 3.6 | 0 | 1414 | d7bfed25 |
| test_barrow_mouth | - | PASS | 248 | 4.1 | 0 | 4242 | d7bfed25 |
| test_save_long_war | - | RED (exit 1) | 158 | 3.9 | 159 | 1414 | d7bfed25 |
| test_barrow_keeps_him | - | PASS | 471 | 3.8 | 0 | 1414 | d7bfed25 |
| test_n_horse_e2e | --fixed-fps 60 | PASS | 227 | 4.2 | 0 | 1414 | d7bfed25 |
| test_save_long_war.REALM_REGION=0 | - | RED (exit 1) | 105 | 4.0 | 159 | 1414 | d7bfed25 |
| test_db_barrow_king | - | PASS | 123 | 3.1 | 0 | - | d7bfed25 |
| test_valley_site_dungeons_live_backend | - | PASS | 46 | 2.5 | 0 | - | d7bfed25 |
| test_qa_first_hour_and_save_fuzz_bot | - | PASS | 40 | 2.5 | 0 | - | d7bfed25 |
| test_two_slot_valley_soak | - | PASS | 40 | 2.5 | 0 | - | d7bfed25 |
| test_ws9_census_dungeon | - | PASS | 49 | 3.7 | 0 | - | d7bfed25 |
| test_orientation_never_sticks | - | PASS | 40 | 2.5 | 0 | - | d7bfed25 |
| test_orientation_card_moves_on | - | PASS | 121 | 3.8 | 0 | 1414 | d7bfed25 |
| test_orientation_line | - | PASS | 40 | 2.5 | 0 | - | d7bfed25 |
| test_map_stall | - | PASS | 211 | 3.7 | 0 | 1414 | d7bfed25 |
| test_save_behind_play | - | RED (exit 1) | 883 | 5.0 | 0 | - | d7bfed25 |
| test_town_election_day | - | PASS | 339 | 4.2 | 0 | 1414 | d7bfed25 |
| test_defeat_frame | - | RED (exit 1) | 333 | 4.1 | 0 | 2828 | d7bfed25 |
| test_fix_defeat | - | PASS | 398 | 3.9 | 0 | 2828 | d7bfed25 |
| test_town_market_day | - | PASS | 172 | 4.0 | 0 | 1414 | d7bfed25 |
| test_site_puzzles_by_hand | - | PASS | 2737 | 3.8 | 0 | - | 4d04747b |
| defeat_frame_alone | - | RED (exit 1) | 210 | 3.9 | 0 | 2828 | d7bfed25 |
| test_defeat_frame.REALM_REGION=0 | - | RED (exit 1) | 174 | 4.1 | 0 | 2828 | d7bfed25 |
| test_inn_purse | - | PASS | 126 | 5.2 | 0 | 1414 | 4d04747b |

test_save_long_war, the failing lines:
```
FAIL LW1 thirty days and six nights into a war: the save is 3.7 MB
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
```

test_save_long_war.REALM_REGION=0, the failing lines:
```
FAIL LW1 thirty days and six nights into a war: the save is 3.7 MB
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
```

test_save_behind_play, the failing lines:
```
FAIL S9 killed at any moment, 9 times (up to save 0): a whole save loads each time [["ring", 0, (-1, 0)], ["iron", 0, (-1, 0)], ["quick", 0, (-1, 0)], ["ring", 0, (-1, 0)], ["iron", 0, (-1, 0)], ["quick", 0, (-1, 0)], ["ring", 0, (-1, 0)], ["iron", 0, (-1, 0)], ["quick", 0, (-1, 0)]]
```

test_defeat_frame, the failing lines:
```
FAIL DF3 no frame of the defeat or the wake over 100 ms  [longest, best of up to 3: cpu 115 ms, clock 224 ms, an hour's step 0.1 ms]
DEFEAT FRAME: 18/19 passed
```

defeat_frame_alone, the failing lines:
```
FAIL DF3 no frame of the defeat or the wake over 100 ms  [longest, best of up to 3: cpu 120 ms, clock 120 ms, an hour's step 0.1 ms]
DEFEAT FRAME: 18/19 passed
```

test_defeat_frame.REALM_REGION=0, the failing lines:
```
FAIL DF1b and the same save, section by section  [PLYR/0/notice_feed]
FAIL DF3 no frame of the defeat or the wake over 100 ms  [longest, best of up to 3: cpu 108 ms, clock 107 ms, an hour's step 0.1 ms]
DEFEAT FRAME: 17/19 passed
```
