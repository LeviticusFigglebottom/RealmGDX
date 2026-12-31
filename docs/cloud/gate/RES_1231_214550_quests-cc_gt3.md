# Result 1231_214550_quests-cc_gt3 (part, 1 to come, 21:59 UTC, by GT3)
- branch: claude/prod-quests-p4 @ 76dd2bb5b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_take_over_anyone.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_own_life_unasked and test_own_life_beggar are GT4's** (named in the same minute; not run here). Mine: test_take_over_lord, test_take_over_servant, test_take_over_anyone.

1 pass, 3 not; SCRIPT ERROR lines 3; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| MY_COPY_test_take_over_lord_skips_story_figures | **red** | 152 | 4.4 | 2 |
| test_take_over_lord | **red** | 162 | 4.4 | 2 |
| test_take_over_lord.base_fab4e31a8 | PASS | 158 | 4.5 | 2 |
| test_take_over_servant | **red** | 157 | 4.4 | 2 |

MY_COPY_test_take_over_lord_skips_story_figures:
```
CHECK FAIL TA09 a lord to the evening ["Juta of Selilmar", "my lady", 4]
TEST take_over_anyone FAIL (1 checks, 1 failed)
```

test_take_over_lord:
```
SCRIPT ERROR: Invalid access to property or key 'pos' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'pos' on a base object of type 'Nil'.
CHECK FAIL TA09 a lord to the evening ["Juta of Selilmar", "my lady", 0]
TEST take_over_anyone FAIL (1 checks, 1 failed)
```

test_take_over_servant:
```
SCRIPT ERROR: Invalid access to property or key 'pos' on a base object of type 'Nil'.
CHECK FAIL TA10 a servant, his house and his own people [{ "id": 108777518040796525, "name": "Bertha of Belifell", "role": "laborer", "role_word": "servant in the house of Edda of Noristead", "age": 49, "leanings": "open-handed and slow to anger", "office": 0, "station": "servant", "size": 6, "sex": "f", "common": { "household": 144115188075864562, "member": 0 }, "master": "Edda of Noristead" }, {
TEST take_over_anyone FAIL (1 checks, 1 failed)
```
