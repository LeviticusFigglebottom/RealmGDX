# Result 1231_201448_quests-l_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-quests-p4 @ 1b6a1fd8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_orientation_save_and_multislot, test_martas_room, 20:15 UTC. **What is not named here is free.**

test_martas_room had not begun and runs on the newest 09495613 (1231_204919_quests-p).

**test_martas_room on 09495613: 6 of 7, MR4 red; a player would meet it.** In the village, by day and at seven in the evening, Marta's page has two rows only, `scene:row:who` and `farewell`: her scene about the boy takes the whole page, and **the row to ask for a room is not on it**. The night itself still works: the test sends the choice without a row to press, 7 coppers are paid (123 to 116) and he sleeps. By keys or mouse nobody could choose it there and then.
- In the Flagon all is well (price, hour, too light a purse, the price paid once: MR1 to MR3, MR5, MR6 green).
- It is of the same kind as `drive.debt` in test_own_past (RES_1231_191349_quests-g_gt6): Marta's own scene pushes other rows off her page.
- Is it meant that she speaks of nothing but the boy until he has asked who that is? Then the test should go through `who` first. Green on 5ac03a81 (people's branch, without this line). One run.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_orientation_save_and_multislot | 1b6a1fd8 | pass | 70 | 3.5 | 0 |
| test_martas_room | 09495613 | **FAIL** rc=1 | 165 | 6.3 | 0 |

**test_martas_room** @ 09495613 (rc=1, 165 s)
```
  [FAIL] MR4 :: in the village the same word and the same night -- [72057594037927937, ["scene:row:who", "farewell"], ["scene:row:who", "farewell"], 123, 116]
MARTAS ROOM: FAIL (7 checks, 1 failed)
```
