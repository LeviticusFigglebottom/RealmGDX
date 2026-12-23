# Result 1223_040510_weapons-hit2 (part, 04:37 UTC)
- branch: claude/prod-weapons-hit @ 15c8b9b8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 9 pass, 0 red; SCRIPT ERROR 0; leaks at exit: none

test_lock_averts, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] [LA1] locked on boss; as the gaze begins on ''; pressed again he gets rat, not the gazer
  [PASS] [LA2] what he locked himself meanwhile stays: rat
  [PASS] [LA3] during the gaze '', after it the lock is on boss again
  [PASS] [LA4] slain in his gaze: no lock on him (), nor later ()
  [PASS] [LA5] let go by hand during the gaze it does not come back
  [PASS] [LA6] planted, a row without gaze_s: the lock stays on boss
LOCK_AVERTS_SUMMARY: passed=6 failed=0
```

test_combat_feedback_vfx: no line marked `x`

test_anim_events: no line marked `x`

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_anim_events | PASS | 6 | 0.3 |  |
| test_combat_feedback_vfx | PASS | 2 | 0.1 |  |
| test_combat_feel_integrated | PASS | 2 | 0.2 |  |
| test_combat_impact_feel | PASS | 4 | 0.3 |  |
| test_combat_rules | PASS | 4 | 0.2 |  |
| test_figures | PASS | 4 | 0.2 |  |
| test_lock_averts | PASS | 4 | 0.3 |  |
| test_soles | PASS | 8 | 0.3 |  |
| test_windup_pose_face | PASS | 20 | 0.3 |  |

To come: test_yard_lessons_near
