# Result 1230_122044_creatures_gt3 (final, 12:36 UTC, by GT3)
- branch: claude/prod-creatures-b11-beasts @ 3a7d33c09; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_big_foe_camera: the two rows known on this branch, not from 3a7d33c097.** BC1 smuggler_queen and gaoler, hidden for a few looks with the lens at 0.8 m, from behind (rear2): the same two as on 9c58f0320e (GT11b). deep_serpent and den_mother, red on prod-creatures-b11 5c76941452 (GT13), are not red here. The suite is green on claude/prod-weapons-lens11 7842b0fe7b (GT11b). 0 SCRIPT ERROR, so this time it is the lens and the bodies themselves.

**test_creatures: 1318 of 1319; BAKED alone, KNOWN: the bake is behind its data** (33 of 149 animals, as on 9c58f0320e by GT11b and with 36 names on 7a0e9e44eb). It wants tools/creatures/bake_creatures.gd run and its files committed; I bake nothing. The row is green on Linux on 75c42e4c, so it is not this system.


3 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_big_foe_camera | **red** | 76 | 3.1 | 2 |
| test_creatures | **red** | 198 | 3.1 | 1 |
| test_every_script_loads | PASS | 152 | 3.2 | 2 |
| test_hero_framing | PASS | 2 | 0 | 1 |
| test_vault_warden_body | PASS | 47 | 3.1 | 0 |

test_big_foe_camera:
```
  [FAIL] BC1 :: smugglers x1.35 (smuggler_queen), 2.34 m, open: hidden 0 (chest to chest 5 of 36 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 210 free rear2 weapon_l 0.6 side -1 hidden at 0.8 m; free rear2 weapon_l 0.8 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side 0 hidden at 0.8 m; 
  [FAIL] BC1 :: rot_hulk x1.00 (gaoler), 2.55 m, open: hidden 1 (chest to chest 2 of 30 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 198 free rear2 weapon_l 0.6 side -1 hidden at 0.8 m; free rear2 weapon_l 0.8 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side -1 hidden at 0.8 m; looks up rear2 weapon_l 0.6 side -1 hidden at 0.8 m; 
```

test_creatures:
```
  [FAIL] BAKED :: every creature is baked from its present data - 149 baked, stale ["black_dog", "blight_hound", "boar", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "cow", "deer", "dire_boar", "dog", "fox", "goat", "hyena_spirit", "jaguar", "kelpie", "lion", "lynx", "lynx_young", "mammoth", "mammoth_revenant", "mammoth_young", "marsh_kelpie", "moor_hound", "otter", "pig"
```
