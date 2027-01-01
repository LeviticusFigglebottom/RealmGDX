# Result 0101_095724_quests-after4_gt6 (part, 4 to come, by GT6)
- branch: claude/prod-quests-after @ f2cd6525; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 4 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_first_evening_hall, test_orientation_live, test_one_truth, test_orientation_never_sticks, test_orientation_line, test_talk_scenes, 09:58 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_evening_hall | f2cd6525 | pass | 299 | 5.9 | 0 |
| test_orientation_live | f2cd6525 | **FAIL** rc=1 | 297 | 5.7 | 0 |

**test_orientation_live** @ f2cd6525 (rc=1, 297 s)
```
  [FAIL] OL1 after his promise she has a bed for him and a goodbye, and no small talk -- ["scene:keep:ways_marta", "flagon:room", "farewell"]
  [FAIL] OL9 refused: no aim, she calls no more, and her row stays -- [{ "first": ["scene:row:who", "scene:row:bed", "farewell"], "missing": "", "scene": "wilkin_marta", "last": ["scene:keep:ways_marta", "scene:keep:wilkin_after_all", "flagon:room", "farewell"] }, "waiting", [{ "id": "scene:keep:ways_marta", "label": "Who here could teach me something?" }, { "id": "scene:keep:wilkin_after_all", "label": "I\'ll look for Wilkin after all." }]]
TEST orientation_live FAIL (2)
```
