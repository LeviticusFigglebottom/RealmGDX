# Request 1222_231321_weapons-barefoes
- lane: weapons-barefoes
- branch: claude/fix-bare-foes
- commit: d2b392cdb682576e6939cb28c9a8a7e30c5f2049
- suites: test_every_foe_hurts measure_flora_shots test_yard_lessons_near test_projectile_aim test_overhaul_p6b_live_combat test_ws8b_projectiles

Playtest, first please, before anything else of mine.
1. test_every_foe_hurts with EF_TRACE=1 on this commit AND on its parent 1c3be55e00deb6960bfb070c0f23bb6ab9e65a76 (the check without the repair: EF4 is expected red there, that is the planted fault). Paste every EF line and the barrow's trace lines of both.
2. measure_flora_shots (game/combat/tests, a measurement, no pass or fail): paste the whole table from the line that begins with "plant".
3. test_yard_lessons_near, test_projectile_aim, test_overhaul_p6b_live_combat on this commit.
A script error in a new file is mine: paste it.
