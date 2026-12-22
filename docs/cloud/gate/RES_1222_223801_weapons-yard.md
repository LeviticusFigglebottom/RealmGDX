# Result 1222_223801_weapons-yard (final)
- branch: claude/fix-yard-spell @ 539f9d43; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 10 pass, 1 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 6 runs, 366 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| data_tools | PASS | 540 | 1.0 |  |
| test_bout_and_guard | PASS | 128 | 2.4 |  |
| test_orientation_line | PASS | 30 | 1.2 |  |
| test_orientation_live | PASS | 206 | 3.9 |  |
| test_overhaul_p6b_live_combat | **FAIL** (exit 1) | 96 | 4.7 |  |
| test_projectile_aim | PASS | 4 | 0.3 |  |
| test_strike_window | PASS | 374 | 2.4 |  |
| test_throwing | PASS | 78 | 2.4 |  |
| test_valley_s10_spell_wiring | PASS | 54 | 2.4 |  |
| test_valley_spell_hud | PASS | 24 | 1.3 |  |
| test_yard_lessons_near | PASS | 213 | 2.3 |  |

```
test_overhaul_p6b_live_combat
  [FAIL] [P6B-08] Recurve Bow lodges ballistic arrow, Spell Staff hits with elemental bolt & Woodland Stag flees sprint <= 16m -- wolf1_hp 58.0->0.0 wolf2_hp 46.0->46.0 stag_state=fleeing
```
