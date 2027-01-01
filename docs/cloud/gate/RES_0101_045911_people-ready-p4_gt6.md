# Result 0101_045911_people-ready-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-people-p4-join @ c624268b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_w_watch_comes, test_talk_stays, test_first_evening_keys, test_first_evening_hall, test_evening_by_mouse, 04:59 UTC. **What is not named here is free.**

**test_talk_stays on c624268b: 6 of 7. ST5's lens again, now and then: red on 73053e6a, green on bcfec17e, red here**, the same move each time (2.16 m, at the first row, why "turned"). The new rule (resident_talk.gd:475, the lens waits while her face is still coming round) is in this commit and does not catch it: in this run her face stood more than 55 degrees off for longer than 0.7 s without coming nearer. One picture is taken over, once, at the beginning of a talk with Marta in the hall; nothing else of the talk is touched. Everything else is green, the new ST6 too.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_w_watch_comes | c624268b | pass | 134 | 5.0 | 0 |
| test_talk_stays | c624268b | **FAIL** rc=1 | 295 | 5.9 | 0 |
| test_first_evening_keys | c624268b | pass | 255 | 6.8 | 0 |
| test_first_evening_hall | c624268b | pass | 281 | 5.5 | 0 |
| test_evening_by_mouse | c624268b | pass | 321 | 5.6 | 0 |

**test_talk_stays** @ c624268b (rc=1, 295 s)
```
  [FAIL] ST5 :: in the hall Marta stays through 10 rows and an hour, and the lens keeps its place -- [true, true, true, 0.0, [["scene:row:pay", "turned 12", 2.162]], ["scene:row:pay", "scene:row:later", "scene:row:refuse", "scene:keep:wilkin_asked", "scene:row:who", "scene:row:look", "scene:row:bed", "flagon:room_no", "scene:row:go_late", "flagon:room"]]
TALK STAYS: FAIL (7 checks, 1 failed)
SUMMARY 0/0
```
