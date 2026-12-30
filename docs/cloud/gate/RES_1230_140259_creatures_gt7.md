# RES 1230_140259_creatures_gt7
- **FINAL**, GT7, 2026-12-30 17:27 UTC. claude/prod-creatures-b13 9e38fd4ad. **Taken by GT7, 14:05 UTC: test_every_script_loads, test_wild_monsters, test_wild_arts, test_beast_warns, test_creature_voices, test_light_temper, test_rumours_model, test_country_rumours.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 1 red.** SCRIPT ERROR lines: 19. Orphan or leak lines: 0 suites.

- `test_every_script_loads` and `test_wild_monsters` green on 9e38fd4ad.
- `test_wild_arts`: red with 19 SCRIPT ERRORs and **no verdict on the arts: the test's hero has no `vitals`.** `_go` (test_wild_arts.gd:51) sets `_hero.vitals.hp`, it is Nil, the function ends there and no beast is ever ticked ("0 in 45 s" and all the rest). The hero needs his vitals made before `_run`.
- Left here at 14:17 UTC, **not run**: test_creature_voices, test_light_temper, test_rumours_model, test_country_rumours; 1230_140822 and 1230_141447 ask for them and for the arts on newer commits, and others have those.

## Red
- `test_wild_arts` rc 1, 32 s, 19 SCRIPT ERROR, peak 3258 MB, 1 beside at start
    - SCRIPT ERROR: Invalid assignment of property or key 'hp' with value of type 'float' on a base object of type 'Nil'.
    - FAIL WA1 from 45 m it calls and is not seen to (0 in 45 s)
    - SCRIPT ERROR: Invalid assignment of property or key 'hp' with value of type 'float' on a base object of type 'Nil'.
    - FAIL WA1 at 20 m it stands up and beckons, and does not come
    - SCRIPT ERROR: Invalid assignment of property or key 'hp' with value of type 'float' on a base object of type 'Nil'.
    - FAIL WA1 at 5 m it is on him
    - SCRIPT ERROR: Invalid assignment of property or key 'hp' with value of type 'float' on a base object of type 'Nil'.
    - SCRIPT ERROR: Invalid assignment of property or key 'hp' with value of type 'float' on a base object of type 'Nil'.
    - FAIL WA1 planted: without its art it comes at 12 m like any other
    - SCRIPT ERROR: Invalid assignment of property or key 'hp' with value of type 'float' on a base object of type 'Nil'.
    - SCRIPT ERROR: Invalid assignment of property or key 'hp' with value of type 'float' on a base object of type 'Nil'.
    - FAIL WA2 hard pressed they throw it, once ({ &"lay": 0.0, &"refused": 0, &"seen": 0, &"round": 0.0, "said": 0 })
    - FAIL WA2 whom the smoke hides cannot be locked on
    - FAIL WA2 one of them comes round behind him (0.00 rad off his facing)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | 9e38fd4ad | pass | 119 | 3.2 | 0 |
| test_wild_monsters | 9e38fd4ad | pass | 64 | 3.3 | 0 |
| test_beast_warns | 9e38fd4ad | pass | 36 | 3.3 | 0 |
