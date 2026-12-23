# Request 1223_040510_weapons-hit2
- lane: weapons-hit2
- branch: claude/prod-weapons-hit
- commit: 15c8b9b891f10544ef728e02499b42ba7adff83c
- suites: test_combat_impact_feel, test_combat_feedback_vfx, test_anim_events, test_lock_averts, test_combat_feel_integrated, test_combat_rules, test_figures, test_soles, test_windup_pose_face, test_yard_lessons_near

This replaces REQ_1223_031024_weapons-hit (same branch, newer commit): please skip that one if it has not begun.
The hit effect for all weapons: a struck person turns with the blade (RigAnimator.hit_turn), only metal flashes, no brightening of people, splinters along the blow, dust from the heels; and the lock lets go of a boss while his gaze winds up (test_lock_averts, never run before: its whole output, please).
The branch carries the committed Windows chronicle library of claude/one, which is older than its knobs; that does not concern a Linux run.
Failing lines whole. Note that test_combat_feedback_vfx and test_anim_events mark a failure with "    x ".
