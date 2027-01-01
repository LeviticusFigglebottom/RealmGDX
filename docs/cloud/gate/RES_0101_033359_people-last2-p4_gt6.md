# Result 0101_033359_people-last2-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-people-p4-join @ 73053e6a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

taken by GT6: suites test_first_evening_keys, test_talk_stays, test_w_watch_comes, test_one_truth, test_ws3_talk, 03:34 UTC. **What is not named here is free.**

test_first_evening_keys: all green on 73053e6a, FE2, FE3 and FE7 too (the watch in the street is answered now).

**test_talk_stays: 5 of 6.** ST5, in the hall: Marta stays, all ten rows and the hour are green (she moved 0.0 m); red is only the lens: it went 2.16 m once, at the first row (scene:row:pay), and its own word for why is **"turned"**: her face had been turned from the lens for longer than STOOD_IN_S (`_looks_away`, no one in the way). So the lens did what resident_talk.gd:472 tells it to. The row allows only "stood". For the lane: either the first picture is taken before she has turned to him (then it should wait for her), or "turned" belongs beside "stood" in the row. Not proved which.

**test_w_watch_comes: 8 of 9; WF4 is the same red as on a2af0c5b and c21eafd4** (one of the eight knows who burnt the granary and does not say so). 

**Corrected 04:05 UTC, with the run on Z's cbfbd58e without the menu beside it (0101_034831: 9 of 9, WF4 1 names him, 1 knows). It is not Orin, as I had guessed, it is Wendel Marsh.** Without the menu he says "Since you put the torch to the granary, a measure of grain is 48 coppers ...". That line is ValleyTalk._consequence_line, kind "deed_consequence". **Without the menu it is said 24 times in the run, with the menu not once, by anybody.** So the short first page leaves the whole kind out, and with it the only word that names him on that evening. valley_talk.gd still appends it, the same as before; it is lost after that, in the choosing of the first page.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_evening_keys | 73053e6a | pass | 275 | 6.9 | 0 |
| test_talk_stays | 73053e6a | **FAIL** rc=1 | 281 | 5.9 | 0 |
| test_w_watch_comes | 73053e6a | **FAIL** rc=1 | 136 | 4.9 | 0 |
| test_one_truth | 73053e6a | pass | 159 | 4.7 | 0 |
| test_ws3_talk | 73053e6a | pass | 40 | 3.5 | 0 |

**test_talk_stays** @ 73053e6a (rc=1, 281 s)
```
  [FAIL] ST5 :: in the hall Marta stays through 10 rows and an hour, and the lens keeps its place -- [true, true, true, 0.0, [["scene:row:pay", "turned", 2.164]], ["scene:row:pay", "scene:row:later", "scene:row:refuse", "scene:keep:wilkin_asked", "scene:row:who", "scene:row:look", "scene:row:bed", "flagon:room_no", "scene:row:go_late", "flagon:room"]]
TALK STAYS: FAIL (6 checks, 1 failed)
SUMMARY 0/0
```

**test_w_watch_comes** @ 73053e6a (rc=1, 136 s)
```
  [FAIL] [WF4] nobody praises the harvest, and he is named for it only by who knows it was he  -- 0 name him, 1 know
```
