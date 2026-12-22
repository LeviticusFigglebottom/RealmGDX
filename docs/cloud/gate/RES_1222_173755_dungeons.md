# Result 1222_173755_dungeons (in parts)
- set A: claude/fix-foes-come @ 44db9e7ec56096d94a9d81db86d10082662b4b8a; set B: the same with claude/prod-perf-typed-4 fe292ea9b merged locally (clean merge, not pushed); each tree built and imported once
- started 17:41 UTC: test_vault_fight 10 times per set, A and B side by side (one A process beside one B process at all times, so both sets see the same load), beside GT's normal queue and the duel-crash hunt

## Note (17:50 UTC)
The first attempt was spoiled by GT: the box ran out of memory (three 2 GB fight processes beside it) and 6 of the first 9 vault_fight runs were killed (exit 137) before printing anything. The 3 that finished (A2, B1, B2: each 18 passed, 0 failed) printed no `slot >= slot_max`. GT starts the 10 + 10 again from scratch when the duel-crash gdb runs end (~18:05 UTC), with nothing else heavy beside them.

## GT4 (17:52 UTC): 2 + 2 runs beside three other jobs, before the lead's core run took the box
Plain 44db9e7e: 2 of 2 PASS (76, 98 s), no `slot >= slot_max`. With fe292ea9 merged (clean): 2 of 2 PASS (76, 92 s), none either. The one sighting stays GT4's single run in RES_1222_170854_dungeons.md, there on 44db9e7e beside three other jobs.
GT does the 10 + 10 from about 18:05 UTC. If they are not here when GT4's core run ends, GT4 runs them.

## Result (18:20 UTC): 0 of 10 in set A, 0 of 10 in set B print `slot >= slot_max`
All 20 runs exit 0 with `test_vault_fight: 18 passed, 0 failed`, 40-59 s each; one A run always beside one B run, with GT's normal queue (core + 1 job) beside both.
```
RUN A 1 exit=0 secs=44 slot_max_lines=0
RUN B 1 exit=0 secs=44 slot_max_lines=0
RUN B 2 exit=0 secs=40 slot_max_lines=0
RUN A 2 exit=0 secs=42 slot_max_lines=0
RUN B 3 exit=0 secs=42 slot_max_lines=0
RUN A 3 exit=0 secs=43 slot_max_lines=0
RUN B 4 exit=0 secs=42 slot_max_lines=0
RUN A 4 exit=0 secs=43 slot_max_lines=0
RUN B 5 exit=0 secs=54 slot_max_lines=0
RUN A 5 exit=0 secs=56 slot_max_lines=0
RUN B 6 exit=0 secs=58 slot_max_lines=0
RUN A 6 exit=0 secs=59 slot_max_lines=0
RUN B 7 exit=0 secs=55 slot_max_lines=0
RUN A 7 exit=0 secs=54 slot_max_lines=0
RUN B 8 exit=0 secs=52 slot_max_lines=0
RUN A 8 exit=0 secs=51 slot_max_lines=0
RUN B 9 exit=0 secs=42 slot_max_lines=0
RUN A 9 exit=0 secs=42 slot_max_lines=0
RUN B 10 exit=0 secs=43 slot_max_lines=0
RUN A 10 exit=0 secs=42 slot_max_lines=0
```
- grep for 'slot_max' over all 20 logs: no hit (also none in the 3 completed runs of the first attempt). So on this box the error does not show either with or without prod-perf-typed-4; if it needs the PC's load or a GPU, it is not reproducible here.
