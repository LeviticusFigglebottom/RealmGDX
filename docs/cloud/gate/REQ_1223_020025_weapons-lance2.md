# Request 1223_020025_weapons-lance2
- lane: weapons-lance2
- branch: claude/prod-weapons-saddle-alone
- commit: b9208294d9fa3efa9a8d4039fc78d033d6e868ee
- suites: test_valley_saddle x2; planted; knockdown and rig style suites

Again test_valley_saddle, with a real fall now and a second ride at a man with a bandit's health.

1. as it is, twice: every LANCE and SADDLE line, every FAIL with 15 lines before it;
2. planted (not to be pushed): in game/scenes/valley/n/valley_saddle.gd, `_land_lance`, `pass` instead of the call `_throw_down(...)`: "the blow throws him down", "he lies well clear of the line she ran" and "he too is thrown out of her way" should be red;
3. the suites that name "knockdown" or bake or read the rig styles: test_combat_sys, test_combat_rules, test_anim_events, and what else in game/rig/tests reads styles/default.tres.
