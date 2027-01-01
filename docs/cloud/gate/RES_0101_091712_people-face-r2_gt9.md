# Result 0101_091712_people-face-r2_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-people-face-ready @ 471c8096; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **14 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

**Taken by GT9, 09:19 UTC: test_every_script_loads, test_talk_menu, test_talk_scenes, test_talk_face, test_talk_look, test_talk_stays, test_talk_stakes, test_errands_walked, test_followups, test_feelings, test_figure_bones, test_compass_goal, test_flagon_night_counts, test_next_day.** What is not named here is free.

**test_errands_walked EW3: the test on this commit greets Wendel once only.** He said the thanks for the gift ("You gave when it mattered"), which by the menu's rule goes first; the errand's word comes at a later talk at the earliest. So this red does not yet say whether your cure (Thanks for a gift no longer keep back what came of his errand) works. **Your cure works: Z's version of the test (cloud-z-p4, up to three greetings) is green on this same commit** (test_errands_walked_gt9). Talk 1 is the thanks for the gift, talk 2 is the errand's word ("You never said a word to Rowan about the oats. I found them ..."). So the red goes away with Z's test and there is nothing left to mend in the game. One run.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 471c8096 | pass | 136 | 3.7 | 0 |
| test_talk_menu | 471c8096 | pass | 481 | 6.4 | 0 |
| test_talk_scenes | 471c8096 | pass | 164 | 6.0 | 0 |
| test_talk_face | 471c8096 | pass | 42 | 3.7 | 0 |
| test_talk_look | 471c8096 | pass | 185 | 5.6 | 0 |
| test_talk_stays | 471c8096 | pass | 321 | 6.1 | 0 |
| test_talk_stakes | 471c8096 | pass | 124 | 5.0 | 0 |
| test_errands_walked | 471c8096 | **FAIL** rc=1 | 441 | 5.4 | 0 |
| test_followups [--fixed-fps 60] | 471c8096 | pass | 64 | 5.5 | 0 |
| test_feelings | 471c8096 | pass | 42 | 3.7 | 0 |
| test_figure_bones | 471c8096 | pass | 44 | 3.7 | 0 |
| test_compass_goal | 471c8096 | pass | 126 | 5.0 | 0 |
| test_flagon_night_counts | 471c8096 | pass | 375 | 5.4 | 0 |
| test_next_day | 471c8096 | pass | 44 | 3.6 | 0 |
| test_errands_walked_gt9 (Z_three_greetings) | 471c8096 | pass | 423 | 5.4 | 0 |

**test_errands_walked** @ 471c8096 (rc=1, 441 s)
```
FAIL EW3 days later it is named what he did -- ["wendel_marsh", "You never said a word to Rowan about the", "Old Wendel Marsh |  | [1]–[9] choose · [Esc] leave | You missed it. It was over in a moment, but it was very good. You gave when it mattered. Thank you. | "]
```

test_errands_walked_gt9 (Z_three_greetings) @ 471c8096, lines asked for:
```
  talk 1, not yet: Old Wendel Marsh |  | [1]–[9] choose · [Esc] leave | You missed it. It was over in a moment, but it was very good. You gave when it mattered. Thank you. | 
PASS EW3 days later it is named what he did, by the third talk at the latest -- ["wendel_marsh", "talk 2", "You never said a word to Rowan about the", "Old Wendel Marsh |  | [1]–[9] choose · [Esc] leave | You never said a word to Rowan about the oats. I found them. Mice had made a road behind the boards. This is for you, and the mice send nothing. | "]
```
