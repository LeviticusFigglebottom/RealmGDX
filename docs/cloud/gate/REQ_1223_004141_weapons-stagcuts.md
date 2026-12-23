# Request 1223_004141_weapons-stagcuts
- lane: weapons-stagcuts
- branch: claude/fix-bare-foes
- commit: 2bfa65bf2eaa68bfc2e58bf1abe4efc7ed69de10
- suites: test_every_foe_hurts

Not urgent; anything the playtest waits for goes first. A measurement: does a blade still meet a deer?
test_every_foe_hurts with EF_TRACE=1 EF_STAGS=1, on two commits: NEW = this one, OLD = e9fbe646b6d2fa99b74001a2fbec642ef46d90c3 (branch claude/wip-stag-cuts, the older game code with the same check).
Per commit: three runs as it is, and three with EF_HOLD=1 as well (each deer is put back where it stood). Twelve runs; EF_SEED may stay as it is. You may stop each run after its EF2 line.
From each run the EF2 line and every "gap at the press" line with the "cut try" line after it. At the top a small table: commit, held or not, run, health taken from hart, buck, yearling.
A red EF1 or EF2 is a result here. If OLD does not load because of the check, paste the first script error.
