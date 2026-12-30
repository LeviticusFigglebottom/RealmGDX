# Result 1230_164336_ui-shouts5_gt3 (final, 17:01 UTC, by GT3)
- branch: claude/prod-ui-shouts @ 132b982d4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**132b982d46: three suites green; of killing_in_the_hall only the planted half of KH9 is red, so nothing of the game.** The plant should make the dead man's cry be heard; in this run his cry ("Orin: Somebody fetch the sergeant!") was made and never came on the screen while the test looked, so the plant did not bite. f6fdd9e78a changes just this row (it also asks whether the cry still waits its turn); GT6 and GT11b run that one, so I do not repeat this.

3 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 141 | 3.1 | 2 |
| test_killing_in_the_hall | **red** | 796 | 4.8 | 1 |
| test_room_words | PASS | 43 | 3.0 | 1 |
| test_toast_whole | PASS | 44 | 3.0 | 2 |

test_killing_in_the_hall:
```
FAIL KH9 PLANTED: the dead call: orin_forge  [[true, false, [[72057594037927938, "Orin: Somebody fetch the sergeant!"]], []]]
```
