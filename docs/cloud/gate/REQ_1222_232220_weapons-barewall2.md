# Request 1222_232220_weapons-barewall2
- lane: weapons-barewall2
- branch: claude/fix-bare-foes
- commit: 47e626279b809ea9bd8000e22c7f97f82a24e41b
- suites: test_bare_foes_aim test_every_foe_hurts test_yard_lessons_near test_overhaul_p6b_live_combat test_projectile_aim test_valley_s10_spell_wiring test_throwing

Playtest, first please; the build waits for this one. It REPLACES 1222_231926_weapons-barewall and what is left of 1222_231321: stop those (test_bare_foes_aim there loops on a script error of mine until its time limit).
A. On this commit:
   1. test_bare_foes_aim, every line. If it repeats a SCRIPT ERROR, stop it and paste the first one.
   2. test_every_foe_hurts, EF_TRACE=1, from "down in the barrow" on.
   3. test_every_foe_hurts, EF_TRACE=1 EF_LOOSE=1 (the foes not held still): the lines of barrow_goblin_tribe_6 with the two lines "hero" and "left" before each, and EF4/EF5.
   4. test_yard_lessons_near, test_overhaul_p6b_live_combat, test_projectile_aim, test_valley_s10_spell_wiring, test_throwing: counts, red lines.
B. test_bare_foes_aim on 33917ec9656c8aae6d9846279bf86b9b830d860a (branch claude/wip-bare-foes-planted: the same checks WITHOUT the repair; BF1 with the assist off is expected red there). Every line.
Give me each part as soon as it is there.
