# Request 1222_230120_weapons-foes
- lane: weapons-foes
- branch: claude/wip-foe-hurts
- commit: 3fcde7e3359c2be0a9e687f64f8d55f81fc6751b
- suites: test_every_foe_hurts dbg_p6b

HOLDS THE PLAYTEST, first please. Question of the lead: can a player meet a foe whom a spell or a blow does not hurt?
1. test_every_foe_hurts with EF_TRACE=1, EF_SEED unset and again EF_SEED=1: paste everything it prints from "foes:" on.
2. dbg_p6b (in game/scenes/valley/tests, P6B with three trace lines): paste the lines that begin with DBG.
Both are new or throw-away; a script error in them is mine, paste it. If you have found the merge that turned P6B-08 red, say it here.
