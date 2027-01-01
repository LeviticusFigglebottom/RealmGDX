# Result 0101_030039_quests-zb_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-quests-p4 @ 6c633770; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 suites green, 1 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 1; leak or orphan lines: 0

**Taken by GT10, 03:14 UTC: test_own_past, test_hurt_on_the_way, test_compass_goal, test_talk_scenes.** What is not named here is free.
test_compass_goal: the red is one SCRIPT ERROR in the test itself, test_compass_goal.gd:144 (_sides_of_the_sky): it reads 'place' of a goal that has none.
Red once, not repeated, because the branch has moved on since: test_compass_goal.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_own_past | 6c633770 | pass | 662 | 5.4 | 0 |
| test_hurt_on_the_way | 6c633770 | pass | 173 | 4.7 | 0 |
| test_compass_goal | 6c633770 | **FAIL** rc=99 | 155 | 4.7 | 1 |
| test_talk_scenes | 6c633770 | pass | 183 | 6.0 | 0 |

**test_compass_goal** @ 6c633770 (rc=99, 155 s)
```
SCRIPT ERROR: Invalid access to property or key 'place' on a base object of type 'Dictionary'.
```
