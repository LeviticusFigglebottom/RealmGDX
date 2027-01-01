# Result 0101_114029_people-p5-sk3_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-people-p5-sk @ b42a4fa4; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **11 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 2; leak or orphan lines: 4

**Taken by GT9, 11:41 UTC: test_every_script_loads, test_talk_menu, test_talk_scenes, test_talk_stays, test_hamlet_play, test_hamlet_book, test_quest_where, test_own_past, test_wagon_and_boy, test_place_word, test_grammar_fixes, test_life_regard, test_talk_face.** What is not named here is free.

**test_wagon_and_boy: the test breaks off, nothing about the game.** Line 153 hands the boy a `VoxelRig` where `StoryFigure.rig` is a `CrowdRig` now (SCRIPT ERROR, 12:20 UTC); after that it only waits, so I ended it by hand after four minutes. GT4 found the same, and 3ccf3d68 on prod-people-p5-ready mends it (0101_122059).

**test_hamlet_play: every row of the game is green (HP1 to HP8); HP9 is red for a slip in the tests' own library.** hamlet_play_lib.gd:205 prints `a.speaker`; `SettlementCrowd.Agent` has no such property, it has `name`. Cure: `a.name` in that line. It is reached only when a stall or a cart stood between him and whom he wants, so the suite is red on some runs and green on others. The line came with d99280f3 and stands today on cloud-mq-join, cloud-sk-after and prod-people-p5-ready too; the same library serves test_hamlet_board, test_goal_deeds, test_w_day_enough_live and the errands by screen. (For MQ, whose file it is.)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | b42a4fa4 | pass | 154 | 3.8 | 0 |
| test_talk_menu | b42a4fa4 | pass | 520 | 6.7 | 0 |
| test_talk_scenes | b42a4fa4 | pass | 185 | 6.7 | 0 |
| test_talk_stays | b42a4fa4 | pass | 365 | 6.2 | 0 |
| test_hamlet_play | b42a4fa4 | **FAIL** rc=1 | 1322 | 6.6 | 1 |
| test_hamlet_book | b42a4fa4 | pass | 225 | 3.8 | 0 |
| test_quest_where | b42a4fa4 | pass | 157 | 5.0 | 0 |
| test_own_past | b42a4fa4 | pass | 737 | 5.6 | 0 |
| test_wagon_and_boy | b42a4fa4 | **FAIL** rc=-15 | 263 | 5.0 | 1 |
| test_place_word | b42a4fa4 | pass | 44 | 3.6 | 0 |
| test_grammar_fixes | b42a4fa4 | pass | 54 | 3.7 | 0 |
| test_life_regard | b42a4fa4 | pass | 957 | 5.7 | 0 |
| test_talk_face | b42a4fa4 | pass | 46 | 3.8 | 0 |

**test_hamlet_play** @ b42a4fa4 (rc=1, 1322 s)
```
SCRIPT ERROR: Invalid access to property or key 'speaker' on a base object of type 'RefCounted (Agent)'.
FAIL HP9 no SCRIPT ERROR  [["hamlet_play_lib.gd:205 talk_with Invalid access to property or key \'speaker\' on a base object of type \'RefCounted (Agent)\'. "]]
HAMLET PLAY seed 5: 1 FAILED
SUMMARY 14/15
```

**test_wagon_and_boy** @ b42a4fa4 (rc=-15, 263 s)
```
SCRIPT ERROR: Invalid assignment of property or key 'rig' with value of type 'Node3D (VoxelRig)' on a base object of type 'Node3D (StoryFigure)'.
```
