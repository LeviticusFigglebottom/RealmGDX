# Result 1231_214550_quests-cc_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-quests-p4 @ 76dd2bb5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_martas_room, test_own_past, 21:46 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_martas_room | 76dd2bb5 | **FAIL** rc=1 | 138 | 6.2 | 0 |

**test_martas_room** @ 76dd2bb5 (rc=1, 138 s)
```
  [FAIL] MR4 :: in the village the same word and the same night -- [72057594037927937, ["scene:row:who", "scene:row:bed", "farewell"], ["scene:row:who", "scene:row:bed", "farewell"], 123, 116]
MARTAS ROOM: FAIL (7 checks, 1 failed)
```
