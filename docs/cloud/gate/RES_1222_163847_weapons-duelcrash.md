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

## Part 2 (17:53 UTC): 16 gdb processes (8 OLD, 8 NEW), no death; 5 plain runs, no death
```
PROC 1 OLD seed=7 status=[exited normally] gdb_rc=0 results=20 secs=471 runner=A
PROC 2 NEW seed=8 status=[exited normally] gdb_rc=0 results=20 secs=523 runner=B
PROC 3 OLD seed=9 status=[exited normally] gdb_rc=0 results=20 secs=415 runner=B
PROC 4 NEW seed=10 status=[exited normally] gdb_rc=0 results=20 secs=485 runner=A
PROC 5 OLD seed=11 status=[exited normally] gdb_rc=0 results=20 secs=410 runner=A
PROC 6 NEW seed=12 status=[exited normally] gdb_rc=0 results=20 secs=443 runner=B
PROC 7 OLD seed=13 status=[exited normally] gdb_rc=0 results=20 secs=441 runner=B
PROC 8 NEW seed=14 status=[exited normally] gdb_rc=0 results=20 secs=513 runner=A
PROC 10 NEW seed=16 status=[exited normally] gdb_rc=0 results=20 secs=365 runner=B
PROC 9 OLD seed=15 status=[exited normally] gdb_rc=0 results=20 secs=354 runner=A
PROC 12 NEW seed=18 status=[exited normally] gdb_rc=0 results=20 secs=460 runner=A
PLAIN 21 OLD seed=27 exit=0 results=20 secs=384
PROC 11 OLD seed=17 status=[exited normally] gdb_rc=0 results=20 secs=578 runner=B
PLAIN 22 NEW seed=28 exit=0 results=20 secs=425
PROC 13 OLD seed=19 status=[exited normally] gdb_rc=0 results=20 secs=575 runner=A
PROC 14 NEW seed=20 status=[exited normally] gdb_rc=0 results=20 secs=666 runner=B
PLAIN 23 OLD seed=29 exit=0 results=20 secs=400
PLAIN 24 NEW seed=30 exit=137 results=0 secs=85
PLAIN 25 OLD seed=31 exit=137 results=0 secs=46
PROC 16 NEW seed=22 status=[exited normally] gdb_rc=0 results=20 secs=718 runner=A
PROC 15 OLD seed=21 status=[exited normally] gdb_rc=0 results=20 secs=647 runner=B
```
- PLAIN 24 and 25 (exit 137) were killed by the box's memory limit (GT ran too much beside them), not by the bug: they printed nothing. The plain runner is stopped; ignore its 'core' notes (GT's own script bug: there were no core files).
- No signal 11 in 16 gdb runs + 3 complete plain runs, OLD or NEW, with knife + arming_sword. In the table it was 3 deaths in 8 aldric runs of 30 fights x 4 arms; here each run is 10 fights x 2 arms, so ~4x fewer fights per process. GT finishes the 4 last gdb runs, then gives the box to the vault_fight repeat and the halberd jobs; if you want more death hunting, say which arm/encounter mix died most (job 2: knife/sickle/maul/ash_spear; job 5: arming_sword+heater_shield/curved+buckler/great_dane_axe/heavy.axe+heater_shield).

## Part 3 (18:09 UTC): done — 20 gdb processes (10 OLD, 10 NEW) + 3 complete plain runs: NO death
```
PROC 17 OLD seed=23 status=[exited normally] gdb_rc=0 results=20 secs=412 runner=A
PROC 18 NEW seed=24 status=[exited normally] gdb_rc=0 results=20 secs=394 runner=B
PROC 20 NEW seed=26 status=[exited normally] gdb_rc=0 results=20 secs=362 runner=A
PROC 19 OLD seed=25 status=[exited normally] gdb_rc=0 results=20 secs=306 runner=B
```
- Totals: OLD 10/10 and NEW 10/10 under gdb exited normally with 20 RESULT lines each; plain OLD 2/2 and NEW 1/1 likewise. So with knife + arming_sword, runs=10, two at a time, the death did not show in ~460 fights. Either gdb's pacing hides the race, or the arms/encounter of the table's deaths matter (job 2 died at fight 3 and at fight 20 with the knife first; job 5 at fight 2 with arming_sword+heater_shield first, both in 30-run processes).
- A lead from the same afternoon: your new audio_bus_lint flags `set_bus_send` without the audio lock ('the mixer thread can die of it') in game/audio/tests/test_audio_buses.gd:82 (RES_1222_173008_weapons). A dying mixer/worker thread followed by the crash handler's propagate_notification line is exactly the death pattern seen; fight_log runs the real game with sound, so an unlocked bus call during fights would fit.
- GT can run more (e.g. the table's own arms, runs=30, plain with core dumps) once the box is free of the vault_fight and halberd jobs; say so.
