# Result 1231_211704_quests-s_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-quests-p4 @ 7c55e52c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_martas_room, test_orientation_card_moves_on, 21:19 UTC. **What is not named here is free.**

**test_martas_room on 7c55e52c: 6 of 7, MR4 red, the same as on 09495613 to the last number.** In the village her page still has `scene:row:who` and `farewell` only; the row to ask for a room is not there, at three in the afternoon or at seven in the evening. The test sends the choice all the same, he pays 7 and sleeps. What it means for a player, and the question whether it is meant so, stands in RES_1231_201448_quests-l_gt6.md. The three later commits of the branch (up to 27736274) do not name it.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_martas_room | 7c55e52c | **FAIL** rc=1 | 148 | 6.1 | 0 |
| test_orientation_card_moves_on | 7c55e52c | pass | 187 | 4.9 | 0 |

**test_martas_room** @ 7c55e52c (rc=1, 148 s)
```
  [FAIL] MR4 :: in the village the same word and the same night -- [72057594037927937, ["scene:row:who", "farewell"], ["scene:row:who", "farewell"], 123, 116]
MARTAS ROOM: FAIL (7 checks, 1 failed)
```
