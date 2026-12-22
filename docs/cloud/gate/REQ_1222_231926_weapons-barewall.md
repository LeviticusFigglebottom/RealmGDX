# Request 1222_231926_weapons-barewall
- lane: weapons-barewall
- branch: claude/fix-bare-foes
- commit: fbf030e18f2634b1714a5311f69b9d1548c441fa
- suites: test_bare_foes_aim test_every_foe_hurts

Playtest, first please; the build waits for this one. It replaces test_every_foe_hurts of 1222_231321 (skip that there if it is not done).
A. On this commit: test_bare_foes_aim (every line) and test_every_foe_hurts with EF_TRACE=1 (from "down in the barrow" on).
B. The same two on 6d86d0a8ee3433aa69ba476b24a70828dd0a7ea3 (branch claude/wip-bare-foes-planted: the same checks WITHOUT the repair; BF1 with the assist off is expected red there). Every line.
Give me A as soon as it is there, before B.
