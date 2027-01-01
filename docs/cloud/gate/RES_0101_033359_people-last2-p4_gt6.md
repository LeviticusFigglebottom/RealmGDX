# Result 0101_033359_people-last2-p4_gt6 (part, 2 to come, by GT6)
- branch: claude/prod-people-p4-join @ 73053e6a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_first_evening_keys, test_talk_stays, test_w_watch_comes, test_one_truth, test_ws3_talk, 03:34 UTC. **What is not named here is free.**

test_first_evening_keys: all green on 73053e6a, FE2, FE3 and FE7 too (the watch in the street is answered now).

**test_talk_stays: 5 of 6.** ST5, in the hall: Marta stays, all ten rows and the hour are green (she moved 0.0 m); red is only the lens: it went 2.16 m once, at the first row (scene:row:pay), and its own word for why is **"turned"**: her face had been turned from the lens for longer than STOOD_IN_S (`_looks_away`, no one in the way). So the lens did what resident_talk.gd:472 tells it to. The row allows only "stood". For the lane: either the first picture is taken before she has turned to him (then it should wait for her), or "turned" belongs beside "stood" in the row. Not proved which.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_evening_keys | 73053e6a | pass | 275 | 6.9 | 0 |
| test_talk_stays | 73053e6a | **FAIL** rc=1 | 281 | 5.9 | 0 |
| test_w_watch_comes | 73053e6a | **FAIL** rc=1 | 136 | 4.9 | 0 |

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
