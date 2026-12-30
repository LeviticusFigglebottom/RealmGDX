# Result 1230_102930_creatures_gt11b (part, 2 to come, 10:43 UTC, by GT11's second session)
- branch: claude/prod-creatures-b11-beasts @ 9c58f0320e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **9 pass, 3 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 10:30 UTC: the suites named here; what nobody has named is free.

Still to come: test_big_foe_camera, test_creatures

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_big_foe_camera | 9c58f0320e | RED | 52 | 3.1 | 0 | 0 | 2 |
| test_big_foe_camera~on_z-r29_8622dc8d | 8622dc8d71 | no such suite on this commit |  |  |  |  |  |
| test_beast_hunt | 9c58f0320e | pass | 84 | 3.8 | 0 | 0 | 2 |
| test_db_boss_bodies | 9c58f0320e | pass | 50 | 3.1 | 0 | 0 | 2 |
| test_db_bosses_unit | 9c58f0320e | pass | 41 | 3.2 | 0 | 0 | 2 |
| test_creatures | 9c58f0320e | RED | 140 | 3.1 | 0 | 2 | 2 |
| test_db_loot_rules | 9c58f0320e | pass | 33 | 3.2 | 0 | 0 | 2 |
| test_dungeon_roost | 9c58f0320e | pass | 98 | 3.9 | 0 | 0 | 2 |
| test_every_script_loads | 9c58f0320e | pass | 125 | 3.2 | 0 | 0 | 2 |
| test_roost_beast | 9c58f0320e | pass | 75 | 3.7 | 0 | 0 | 2 |
| test_db_trophy | 9c58f0320e | pass | 187 | 3.8 | 0 | 0 | 2 |
| test_wild_monsters | 9c58f0320e | pass | 68 | 3.2 | 0 | 0 | 2 |

### test_big_foe_camera, run 1: RED (exit 2)
```
[FAIL] BC1 :: smugglers x1.35 (smuggler_queen), 2.34 m, open: hidden 0 (chest to chest 5 of 36 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 210 free rear2 weapon_l 0.6 side -1 hidden at 0.8 m; free rear2 weapon_l 0.8 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side 0 hidden at 0.8 m;
[FAIL] BC1 :: rot_hulk x1.00 (gaoler), 2.55 m, open: hidden 1 (chest to chest 2 of 30 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 198 free rear2 weapon_l 0.6 side -1 hidden at 0.8 m; free rear2 weapon_l 0.8 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side -1 hidden at 0.8 m; looks up rear2 weapon_l 0.6 side -1 hidden at 0.8 m;
--- last lines
  [PASS] BC3 :: before a man: boom, shoulder, turn [4.0, 0.7, 0.3], as before [4.0, 0.7, 0.3]
  [PASS] BC4 :: a wall 2.1 m behind him: the lens 0.26 m before it, arm 4.51 (free 5.40)
  [PASS] BC5 :: he is gone: 1.00, then 0.00, turn 0.00
BIG FOE CAMERA: 14 checks, 2 failed
```

### test_creatures, run 1: RED (exit 1)
```
[FAIL] BAKED :: every creature is baked from its present data - 149 baked, stale ["black_dog", "blight_hound", "boar", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "cow", "deer", "dire_boar", "dog", "fox", "goat", "hyena_spirit", "jaguar", "kelpie", "lion", "lynx", "lynx_young", "mammoth", "mammoth_revenant", "mammoth_young", "marsh_kelpie", "moor_hound", "otter", "pig", 
--- last lines
  [PASS] BACK :: a horse at -0.8 m/s, turning 0.4: its planted feet stay where they are - a foot on the ground goes 0.05 m/s over it
  [PASS] BACK :: feet stepping the wrong way are seen - 1.60 m/s
  [PASS] ORPHANS :: no orphan nodes - orphans=0
SUMMARY 1318/1319
```
