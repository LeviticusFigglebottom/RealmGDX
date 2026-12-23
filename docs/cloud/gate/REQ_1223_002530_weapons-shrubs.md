# Request 1223_002530_weapons-shrubs
- lane: weapons-shrubs
- branch: claude/fix-bare-foes
- commit: 2bfa65bf2eaa68bfc2e58bf1abe4efc7ed69de10
- suites: test_shots_and_shrubs test_shots_fly_through test_every_foe_hurts test_bare_foes_aim test_yard_lessons_near test_projectile_aim test_throwing test_overhaul_p6b_live_combat test_ws8b_ranged_spells

Playtest, first please. Shots fly through shrubs: my half (missile, crosshair, assist) merged with nature's marks.
1. test_shots_and_shrubs and test_shots_fly_through: every line.
2. test_every_foe_hurts with EF_TRACE=1 EF_STAGS=1: every line of stag_buck and stag_hart with the "a bolt left" line before each, up to EF1; the rest of that run doesn't matter (a red EF1 there is a measurement).
3. test_every_foe_hurts, test_bare_foes_aim, test_yard_lessons_near, test_projectile_aim, test_throwing, test_overhaul_p6b_live_combat: counts and red lines.
4. test_overhaul_p6b_live_combat aside, any foe's arrows suite you know of (test_ws8b_ranged_spells).
Part 1 as soon as it is there.
