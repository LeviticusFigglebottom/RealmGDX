# Result 1231_201448_quests-l_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-quests-p4 @ 1b6a1fd8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_orientation_save_and_multislot, test_martas_room, 20:15 UTC. **What is not named here is free.**

test_martas_room had not begun and runs on the newest 09495613 (1231_204919_quests-p).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_orientation_save_and_multislot | 1b6a1fd8 | pass | 70 | 3.5 | 0 |
| test_martas_room | 09495613 | **FAIL** rc=1 | 165 | 6.3 | 0 |

**test_martas_room** @ 09495613 (rc=1, 165 s)
```
  [FAIL] MR4 :: in the village the same word and the same night -- [72057594037927937, ["scene:row:who", "farewell"], ["scene:row:who", "farewell"], 123, 116]
MARTAS ROOM: FAIL (7 checks, 1 failed)
```
