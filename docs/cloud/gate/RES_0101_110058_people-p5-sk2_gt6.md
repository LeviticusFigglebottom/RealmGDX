# Result 0101_110058_people-p5-sk2_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-people-p5-sk @ 7b067c0c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

taken by GT6: suites test_orientation_live, test_n_family_e2e, test_wagon_and_boy, test_quest_where, test_talk_stays, 11:01 UTC. **What is not named here is free.**

**test_orientation_live on 7b067c0c: OL1 and OL9 red, the same two rows as on QUESTS' f2cd6525 (0101_095724):** SK's row `ways_marta`, "Who here could teach me something?", stands on Marta's page and the test asks for the page word by word. The line itself is whole, every other row green.

**test_wagon_and_boy on 7b067c0c: 14 green, WB9 red, the same as on 51622487 and explained there by GT4 (RES_0101_104049):** without a screen the boy has no body (`story_figure.gd:39`), so no camera can show his face; it says nothing of the game.
**test_n_family_e2e is green whole,** the row of the family in the spouse's talk and the fall in the camp with it.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_orientation_live | 7b067c0c | **FAIL** rc=1 | 259 | 5.6 | 0 |
| test_n_family_e2e | 7b067c0c | pass | 325 | 6.6 | 0 |
| test_wagon_and_boy | 7b067c0c | **FAIL** rc=1 | 187 | 5.4 | 0 |
| test_quest_where | 7b067c0c | pass | 142 | 5.0 | 0 |
| test_talk_stays | 7b067c0c | pass | 329 | 6.2 | 0 |

**test_orientation_live** @ 7b067c0c (rc=1, 259 s)
```
  [FAIL] OL1 after his promise she has a bed for him and a goodbye, and no small talk -- ["scene:keep:ways_marta", "flagon:room", "farewell"]
  [FAIL] OL9 refused: no aim, she calls no more, and her row stays -- [{ "first": ["scene:row:who", "scene:row:bed", "farewell"], "missing": "", "scene": "wilkin_marta", "last": ["scene:keep:ways_marta", "scene:keep:wilkin_after_all", "flagon:room", "farewell"] }, "waiting", [{ "id": "scene:keep:ways_marta", "label": "Who here could teach me something?" }, { "id": "scene:keep:wilkin_after_all", "label": "I\'ll look for Wilkin after all." }]]
TEST orientation_live FAIL (2)
```

**test_wagon_and_boy** @ 7b067c0c (rc=1, 187 s)
```
  [FAIL] WB9 behind his shut door his face is seen while he speaks -- [[true, false, 7], [true, false, 7]]
TEST wagon_and_boy FAIL (1)
```
