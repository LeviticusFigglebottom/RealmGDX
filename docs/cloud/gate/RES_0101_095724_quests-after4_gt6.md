# Result 0101_095724_quests-after4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-quests-after @ f2cd6525; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_first_evening_hall, test_orientation_live, test_one_truth, test_orientation_never_sticks, test_orientation_line, test_talk_scenes, 09:58 UTC. **What is not named here is free.**

**test_orientation_live on f2cd6525: two rows red, by SK's new row and not by the line.** Since the join with cloud-sk-after Marta keeps one row more: `scene:keep:ways_marta`, "Who here could teach me something?". The line runs whole from her first word to the fire (every other row green), but OL1 and OL9 ask for her page word by word:
- OL1, after his promise: she has now [the teachers' row, a bed, goodbye], the test wants [a bed, goodbye], "and no small talk";
- OL9, after he has refused: her kept rows are now two (the teachers, "I'll look for Wilkin after all."), the test wants the second alone.
To be decided by QUESTS and SK: shall the question after teachers stand there already in the first evening, beside the bed, while Wilkin is out on the crag? If yes, the two rows of the test take it in; if no, `ways_marta` waits for the end of the line.
It is SK's on purpose (`valley_ways.gd`, and 89ccb85866 has taught three neighbours' tests the row, test_first_evening_hall among them, green here): test_orientation_live was left out of those.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_evening_hall | f2cd6525 | pass | 299 | 5.9 | 0 |
| test_orientation_live | f2cd6525 | **FAIL** rc=1 | 297 | 5.7 | 0 |
| test_one_truth | f2cd6525 | pass | 171 | 5.3 | 0 |
| test_orientation_never_sticks | f2cd6525 | pass | 40 | 3.8 | 0 |
| test_orientation_line | f2cd6525 | pass | 42 | 3.8 | 0 |
| test_talk_scenes | f2cd6525 | pass | 173 | 6.3 | 0 |

**test_orientation_live** @ f2cd6525 (rc=1, 297 s)
```
  [FAIL] OL1 after his promise she has a bed for him and a goodbye, and no small talk -- ["scene:keep:ways_marta", "flagon:room", "farewell"]
  [FAIL] OL9 refused: no aim, she calls no more, and her row stays -- [{ "first": ["scene:row:who", "scene:row:bed", "farewell"], "missing": "", "scene": "wilkin_marta", "last": ["scene:keep:ways_marta", "scene:keep:wilkin_after_all", "flagon:room", "farewell"] }, "waiting", [{ "id": "scene:keep:ways_marta", "label": "Who here could teach me something?" }, { "id": "scene:keep:wilkin_after_all", "label": "I\'ll look for Wilkin after all." }]]
TEST orientation_live FAIL (2)
```
