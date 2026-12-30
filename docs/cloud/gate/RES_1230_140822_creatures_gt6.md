# Result 1230_140822_creatures_gt6 (complete, by GT6)
- branch: claude/prod-creatures-b13 @ c083df8d; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **8 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 19; leak or orphan lines: 1

taken by GT6: suites test_wild_arts, test_wild_monsters, test_every_script_loads, test_rumours_model, test_country_rumours, test_rumours_journey, 14:09 UTC. **What is not named here is free.**

GT6 takes besides, 14:11 UTC: test_beast_warns; test_creature_voices; test_light_temper; .

**test_wild_arts: the eight red rows are the test's, all but a few.** test_wild_arts.gd:52 sets `_hero.vitals.hp`, but the hero has no vitals there (the property `hp` in the line above asks `if vitals`), so `_go` stops at its first step each time and nothing moves: 19 SCRIPT ERRORs. In a copy with one line more (`if _hero.vitals != null:`) it is **26 green, 3 red**, and these three are worth reading:
- WA2 one of them comes round behind him: 0.00 rad off his facing. And its planted row: without their art they come round 2.48. It looks as if the two were the wrong way round, or the art keeps them from going round.
- WA3 he goes to the doors and knocks once at each, round the house too: only one knock, at (36.7, 0.0, 0.0).
- One SCRIPT ERROR is left, in the game's code and not in the test: `WildMonsters._doors`, wild_monsters.gd:279, asks `settlement_recs` of a region that is Nil (the test's world has none; a journey without the open country has none either, not tried).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_wild_arts | c083df8d | **FAIL** rc=1 | 44 | 3.2 | 19 |
| test_wild_monsters | c083df8d | pass | 88 | 3.4 | 0 |
| test_every_script_loads | c083df8d | pass | 157 | 3.2 | 0 |
| test_rumours_model | c083df8d | pass | 46 | 3.2 | 0 |
| test_country_rumours | c083df8d | pass | 165 | 4.5 | 0 |
| test_rumours_journey | c083df8d | pass | 524 | 5.1 | 0 |
| test_beast_warns | c083df8d | pass | 56 | 3.2 | 0 |
| test_creature_voices | c083df8d | pass | 153 | 4.5 | 0 |
| test_light_temper | c083df8d | pass | 108 | 3.7 | 0 |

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
