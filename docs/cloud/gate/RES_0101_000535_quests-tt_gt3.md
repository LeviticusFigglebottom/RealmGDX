# Result 0101_000535_quests-tt_gt3 (part, 1 to come, 00:20 UTC, by GT3)
- branch: claude/prod-quests-dungeons-trial6-p4 @ be69cf8a4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_orientation_live.trial.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**The sha asked for is not the join.** be69cf8a42 is a commit of the quests branch from before the merge: it has no howe_keeper.gd and nothing of DUNGEONS. The trial itself is the branch's tip 5bfa954e2 ("Trial: the first line with dungeons"), which has both. This page is for be69cf8a42 as asked; GT3 runs the suite on 5bfa954e2 too, as `test_orientation_live.trial`.

On be69cf8a42 the one SCRIPT ERROR (valley_fireside.gd:80) is the one of RES_1231_233507_quests-ss_gt3: the OL11 row "not the buyer's" is green without having compared the buyer.

1 pass, 0 not; SCRIPT ERROR lines 1; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_orientation_live | PASS | 363 | 4.8 | 1 |

test_orientation_live:
```
SCRIPT ERROR: Cannot call method 'get_script_constant_map' on a null value.
```
