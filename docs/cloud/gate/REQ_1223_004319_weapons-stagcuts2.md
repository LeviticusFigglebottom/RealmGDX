# Request 1223_004319_weapons-stagcuts2
- lane: weapons-stagcuts2
- branch: claude/fix-bare-foes
- commit: 60f4e564be089526af8babedddf180368fe3cf3f
- suites: test_every_foe_hurts

It REPLACES 1223_004141_weapons-stagcuts (sent with the wrong files: drop it).
Not urgent; anything the playtest waits for goes first. A measurement: does a blade still meet a deer?
test_every_foe_hurts with EF_TRACE=1 EF_STAGS=1, on two commits: NEW = this one, OLD = 713f82613c450c60a77db57061b24abd98566e1b (branch claude/wip-stag-cuts, the older game code with the same check).
Per commit: three runs as it is, and three with EF_HOLD=1 as well (each deer is put back where it stood). Twelve runs; EF_SEED may stay as it is. You may stop each run after its EF2 line.
From each run the EF2 line and every "gap at the press" line with the "cut try" line after it. At the top a small table: commit, held or not, run, health taken from hart, buck, yearling.
A red EF1 or EF2 is a result here. If OLD does not load because of the check, paste the first script error.
