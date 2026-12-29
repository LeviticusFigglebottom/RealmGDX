# Result 1229_204310_weapons_gt4 (final)
- branch: claude/prod-weapons-r29; run on a95d2953; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 4 pass, 2 not green; SCRIPT ERROR 1

**test_combat_sys, 122 of 123, an old red:** the telegraphs of outlaw_caster (cast, strike) against combat_enemies.json x 60. The same row is red on 86ae59887d, fed5ee5cde and e642390a (GT6, RES_1229_181704_weapons_gt6).

**test_every_script_loads: one script of 3634 does not load, a test: `test_companion_pose.gd:18`.** Its class has `var posed`, and its parent RigActor has a member of that name since 31244c3628 (rig_actor.gd:2713, "how often, for test_swing_cost"), which came in with perf's 5e6f9a5f. The game itself loads. Cure: another name for the counter. RigActor on perf's present head bfbdeffb has no such member any more, so taking perf's newer state cures it as well.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_combat_rules | - | PASS | 75 | 3.2 | 0 | - | a95d2953 |
| test_combat_profiles | - | PASS | 82 | 3.2 | 0 | - | a95d2953 |
| test_bow_draw_pose | - | PASS | 81 | 3.1 | 0 | - | a95d2953 |
| test_projectile_aim | - | PASS | 91 | 3.2 | 0 | - | a95d2953 |
| test_combat_sys | - | RED (exit 1) | 74 | 3.1 | 0 | - | a95d2953 |
| test_every_script_loads | - | RED (exit 1) | 248 | 3.2 | 1 | - | a95d2953 |

test_combat_sys, the failing lines:
```
    ok it strikes with no ai_reaction event
    ok combat memory stays out of the save dict
    ok after two blocks the skeleton's telegraph is a guard-breaking grab-bite
    ok its blow carries guard_break (the barrow passes it to receive_hit)
    ok after a parry it steps back instead of winding up (8 steps)
    ok no telegraph during the back-off
    ok then it comes on again
    ok after two rolls the wind-up is held 14 ticks longer
    ok a winded hero is pressed
    ok slot 1's blocks leave its answer to slot 0 alone
    ok a 40-step skeleton fight with answers replays exactly
COMBAT SYS: 123 checks, 1 failed
```

test_every_script_loads, the failing lines:
```
SCRIPT ERROR: Parse Error: The member "posed" already exists in parent class RigActor.
FAIL ES0 3634 scripts load  [res://scenes/valley/tests/test_companion_pose.gd]
```
