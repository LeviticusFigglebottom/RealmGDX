# Result 1231_214550_quests-cc_gt3 (FINAL, 22:00 UTC, by GT3)
- branch: claude/prod-quests-p4 @ 76dd2bb5b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_own_life_unasked and test_own_life_beggar are GT4's.** 

**test_take_over_lord and test_take_over_servant, red: the tests are behind the branch, the game is not shown to be at fault.** On the base fab4e31a8e the lord is green. Two reasons, one on top of the other:
1. **SCRIPT ERROR at test_take_over_anyone.gd:191:** among those one can speak to there is now "wilkin" (`placed`, at y 2.5, x 8198: shut in under the crag), who is no resident, so `agent(key)` is null and `_meet` breaks off. It should pass over candidates without an agent.
2. **With him passed over (MY_COPY_test_take_over_lord_skips_story_figures) the lord meets his four people, and they greet him word for word as on the base** ("The gods keep you, my lady. We pray for Juta by name ..."). TA09 stays red because `_card_words()` is empty: the page "Your Place" with its question is no longer put to one who takes over a life (0e5e60fb18 means it so). The row wants the name on that page.

By the way: a man shut in under the crag stands in the list of candidates for a talk on the town's square. With a reach of 2.5 m that does no harm here, but whoever walks that list meets him.

test_take_over_anyone: not run here; all three run on 6d6fbaf1a8, where the test has been changed (RES_1231_215741_quests-gg_gt3).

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
