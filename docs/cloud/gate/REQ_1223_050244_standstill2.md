# Request 1223_050244_standstill2
- lane: standstill2
- branch: claude/fix-barrow-stalemates
- commit: c075b919e9e199e6312a4db180b1a55194e5c2af
- suites: test_barrow_no_standstill test_rig test_combat_rules test_barrow_end test_foes_come

The final commit of the stalemates branch: against 38659a56 only the stamina after a guard break is taken out again (rig_actor.gd, vitals.gd and vitals.json are 11e4f018e's) and a measuring script added. Your results of 1223_045220 for the barrow suites count on; here only what that could touch. ST3 must stay green.
