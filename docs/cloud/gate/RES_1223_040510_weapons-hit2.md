# Result 1223_040510_weapons-hit2 (final)
- branch: claude/prod-weapons-hit @ 15c8b9b8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 9 pass, 1 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

- test_yard_lessons_near YN6 (tp and fp) is not this commit's: GT3 has it red on claude/cloud-z-one 2d41240c as well, and STATUS_Z calls it an old test (the lane it picks has the yard's timber post in it). The branch stands on claude/one 53349156.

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
| test_yard_lessons_near | **FAIL** (exit 1) | 334 | 3.0 |  |

```
test_yard_lessons_near
  [FAIL] YN6 tp: the tapped spell strikes the wall where the crosshair is -- 5 m turned 0: 3.17 m (lens beside the hand 1.2 deg); 5 m turned 20: 0.00 m (lens beside the hand 10.7 deg); 5 m turned -20: 0.00 m (lens beside the hand 10.0 deg); 15 m turned 0: 0.16 m (lens beside the hand 1.2 deg); 15 m turned 20: inf m (lens beside the hand 0.0 deg); 15 m turned -20: 14.19 m (lens beside the hand 4.0 deg)
  [FAIL] YN6 fp: the tapped spell strikes the wall where the crosshair is -- 5 m turned 0: 3.23 m (lens beside the hand 1.9 deg); 5 m turned 20: 0.00 m (lens beside the hand 2.1 deg); 5 m turned -20: 0.00 m (lens beside the hand 2.4 deg); 15 m turned 0: 13.29 m (lens beside the hand 0.5 deg); 15 m turned 20: 0.00 m (lens beside the hand 0.6 deg); 15 m turned -20: 13.99 m (lens beside the hand 0.6 deg)
```
