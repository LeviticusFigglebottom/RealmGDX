# Result 0101_013203_t-player-flagon-p4_gt4 (part, 08:15 UTC, 1 to come)
- branch: claude/cloud-t-as-player-p4; run on 3260f088, 7250ded8, eb1142ca, f20781d5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 6 pass, 5 not green; SCRIPT ERROR 0

taken by GT4 again, 02:26 UTC, on eb1142ca: test_inn_town, test_n_own_bar. test_inn_purse runs for 0101_022203_t-player2-key-p4.

**test_flagon_door on 3260f088: 12 of 13, FD01 red.** The opening is there (hedge_witch, kin, wendel_marsh, and its hook), but the first line of Wendel, his mother's kin, is a stranger's greeting ("Who's this, then? Not from round here, by the look") of kind `greet`, where the row wants `personal_tie`. **With REALM_TEST_AS_BEFORE=1 it is the same: 12 of 13, FD01 red with the same greeting. So the hall is not the cause.**

By the code FD01 is not the hall's doing: since 6bb5f6e359 (X, 31 December, "his past has one person and one sum") `ValleyOpening` marks the tie's line as said already when the journey itself names the partner, "TownKin has their words" (valley_opening.gd:90). The row asks the dialogue service and `enrich` directly, where TownKin does not speak, so it gets the plain greeting. The run as before agrees with that. To mend it, the row should open the talk as a player does (ValleyTalk) and look for TownKin's line there.

test_killing_in_the_hall is green in the new hall (1483 s).

From 02:25 UTC on the newer eb1142ca (the bed at the bar's end): test_flagon_night_counts, test_martas_room. The last column says the commit.

**test_flagon_night_counts on eb1142ca: 1 of 5, FN1, FN2, FN3, FN5 red.** The suite is written for the old door: it waits at the forecourt for "Rest at the Tavern" and presses E there. The new hall has no such words at its door, so no night is taken and everything after it follows. The run as before is going; if it is green the suite wants `FD.as_before()`, and the night in the new hall counting for the first line needs a row of its own (test_night_in_the_hall does not look at the line).

The run as before was stopped at T's word; the suite goes on at 7e7a381e, 0101_033200_t-player6-p4.

**test_martas_room on 7250ded8: red, and it cannot end; stopped by me.** MR6's first half is green, then it presses interact at the Flagon's door and waits for the scene "inn" (line 72); a new journey has none, `inn.panel` is asked of the valley (script error, line 76) and the suite stands still without a quit. It is about the old room: `FD.as_before()`. The run with REALM_TEST_AS_BEFORE=1 is next. What MR1 to MR3 say (the price named, the night paid once, too light a purse) then needs its row at the new bar too; test_night_in_the_hall has the night, with the price 0.


On the newer f20781d5 from here: test_inn_town, test_n_own_bar.

**test_martas_room with REALM_TEST_AS_BEFORE=1: green (332 s).** So the game is sound, the suite wants `FD.as_before()`.

**test_inn_town on f20781d5: red at its first row (IT1), by the hall again:** it waits for the scene "inn" behind the door and a new journey has none (prompt empty, no card, six tries). It asks the room behind the door who rules; for the new hall the question answers itself, for its people are the town's. So: the old room by name (here through its own driver, not FD), and IT1 to IT4 on that.

**test_inn_town with REALM_TEST_AS_BEFORE=1: PASS (249 s).** So it is the suite's start, as with test_martas_room: `as_before()` by name.

**test_n_own_bar on f20781d5: 10 of 13; the three red rows are one, OB2 "(first evening)":** E at the bar opens Marta's first talk (panel "dialogue,talk"), not the Flagon's card. That is the rule since eb1142ca ("before her greeting no bed is offered"); once she has greeted him the card comes with its row for the house, the bed, the guests and the dice table (OB5, OB6, OB7 green). The suite should greet her first (`LJ.meet_marta`) before its first OB2. To look at: until then he cannot ask about the house either (its page, who keeps it), only speak with her.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_flagon_door | - | RED (exit 1) | 212 | 5.9 | 0 | - | 3260f088 |
| test_killing_in_the_hall | - | PASS | 1483 | 5.2 | 0 | - | 3260f088 |
| test_flagon_door (as before) | - | RED (exit 1) | 200 | 5.9 | 0 | - | 3260f088 |
| test_flagon_own_hall | - | PASS | 344 | 4.7 | 0 | - | 3260f088 |
| test_flagon_upper | - | PASS | 119 | 3.8 | 0 | - | 3260f088 |
| test_flagon_look | - | PASS | 107 | 3.8 | 0 | - | 3260f088 |
| test_flagon_night_counts | - | RED (exit 1) | 394 | 5.1 | 0 | - | eb1142ca |
| test_martas_room (as before) | - | PASS | 332 | 5.9 | 0 | - | 7250ded8 |
| test_inn_town | - | RED (exit 1) | 310 | 5.0 | 0 | - | f20781d5 |
| test_inn_town (as before) | - | PASS | 249 | 5.9 | 0 | - | f20781d5 |
| test_n_own_bar | - | RED (exit 1) | 224 | 5.0 | 0 | - | f20781d5 |

test_flagon_door, the failing lines:
```
  [FAIL] [FD01] Opening.apply runs for the player in the valley session with the wizard's background -- preset=hedge_witch tie=kin partner=wendel_marsh hook="Wendel is your mother's kin. You have not seen each other since you were small." first line(greet)="Who's this, then? Not from round here, by the look. Not that the young"
SLICE_WS2_FLAGON_DOOR_SUMMARY: passed=12 failed=1 total=13
```

test_flagon_door (as before), the failing lines:
```
  [FAIL] [FD01] Opening.apply runs for the player in the valley session with the wizard's background -- preset=hedge_witch tie=kin partner=wendel_marsh hook="Wendel is your mother's kin. You have not seen each other since you were small." first line(greet)="Who's this, then? Not from round here, by the look. Not that the young"
SLICE_WS2_FLAGON_DOOR_SUMMARY: passed=12 failed=1 total=13
```

test_flagon_night_counts, the failing lines:
```
  [FAIL] FN1 :: a night taken at the door: in the morning it is Marta who wants something -- ["", false, false, [false, "flagon", { "at_flagon": 1 }, "active", "Look in at the Sunken Flagon."]]
  [FAIL] FN3 :: she speaks of the night, once, and knows him after a load -- [["Wilkin? ... No. I\'m sorry, I took you for somebody else. Come in and sit down. I\'m Marta, this is my house."], "You\'re back. Sit down.", "You\'re back. Sit down."]
  [FAIL] FN2 :: the same after F9 and after Continue -- [[false, "flagon", { "at_flagon": 1 }, "active", "Look in at the Sunken Flagon."], [false, "ask", { "at_flagon": 1, "spoke": 1 }, "active", "Ask Marta what is wrong."]]
  [FAIL] FN5 :: planted: the night alone does not pass FN1, and a stranger's words are told apart -- Wilkin? ... No. I'm sorry, I took you for somebody else. Come in and sit down. I'm Marta, this is my house.
```

test_inn_town, the failing lines:
```
CHECK FAIL IT1 he is in the Flagon valley
```

test_n_own_bar, the failing lines:
```
FAIL OB2 E at the bar opens the Flagon's card, with a row for the rest of the house (first evening) -- [[], "dialogue,talk"]
FAIL OB2 the row leads to the Flagon's own page, and Marta keeps it (first evening) --  | 
FAIL OB2 no second bed is let there and the house is not for sale (first evening) -- []
THE HOUSE'S OWN BAR: 10/13 passed
```

To come: test_n_own_bar (as before)
