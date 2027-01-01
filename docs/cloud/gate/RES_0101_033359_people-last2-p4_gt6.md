# Result 0101_033359_people-last2-p4_gt6 (part, 3 to come, by GT6)
- branch: claude/prod-people-p4-join @ 73053e6a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_first_evening_keys, test_talk_stays, test_w_watch_comes, test_one_truth, test_ws3_talk, 03:34 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_evening_keys | 73053e6a | pass | 275 | 6.9 | 0 |
| test_talk_stays | 73053e6a | **FAIL** rc=1 | 281 | 5.9 | 0 |

**test_talk_stays** @ 73053e6a (rc=1, 281 s)
```
  [FAIL] ST5 :: in the hall Marta stays through 10 rows and an hour, and the lens keeps its place -- [true, true, true, 0.0, [["scene:row:pay", "turned", 2.164]], ["scene:row:pay", "scene:row:later", "scene:row:refuse", "scene:keep:wilkin_asked", "scene:row:who", "scene:row:look", "scene:row:bed", "flagon:room_no", "scene:row:go_late", "flagon:room"]]
TALK STAYS: FAIL (6 checks, 1 failed)
SUMMARY 0/0
```
