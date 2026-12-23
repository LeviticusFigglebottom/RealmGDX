# Request 1223_031024_weapons-hit
- lane: weapons-hit
- branch: claude/prod-weapons-hit
- commit: 2843c7fa3682d47d9e7e0024f1feb7c64a24cf41
- suites: test_combat_impact_feel test_combat_feedback_vfx test_combat_feel_integrated, see notes

The new effect of a landed blow (core, splinters along the blow, heel dust, the spray by gameplay.gore), on claude/one.
Not seen yet; the pictures are mine. Please run on this commit: test_combat_impact_feel (new: FEEL-05b, 09b, 09c),
test_combat_feedback_vfx, test_combat_feel_integrated, and every test under game/combat that names "impact_feel",
"spawn_impact", "combat_feel_hooks" or "gore" (grep). Print a red one's lines whole, and whether 533491564 has it red too.
