# Result 1231_193103_weapons-p5f_gt8 (part, 2 to come, 20:04 UTC, by GT8)
- branch: claude/prod-weapons-p4@a807e7a7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_arms_worn | PASS | 0 | 71 | 0 | 0 |
| test_bow_on_his_back | **FAIL** | 2 | 260 | 0 | 1 |
| test_every_script_loads | PASS | 0 | 169 | 0 | 0 |
| test_gear_between_ticks | PASS | 0 | 78 | 0 | 0 |

**test_arms_worn** (rc=0, 71 s)
```
```

**test_bow_on_his_back** (rc=2, 260 s)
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

**test_every_script_loads** (rc=0, 169 s)
```
```

**test_gear_between_ticks** (rc=0, 78 s)
```
```

**Taken by GT8, 19:34 UTC: test_gear_on_back, test_gear_between_ticks, test_bow_on_his_back, test_shot_as_drawn, test_arms_worn, test_every_script_loads.** What is not named here is free.

**test_bow_on_his_back: the new line does nothing for this row.** The shortbow with the crossbow behind him stands at BB1 4.7 and BB2 6.2 degrees (upper_arm_r), the same numbers to the digit as on 261547bb and on fab4e31a8e. So either `_string_w` is 0 (or late) in this hold when the push from the back is worked out, or the 6 degrees come from another place than `want *= 1.0 - _string_w` (voxel_rig.gd 1938). Not probed. All other bows and arms of the suite are green.

**test_gear_between_ticks: green now** (8 red on 261547bb): carries_anew cured "dressed anew" and "seen through his own eyes and back".

