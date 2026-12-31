# Result 1231_214550_quests-cc_gt3 (part, 2 to come, 21:52 UTC, by GT3)
- branch: claude/prod-quests-p4 @ 76dd2bb5b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_take_over_anyone, test_take_over_servant.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_own_life_unasked and test_own_life_beggar are GT4's** (named in the same minute; not run here). Mine: test_take_over_lord, test_take_over_servant, test_take_over_anyone.

0 pass, 1 not; SCRIPT ERROR lines 2; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_take_over_lord | **red** | 162 | 4.4 | 2 |

test_take_over_lord:
```
SCRIPT ERROR: Invalid access to property or key 'pos' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'pos' on a base object of type 'Nil'.
CHECK FAIL TA09 a lord to the evening ["Juta of Selilmar", "my lady", 0]
TEST take_over_anyone FAIL (1 checks, 1 failed)
```
