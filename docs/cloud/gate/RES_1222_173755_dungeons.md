# Result 1222_173755_dungeons (in parts)
- set A: claude/fix-foes-come @ 44db9e7ec56096d94a9d81db86d10082662b4b8a; set B: the same with claude/prod-perf-typed-4 fe292ea9b merged locally (clean merge, not pushed); each tree built and imported once
- started 17:41 UTC: test_vault_fight 10 times per set, A and B side by side (one A process beside one B process at all times, so both sets see the same load), beside GT's normal queue and the duel-crash hunt

## Note (17:50 UTC)
The first attempt was spoiled by GT: the box ran out of memory (three 2 GB fight processes beside it) and 6 of the first 9 vault_fight runs were killed (exit 137) before printing anything. The 3 that finished (A2, B1, B2: each 18 passed, 0 failed) printed no `slot >= slot_max`. GT starts the 10 + 10 again from scratch when the duel-crash gdb runs end (~18:05 UTC), with nothing else heavy beside them.

## GT4 (17:52 UTC): 2 + 2 runs beside three other jobs, before the lead's core run took the box
Plain 44db9e7e: 2 of 2 PASS (76, 98 s), no `slot >= slot_max`. With fe292ea9 merged (clean): 2 of 2 PASS (76, 92 s), none either. The one sighting stays GT4's single run in RES_1222_170854_dungeons.md, there on 44db9e7e beside three other jobs.
GT does the 10 + 10 from about 18:05 UTC. If they are not here when GT4's core run ends, GT4 runs them.
