# Result 1224_184440_weapons_gt4 (final)
- branch: claude/prod-weapons-aim @ 36c1defc (GT3 has the 27 suites of 1224_184440_weapons); run on 36c1defc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 2 not green; SCRIPT ERROR 0

Not in the request: test_yard_lessons_near was red on 12bc8e49 (YN2, the arrow at 0.8 m in third person), so it ran on the new head too. **Still red, and the cause is shown by trial: `WALL_AHEAD_M := 1.2` in `_solve_shot_from` (living_valley.gd 4380 and 4389).** With that constant off (-9) the suite is 36 of 36; with `BODY_AHEAD_M` off it stays red. The aim point is pushed on until it lies 1.2 m before the hand; the lens stands beside him in third person, so the shot's line then passes a target that stands nearer. The straw man must be taking the wall's distance and not the body's 0.5 m (by the code: `_is_body` is false for it and no soft lock holds). Two ways: count the straw man as a body, or push on only when the point really lies abreast of the hand or behind it. Whoever changes it should keep the case it was made for, the corner he looks round. Both trials were local, nothing was pushed to the branch; the rows named "trial" are theirs.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_yard_lessons_near | --fixed-fps 60 | RED (exit 1) | 392 | 3.2 | 0 | 122 | 36c1defc |
| yard_lessons_trial_BODY_AHEAD_M_off | --fixed-fps 60 | RED (exit 1) | 511 | 3.2 | 0 | 122 | 36c1defc |
| yard_lessons_trial_WALL_AHEAD_M_off | --fixed-fps 60 | PASS | 428 | 3.2 | 0 | 122 | 36c1defc |

test_yard_lessons_near, the failing lines:
```
  [FAIL] YN2 tp: the arrow strikes him at { 0.8: false, 1.0: true, 2.0: true, 2.6: true, 4.0: true, 5.5: true } m
SUMMARY: 35/36 PASS, 1 FAIL
```

yard_lessons_trial_BODY_AHEAD_M_off, the failing lines:
```
  [FAIL] YN2 tp: the arrow strikes him at { 0.8: false, 1.0: true, 2.0: true, 2.6: true, 4.0: true, 5.5: true } m
SUMMARY: 35/36 PASS, 1 FAIL
```
