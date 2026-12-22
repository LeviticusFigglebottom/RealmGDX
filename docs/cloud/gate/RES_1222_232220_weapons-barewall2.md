# Result 1222_232220_weapons-barewall2 (part, 23:27 UTC)
- branch: A = claude/fix-bare-foes @ 47e62627, B = claude/wip-bare-foes-planted @ 33917ec9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 2 pass, 1 red; SCRIPT ERROR 1; leaks at exit: 122 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

B (33917ec9, without it): test_bare_foes_aim, every line
```
SCRIPT ERROR: Parse Error: Cannot infer the type of "past" variable because the value doesn't have a set type.
          at: GDScript::reload (res://scenes/valley/tests/test_bare_foes_aim.gd:194)
ERROR: Failed to load script "res://scenes/valley/tests/test_bare_foes_aim.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| B_test_bare_foes_aim | **FAIL** (exit 1) | 2 | 0.2 | engine ERROR lines: 1 SCRIPT ERROR: 1 |
| test_projectile_aim | PASS | 4 | 0.3 |  |
| test_valley_s10_spell_wiring | PASS | 68 | 2.3 |  |

```
B_test_bare_foes_aim
  SCRIPT ERROR: Parse Error: Cannot infer the type of "past" variable because the value doesn't have a set type.
  at: GDScript::reload (res://scenes/valley/tests/test_bare_foes_aim.gd:194)
  ERROR: Failed to load script "res://scenes/valley/tests/test_bare_foes_aim.gd" with error "Parse error".
  at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

To come: A1_test_bare_foes_aim, A2_test_every_foe_hurts, A3_test_every_foe_hurts_loose, test_overhaul_p6b_live_combat, test_throwing, test_yard_lessons_near
