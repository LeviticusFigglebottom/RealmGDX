# Result 1222_163847_weapons-duelcrash (in parts)
- branch: claude/prod-weapons; OLD = 0fe2778b, NEW = b8e3e3d3; Godot 4.8-beta5 Linux headless under gdb, two duels at a time beside two other test jobs (4 cores), own XDG_DATA_HOME each

## Part 1 (16:59 UTC): no death so far, 1 process of each tree
| tree | n (seed) | exit | RESULT lines | seconds |
|---|---|---|---|---|
| OLD | 1 (7) | 0 | 20 of 20 | 567 |
| NEW | 1 (7) | 0 | 20 of 20 | 599 |

- Runs 2 of both trees were stopped by GT4 after about two minutes and started again, so that every process from here on has the two commands added at 16:58 (core file, `x/600gx $rsp`).
- The names are read at the moment of death by a gdb script (registers, first 4 KB of the stack, followed through the object, the StringName and its text). Tried on a duel killed on purpose (`kill -SEGV`): it printed the whole GDScript call chain with scripts (`wait_group ; res://core/load_trace.gd`, `_insert_bucket_segment ; res://scenes/valley/valley_landscape_builder.gd`, ...). It says whether `rip` was 0.
- A slot is about 10 minutes, so all 20 processes need about 95 minutes; a death is pushed as soon as it happens.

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

- 4 processes done, deaths: 0.

## Part 1 (17:09 UTC): 6 processes, no death yet
```
PROC 1 OLD seed=7 status=[exited normally] gdb_rc=0 results=20 secs=471 runner=A
PROC 2 NEW seed=8 status=[exited normally] gdb_rc=0 results=20 secs=523 runner=B
PROC 3 OLD seed=9 status=[exited normally] gdb_rc=0 results=20 secs=415 runner=B
PROC 4 NEW seed=10 status=[exited normally] gdb_rc=0 results=20 secs=485 runner=A
PROC 5 OLD seed=11 status=[exited normally] gdb_rc=0 results=20 secs=410 runner=A
PROC 6 NEW seed=12 status=[exited normally] gdb_rc=0 results=20 secs=443 runner=B
```
(under gdb every thread runs a little slower, which may make the race rarer; GT keeps going to 20 and, if none dies, adds plain runs with core dumps)
