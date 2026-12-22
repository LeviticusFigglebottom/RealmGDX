# Result 1222_230810_weapons-staffhead (part, 23:12 UTC)
- branch: claude/fix-yard-rows @ ee94b224; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 2 pass, 0 red; SCRIPT ERROR 0; leaks at exit: none

All YN6, YN7, YN8, EF and P6B-08 lines:
```
test_every_foe_hurts
test_overhaul_p6b_live_combat
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_monster_forms | PASS | 10 | 0.6 |  |
| test_projectile_aim | PASS | 4 | 0.3 |  |

To come: test_every_foe_hurts, test_overhaul_p6b_live_combat, test_throwing, test_valley_s10_spell_wiring, test_yard_lessons_near
