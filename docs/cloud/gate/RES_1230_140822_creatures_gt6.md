# Result 1230_140822_creatures_gt6 (part, 4 to come, by GT6)
- branch: claude/prod-creatures-b13 @ c083df8d; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 1 red, 4 to come**; SCRIPT ERROR lines: 19; leak or orphan lines: 0

taken by GT6: suites test_wild_arts, test_wild_monsters, test_every_script_loads, test_rumours_model, test_country_rumours, test_rumours_journey, 14:09 UTC. **What is not named here is free.**

GT6 takes besides, 14:11 UTC: test_beast_warns; test_creature_voices; test_light_temper; .

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_wild_arts | c083df8d | **FAIL** rc=1 | 44 | 3.2 | 19 |
| test_wild_monsters | c083df8d | pass | 88 | 3.4 | 0 |
| test_every_script_loads | c083df8d | pass | 157 | 3.2 | 0 |
| test_rumours_model | c083df8d | pass | 46 | 3.2 | 0 |
| test_beast_warns | c083df8d | pass | 56 | 3.2 | 0 |

**test_wild_arts** @ c083df8d (rc=1, 44 s)
```
SCRIPT ERROR: Invalid assignment of property or key 'hp' with value of type 'float' on a base object of type 'Nil'.
FAIL WA1 from 45 m it calls and is not seen to (0 in 45 s)
SCRIPT ERROR: Invalid assignment of property or key 'hp' with value of type 'float' on a base object of type 'Nil'.
FAIL WA1 at 20 m it stands up and beckons, and does not come
SCRIPT ERROR: Invalid assignment of property or key 'hp' with value of type 'float' on a base object of type 'Nil'.
FAIL WA1 at 5 m it is on him
SCRIPT ERROR: Invalid assignment of property or key 'hp' with value of type 'float' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid assignment of property or key 'hp' with value of type 'float' on a base object of type 'Nil'.
FAIL WA1 planted: without its art it comes at 12 m like any other
SCRIPT ERROR: Invalid assignment of property or key 'hp' with value of type 'float' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid assignment of property or key 'hp' with value of type 'float' on a base object of type 'Nil'.
FAIL WA2 hard pressed they throw it, once ({ &"lay": 0.0, &"refused": 0, &"seen": 0, &"round": 0.0, "said": 0 })
FAIL WA2 whom the smoke hides cannot be locked on
FAIL WA2 one of them comes round behind him (0.00 rad off his facing)
SCRIPT ERROR: Invalid assignment of property or key 'hp' with value of type 'float' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid assignment of property or key 'hp' with value of type 'float' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid assignment of property or key 'hp' with value of type 'float' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid assignment of property or key 'hp' with value of type 'float' on a base object of type 'Nil'.
FAIL WA2 planted: without their art nobody is hidden, nobody comes round so far (0.00)
SCRIPT ERROR: Invalid access to property or key 'settlement_recs' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid assignment of property or key 'hp' with value of type 'float' on a base object of type 'Nil'.
FAIL WA3 he goes to the doors and knocks once at each, round the house too: []
FAIL WA3 where nobody is in he does not knock
SCRIPT ERROR: Invalid assignment of property or key 'hp' with value of type 'float' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'doing' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid assignment of property or key 'hp' with value of type 'float' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid assignment of property or key 'hp' with value of type 'float' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid assignment of property or key 'hp' with value of type 'float' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid assignment of property or key 'hp' with value of type 'float' on a base object of type 'Nil'.
FAIL WA4 the rain that comes over it ends it
WILD ARTS: FAILED (16 passed, 11 failed)
```
