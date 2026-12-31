# Result 1231_184211_weapons-p5d_gt8 (part, 1 to come, 19:29 UTC, by GT8)
- branch: claude/prod-weapons-p4@261547bb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_arms_worn | PASS | 0 | 47 | 0 | 0 |
| test_at_ease | PASS | 0 | 270 | 0 | 0 |
| test_bow_on_his_back | **FAIL** | 2 | 269 | 0 | 1 |
| test_gear_between_ticks | **FAIL** | 1 | 88 | 0 | 0 |

**test_arms_worn** (rc=0, 47 s)
```
```

**test_at_ease** (rc=0, 270 s)
```
```

**test_bow_on_his_back** (rc=2, 269 s)
```
  [FAIL] BB1 the shortbow lies at most 4.7 degrees off the shot (with the crossbow hung on him)
  [FAIL] BB2 the shortbow: he stands as with nothing hung on him, at most 6.2 degrees elsewhere (upper_arm_r, with the crossbow)
(tail)
       planted, the knife held, the longbow hung on him: 33 degrees astray
       planted, the knife held, the shortbow hung on him: 32 degrees astray
  [PASS] BB2 the knife: he stands as with nothing hung on him, at most 0.8 degrees elsewhere (torso, with the longbow)
  [PASS] BB3 planted, the first bow found on him: astray in 11 holds
  [PASS] BB5 the left arm was let off for a hilt at his hip in 2 of 56 looks, a quarter at most
BOW ON HIS BACK: 20 of 22
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_gear_between_ticks** (rc=1, 88 s)
```
  [FAIL] GT1 :: is dressed anew as he runs, arms_back: 4.3 cm off (Weapon_bastard_longsword)
  [FAIL] GT1 :: is dressed anew as he runs, shield_back: 4.3 cm off (Shield_heater_shield)
  [FAIL] GT1 :: is dressed anew as he runs, arms_hip: 4.3 cm off (Scabbard)
  [FAIL] GT1 :: is dressed anew as he runs, stow_hip: 4.3 cm off (Weapon_arming_sword)
  [FAIL] GT1 :: seen through his own eyes and back, arms_back: 4.2 cm off (Weapon_great_dane_axe)
  [FAIL] GT1 :: seen through his own eyes and back, shield_back: 4.2 cm off (Shield_heater_shield)
  [FAIL] GT1 :: seen through his own eyes and back, arms_hip: 4.2 cm off (Scabbard)
  [FAIL] GT1 :: seen through his own eyes and back, stow_hip: 4.2 cm off (Weapon_arming_sword)
```

**Taken by GT8, 18:46 UTC: test_gear_on_back, test_arms_worn, test_bow_on_his_back, test_at_ease, test_gear_between_ticks.** What is not named here is free.

**test_bow_on_his_back: old, not this commit's.** The shortbow with the crossbow hung on him (BB1 4.7 degrees, BB2 6.2 degrees): the same two rows with the same numbers are red on the base fab4e31a8e (GT7, RES_1231_182152_weapons-p5c_gt7). Green on 91e72bf5c (30 December), so it came with batch 11's join.

**test_gear_between_ticks: 8 of 33 red, the same eight rows as on 6333e78fd (GT7), 4.2 to 4.3 cm now against 4.5 there.** "His arms change" and "is set down elsewhere", red in p5b, are green here as they were there. This commit did not cure the two that are left: dressed anew as he runs, and seen through his own eyes and back; all four pieces are off by the same amount, so the whole set lags the body, not one piece.

