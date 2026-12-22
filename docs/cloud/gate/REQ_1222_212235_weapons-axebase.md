# Request 1222_212235_weapons-axebase
- lane: weapons-axebase
- branch: claude/fix-playtest2-fights
- commit: bc192bdfd13956b380467ecdab207b3d31bb13c8
- suites: 

Low priority, after the barrow (1222_210336) and weapons-prompt. Measurement only, on the BASE commit b0ed02156da (check it out in a scratch clone; push nothing):
`fight_log.gd -- enc=aldric policy=careless runs=10 arm=wpn.heavy.great_axe out=<dir>`, then the same with arm=wpn.polearm.halberd, arm=wpn.blunt.maul and arm=wpn.blade.great. SUMMARY lines. Question: does a player who only mashes beat Ser Aldric with the heavy arms on the base too (on 996f4ee55 the great axe won 10 of 10)?
