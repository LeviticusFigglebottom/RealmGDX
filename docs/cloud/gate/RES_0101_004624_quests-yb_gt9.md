# Result 0101_004624_quests-yb_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-quests-plant3-p4 @ 2f035b29; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 00:49 UTC: test_hurt_on_the_way.** What is not named here is free.

**The planted fault bites:** this is a branch of planted faults (plant3), and the new CALL row, and only that one, goes red, as it should. The gap found in 0101_002123_quests-vv_gt9 is closed.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_hurt_on_the_way | 2f035b29 | **FAIL** rc=1 | 144 | 4.7 | 0 |

**test_hurt_on_the_way** @ 2f035b29 (rc=1, 144 s)
```
  [FAIL] CALL his talk opens, and what he called is gone from the air -- @Label3D@2988:<Label3D#4301929898827>
```
