# Result 1231_191349_quests-g_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-quests-p4 @ 13edd001; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_orientation_card_moves_on, test_own_past, 19:15 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_own_past | 13edd001 | **FAIL** rc=2 | 702 | 5.1 | 0 |

**test_own_past** @ 13edd001 (rc=2, 702 s)
```
  [FAIL] OP3 the row is on the page, and they do not begin with it -- [["scene:row:who", "scene:row:bed", "farewell"], "You\'re back. Sit down."]
  [FAIL] OP3 and their own page is there again -- ["scene:row:pay", "scene:row:later", "scene:row:refuse", "scene:row:how", "farewell"]
== own past: 2 FAILED ==
```
