# RES 1229_181704_weapons_gt7
- **FINAL**, GT7, 2026-12-30 11:36 UTC. claude/prod-weapons-r29 e642390ab. **Taken by GT7, 18:17 UTC: test_wind_mercy_lock, test_blood, test_bow_draw, test_fight_by_keys, test_combat_rules, test_combat_profiles, test_projectile_aim, test_shot_as_drawn, test_sk_finesse, test_near_miss, test_bout_and_guard, test_wild_hunt_journey.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **11 green, 6 red.** SCRIPT ERROR lines: 11. Orphan or leak lines: 5 suites.

- **A fault of the game, new on this branch: no blow and no arrow lands on a training post any more.** `valley_combat_encounters.gd:1210` and `:1425` (both new in e642390ab) read `tgt["state"] == "floored"`, but the three straw men (`dummy_timber`, `dummy_mail`, `dummy_plate`, :355 on) are Dictionaries without a `state`: SCRIPT ERROR and the function ends, 11 times in `test_sk_finesse` (melee over dungeon_fight.gd:356, arrows over register_projectile_hit). For a player: Ser Aldric's yard does nothing and gives no practice. Mend: `String(tgt.get("state", ""))` and `String(target.get("state", ""))`. **Proved: with only those two words changed FIN1, FIN2, FIN5 and FIN7 are green and no SCRIPT ERROR is left** (`test_sk_finesse:repaired`).
- FIN4 of the same suite is older: red with the same words on 86ae59887d (`:base_zf`), where every other row is green.
- FIN9 (Far Whistle, Long Stride) is red on e642390ab, with the mend too ("rider_speed 1.00, top 0.00 m/s": she was called and he did not get to ride), and green on 86ae59887d. **Green on fed5ee5cde as well (`:base_gem`), so it comes from this branch, and it is not the straw men: red in both runs here, with the mend and without.** Cause not looked for.
- `test_wild_hunt_journey` HJ6: he shot the deer dead with one arrow and the ground is one short; of the row's conditions only `heard1 == 0` is not in its printed words, so the deer must have heard him on the stalk (at 13 m). Run again here (`:again`) and on 86ae59887d (`:base_zf`).
- `test_wild_hunt_journey`: green when run again on the same sha (381 s), so HJ6 turns from run to run (whether the deer hears him); and the same red came on 86ae59887d (`:base_zf`): old, and not this branch's.

## Red
- `test_sk_finesse` rc 1, 327 s, 11 SCRIPT ERROR, peak 4938 MB, 1 beside at start
    - SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
    - SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
    - SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
    - FAIL FIN1 dagger blows on the timber post raise short blades (weapon_hit:short)  [hits 0 xp 0.0 -> 0.0 level 0]
    - SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
    - SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
    - SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
    - FAIL FIN2 an arrow loosed with the attack key strikes the post and raises the bow (weapon_hit:ranged)  [xp 0.0 -> 0.0 use  shot 32.6666666666667]
    - SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
    - FAIL FIN4 planted fault (no riding perk): from 232 m the whistle is not heard; ridden, she ran at x1.00  [mode idle toast 'Bramble is too far away to hear you. Maud's lads at Harrow's Stable fetch strays, and so does any town's ostler.']
    - SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
    - SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
    - FAIL FIN5 planted fault (no perk): a dagger stab 75 degrees off the post's back is a plain blow; the arrow's speed, damage at its draw and head shot are the table's  [front 0.0 side 0.0 backstab=false; arrow draw 0.33 speed 32.67 dmg 13.1 ap 0.25 head x1.50]
    - SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
- `test_sk_finesse:base_zf` rc 1, 359 s, 0 SCRIPT ERROR, peak 4647 MB, 1 beside at start
    - FAIL FIN4 planted fault (no riding perk): from 232 m the whistle is not heard; ridden, she ran at x1.00  [mode idle toast 'Bramble is too far away to hear you. Maud's lads at Harrow's Stable fetch strays, and so does any town's ostler.']
- `test_sk_finesse:repaired` rc 1, 377 s, 0 SCRIPT ERROR, peak 5019 MB, 1 beside at start
    - FAIL FIN4 planted fault (no riding perk): from 232 m the whistle is not heard; ridden, she ran at x1.00  [mode idle toast 'Bramble is too far away to hear you. Maud's lads at Harrow's Stable fetch strays, and so does any town's ostler.']
    - FAIL FIN9 Far Whistle: from 232 m she hears and sets off toward him; Long Stride: ridden she runs at x1.12; Easy on Her (1b, not chosen) leaves her wind x1.0; off the saddle x1.0  [called=true arrived=false in 60.0 s; rider_speed 1.00 drain 1.00; top 12.42 -> 0.00 m/s]
- `test_sk_finesse:base_gem` rc 1, 373 s, 0 SCRIPT ERROR, peak 4862 MB, 1 beside at start
    - FAIL FIN4 planted fault (no riding perk): from 232 m the whistle is not heard; ridden, she ran at x1.00  [mode idle toast 'Bramble is too far away to hear you. Maud's lads at Harrow's Stable fetch strays, and so does any town's ostler.']
- `test_wild_hunt_journey` rc 1, 401 s, 0 SCRIPT ERROR, peak 4895 MB, 1 beside at start
    - FAIL HJ6 stalked by keys, shot with the bow in hand; the ground is one short  [recurve_bow, 1 shots, from 13 m; 10.03 -> 9.03; last hit { "id": 1099511628352, "species": "deer", "cost": 59.6, "dead": true }]
- `test_wild_hunt_journey:base_zf` rc 1, 413 s, 0 SCRIPT ERROR, peak 4710 MB, 1 beside at start
    - FAIL HJ6 stalked by keys, shot with the bow in hand; the ground is one short  [recurve_bow, 1 shots, from 14 m; 10.03 -> 9.03; last hit { "id": 1099511628352, "species": "deer", "cost": 59.6, "dead": true }]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_blood | e642390ab | pass | 40 | 3.3 | 0 |
| test_wind_mercy_lock | e642390ab | pass | 98 | 3.3 | 0 |
| test_bow_draw | e642390ab | pass | 72 | 3.6 | 0 |
| test_combat_rules | e642390ab | pass | 38 | 3.3 | 0 |
| test_fight_by_keys | e642390ab | pass | 78 | 5.2 | 0 |
| test_combat_profiles | e642390ab | pass | 40 | 3.3 | 0 |
| test_projectile_aim | e642390ab | pass | 44 | 3.3 | 0 |
| test_shot_as_drawn | e642390ab | pass | 287 | 4.9 | 0 |
| test_near_miss | e642390ab | pass | 195 | 4.6 | 0 |
| test_bout_and_guard | e642390ab | pass | 205 | 4.8 | 0 |
| test_wild_hunt_journey -- again | e642390ab | pass | 381 | 4.8 | 0 |
