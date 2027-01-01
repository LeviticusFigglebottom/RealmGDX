# Result 0101_013209_t-player-rest-p4_gt3 (FINAL, 06:18 UTC, by GT3)
- branch: claude/cloud-t-as-player-p4 @ eb1142ca4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**FINAL.** **All of this list is GT3's, and it plays on f20781d58c** (T's newest: the same game as eb1142ca43, the journeys read a telling card and go on), not on 3260f0880a. Any that is red runs again with REALM_TEST_AS_BEFORE=1.

superseded by T's later rounds, and played there: test_first_morning and test_z_first_hour (0101_032503, 0101_044500, GT3, green), test_hungry_night and test_sleep_frame (0101_032502, GT9). test_town_trade_rooms is green below.

**test_pleas_left does not get through as a player begins, and the lines say why: after his first night at the Flagon he cannot walk out of his room.** He wakes in the room upstairs, at (-19, 7, -22), and every walk of the journey from then on ends there: "WALK stuck at (-19.8,7.1,-20.6) on the way to (0,-2); HUD '[@interact] Read the letter'". So the eight or nine days after it cost the walk's whole patience each time (26 minutes for two nights). The walker of the shared journeys (fun_qa_lib, sleep_flagon and its walks) has to take him down the stair first, as a player does; other long journeys with a night at the Flagon may meet the same. GT3 stopped the run at 27 minutes, its exit code is GT3's. **With REALM_TEST_AS_BEFORE=1 it gets through in 430 s and is red in LF2** ("the end of what he left, from a townsman" -- [[], [], 0]), so the suite has an old red of its own beside the stair; it stood red on 6b2a4c5a too.
```
STEP 3 [d2 07:00] (-19,-22) sleep at the Flagon => HUD said '[@interact] Ask for a bed for the night'; clock +900 min; You wake warm and dry. | prompt '[@interact] Look at the bed'
WALK stuck at (-19.8,7.1,-20.6) on the way to (0,-2); HUD '[@interact] Read the letter'; 4 snags; nothing open
WALK stuck at (-19.8,6.8,-21.0) on the way to (6,-15); HUD '[@interact] Rest at the tavern'; 3 snags; nothing open
WALK stuck at (-19.8,7.1,-20.6) on the way to (6,-15); HUD '[@interact] Read the letter'; 3 snags; nothing open
WALK stuck at (-19.8,7.1,-20.6) on the way to (-14,-4); HUD '[@interact] Read the letter'; 4 snags; nothing open
WALK stuck at (-17.6,7.3,-21.3) on the way to (10,-17); HUD '[@interact] Look at the bed'; 1 snags; nothing open
WALK stuck at (-19.8,7.1,-20.6) on the way to (-23,-16); HUD '[@interact] Read the letter'; 4 snags; nothing open
```
life_journey.gd:268 meets the same already ("he woke in his room upstairs: set down in the taproom"); fun_qa_lib.gd has nothing like it.

**test_pleas_left: red (exit -15, SCRIPT ERROR 0) as a player begins; red (exit 1, SCRIPT ERROR 0) with REALM_TEST_AS_BEFORE=1.**

As a player begins:
```

```
With REALM_TEST_AS_BEFORE=1:
```
FAIL LF2 the end of what he left, from a townsman -- [[], [], 0]
PASS LF3 0 SCRIPT ERROR -- []   PLEAS LEFT: 3/4 passed
```

5 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_q6_morning_errand, test_war_brought

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_defeat_frame | PASS | 221 | 5.1 | 1 |
| test_pleas_left | **red** | 1569 | 5.2 | 1 |
| test_pleas_left.before | **red** | 430 | 5.1 | 1 |
| test_q6_morning_errand | PASS | 175 | 5.1 | 1 |
| test_town_trade_rooms | PASS | 222 | 5.0 | 1 |
| test_voice_lines | PASS | 116 | 4.5 | 1 |
| test_war_brought | PASS | 617 | 5.4 | 1 |

test_pleas_left:
```
PASS LF1 nothing of it on the first evening -- []
  STEP 3 [d2 07:00 3057 MB] (-19,-22) sleep at the Flagon (E on the forecourt) (the days go by) => HUD said '[@interact] Ask for a bed for the night'; clock +900 min; You wake warm and dry.
You wait 1 h 57 min. It is 18:00. | goal 'Halafell, north of here: somebody cuts the nets there, every night.' | prompt '[@interact] Look at the bed'
  WALK stuck at (-19.8,7.1,-20.6) on the way to (0,-2); HUD '[@interact] Read the letter'; 4 snags; nothing open
  WALK stuck at (-19.8,6.8,-21.0) on the way to (6,-15); HUD '[@interact] Rest at the tavern'; 3 snags; nothing open
  STOPPED by the realm's man => pay
  WALK stuck at (-19.8,7.1,-20.6) on the way to (6,-15); HUD '[@interact] Read the letter'; 3 snags; nothing open
  WALK stuck at (-19.8,7.1,-20.6) on the way to (-14,-4); HUD '[@interact] Read the letter'; 4 snags; nothing open
  WALK stuck at (-17.6,7.3,-21.3) on the way to (10,-17); HUD '[@interact] Look at the bed'; 1 snags; nothing open
  WALK stuck at (-19.8,7.1,-20.6) on the way to (-23,-16); HUD '[@interact] Read the letter'; 4 snags; nothing open
  STEP 4 [d3 07:00 3263 MB] (-19,-22) sleep at the Flagon (E on the forecourt) (the days go by) => HUD said '[@interact] Ask for a bed for the night'; clock +420 min; Belorgard keeps Harvest Home today. The Flagon and the cookshops have laid the tables for all comers.
You wake warm and  | goal 'Halafell, north of here: somebody cuts the nets there, every night.' | prompt '[@interact] Look at the bed'
```

test_pleas_left.before:
```
FAIL LF2 the end of what he left, from a townsman -- [[], [], 0]
PASS LF3 0 SCRIPT ERROR -- []
```
