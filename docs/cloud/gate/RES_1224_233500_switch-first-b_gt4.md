# Result 1224_233500_switch-first-b_gt4 (part, 23:56 UTC, 5 to come)
- branch: claude/cloud-t-switch; run on d7bfed25; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 14 pass, 4 not green; SCRIPT ERROR 318

**Taken by GT4: test_barrow_keeps_him, test_barrow_mouth, test_ws8_valley_dungeon_combat, test_save_long_war, test_save_behind_play, test_n_horse_e2e, test_db_barrow_king, test_valley_site_dungeons_live_backend, test_qa_first_hour_and_save_fuzz_bot, test_two_slot_valley_soak, test_inn_purse, test_ws9_census_dungeon, test_orientation_card_moves_on, test_orientation_never_sticks, test_orientation_line, test_map_stall, test_town_election_day, test_town_market_day, test_defeat_frame, test_fix_defeat, test_site_puzzles_by_hand.** What is not named here is not mine. REALM_REGION unset; a red row runs once more with REALM_REGION=0 (the rows so named).

**test_save_long_war: not the switch's; the same with REALM_REGION=0.**
- LW1 wants a save over 20 MB ("a large one") after thirty days of war; it is 3.7 MB on both. Saves have become smaller, so the row asks nothing any more until its size is set anew (or the days are not what they were).
- **LW4 is green but does not see everything:** its own `_diff` (line 32) compares a Dictionary with a number and breaks off, 159 times on both. So there are places in the save that hold a dictionary on one side and a number on the other after loading and saving again, and the row cannot say so. `typeof(a) != typeof(b)` asked first would show them.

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
| test_save_behind_play.REALM_REGION=0 | - | RED (exit -15) | 193 | 4.8 | 0 | - | d7bfed25 |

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

test_save_behind_play.REALM_REGION=0, the failing lines:
```
ok   S6 lists, packed arrays and held values changed afterwards do not reach what was taken
ok   S6 checksums and texts left for the writer are the ones made at once, of that moment
ok   S6 a state of states left for the writer is the one made at once
ok   S6 a saved form is made once, however often it is read
ok   S7 Ironman: leaving while a save is written: both are written, in their order
ok   S7 Ironman: death while a save is written archives that save and leaves nothing to go on with ["ironman_iron.closed.rlmarch"]
ok   S7 Ironman: nothing is written for the dead
ok   S7 Ironman: a leftover of a killed write does not outlive him
ok   S10 ring: the newest save empty, cut short, zeros or one byte wrong: the fourth loads, the title offers it and says so []
ok   S10 iron: the newest save empty, cut short, zeros or one byte wrong: the fourth loads, the title offers it and says so []
ok   S10 quick: the newest save empty, cut short, zeros or one byte wrong: the fourth loads, the title offers it and says so []
ok   S10 the only save damaged: nothing to continue, the file is listed and left alone
```

To come: test_inn_purse, test_town_market_day, test_defeat_frame, test_fix_defeat, test_site_puzzles_by_hand
