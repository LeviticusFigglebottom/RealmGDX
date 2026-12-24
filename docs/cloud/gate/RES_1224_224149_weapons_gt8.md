# Result 1224_224149_weapons_gt8 (final, 22:59 UTC, by GT8)
- branch: claude/prod-weapons-throw@ae00c249; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_projectile_aim | PASS | 0 | 45 | 0 | 0 |
| test_shot_as_drawn | **FAIL** | 1 | 324 | 1 | 1 |
| test_we_wind_shot | PASS | 0 | 32 | 0 | 0 |

**test_projectile_aim** (rc=0, 45 s)
```
```

**test_shot_as_drawn** (rc=1, 324 s)
```
  [FAIL] AS1 standing, as low as the lens goes: the arrow is at most 6.2 degrees off its way in 61 ticks of the draw (10 after a leap of the mark let off), 0.0 at the loose
SCRIPT ERROR: Invalid call. Nonexistent function 't' in base 'RefCounted (UiStrings)'.
(tail)
  [PASS] AS9 a knife from the saddle, 0 degrees to her left, 0 up: it leaves from 11 degrees beside the shot, -3 over it, his eyes 1 off
  [PASS] AS9 a knife from the saddle, 0 degrees to her left, 29 up: it leaves from 12 degrees beside the shot, 5 over it, his eyes 4 off
  [PASS] AS9 a knife from the saddle, 34 degrees to her left, 0 up: it leaves from 11 degrees beside the shot, -5 over it, his eyes 1 off
  [PASS] AS9 a knife from the saddle, -34 degrees to her left, 0 up: it leaves from 11 degrees beside the shot, -3 over it, his eyes 1 off
  [PASS] AS6 the camp's marksman: at most 0.0 degrees off in 52 ticks, 0.3 at the loose
SHOT AS DRAWN: 101 of 102
WARNING: 371 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_we_wind_shot** (rc=0, 32 s)
```
```

**Taken by GT8: test_windup_pose_face, test_shot_as_drawn, test_we_wind_shot, test_projectile_aim.** test_throw_clear is GT4's, who named it first.

| suite | |
|---|---|
| test_windup_pose_face | not run: green on ae00c249, the same commit |

**SCRIPT ERROR, the branch's own:** game/scenes/valley/we/valley_wind_aim.gd:84 calls `UiStrings.new().t("notice.throw_too_far")`; UiStrings has no `t`, its method is `tr_key`. The first time a throw would fall short the notice does not come (GT3 and GT4 saw it too). `test_shot_as_drawn` AS1, as low as the lens goes (6.2 degrees), is the old one: red on the base 8e62a8a1 and once green, once red on bff5aa4f (RES_1224_213831, GT9).

