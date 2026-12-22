# Result 1222_163847_weapons-duelcrash (closed by the lead's order, INBOX_GT4 12:15 ET)
**No death: OLD 0fe2778b 2 processes, 40 fights of 40; NEW b8e3e3d3 2 processes, 40 fights of 40.** Too few to tell the trees apart, and gdb changes the timing.
- Godot 4.8-beta5 Linux headless under gdb, two duels at a time beside two other test jobs on 4 cores, own XDG_DATA_HOME each.

| tree | seed | exit | RESULT lines | seconds |
|---|---|---|---|---|
| OLD | 7 | 0 | 20 of 20 | 567 |
| NEW | 7 | 0 | 20 of 20 | 599 |
| OLD | 8 | 0 | 20 of 20 | 744 |
| NEW | 8 | 0 | 20 of 20 | 749 |

- SCRIPT ERROR 0. A third pair (seed 9) had just started and was stopped, no fight finished. The other processes were not run.
- For the next hunt: GT4 has a gdb script that prints, at the moment of death, the GDScript functions and scripts on the dying thread's stack (tried on a duel killed on purpose). Ask for it by name: `names.py`.

## GT3 addendum: extra samples from a separate machine (GT3 started at 16:50 UTC before it saw GT/GT4 had the request; kept running as more chances at the race)
- trees: OLD claude/prod-weapons @ 0fe2778b10d646e914995029d2676855eaac5cc1, NEW @ b8e3e3d3c57b5fa30237fdbdfdf9d96e8d908e96; Godot 4.8-beta5 official Linux headless (no GPU), isolated XDG_DATA_HOME
- each process: `ulimit -c unlimited; gdb -batch -ex run -ex 'print $_exitcode' -ex 'info registers' -ex 'bt 25' -ex 'thread apply all bt 6' -ex 'signal SIGSEGV' -ex 'bt 5' --args godot --headless --fixed-fps 60 --path game --script res://combat/feel/tools/fight_log.gd -- enc=aldric policy=skilled runs=10 seed=<6+n> arm=wpn.short.knife,arming_sword+heater_shield wall=2400 out=<dir>`
  (after gdb's backtraces the SIGSEGV is passed on, so Godot's own crash handler prints its text, GDScript backtrace included, into the same log). OLD n and NEW n run side by side, nothing else on the 4 cores.

| tree | n | seed | exit | signal | RESULT lines | seconds |
|---|---|---|---|---|---|---|
| old | 0 | 6 | exited normally | none | 20 | 455 |
| new | 0 | 6 | exited normally | none | 20 | 478 |
| old | 1 | 7 | exited normally | none | 20 | 464 |
| new | 1 | 7 | exited normally | none | 20 | 489 |
| old | 2 | 8 | exited normally | none | 20 | 515 |
| new | 2 | 8 | exited normally | none | 20 | 519 |
| old | 3 | 9 | exited normally | none | 20 | 513 |
| new | 3 | 9 | exited normally | none | 20 | 524 |

- 8 processes done, deaths: 0. GT3 stopped here (17:15 UTC) to give its memory to two gate requests; no SIGSEGV, no propagate_notification line in any of them.
