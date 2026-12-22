# Result 1222_163847_weapons-duelcrash (in parts)
- OLD = 0fe2778b10d646e914995029d2676855eaac5cc1, NEW = b8e3e3d3c57b5fa30237fdbdfdf9d96e8d908e96 (claude/prod-weapons); each imported once; Godot 4.8-beta5 Linux headless, `--fixed-fps 60`
- started 16:47 UTC: 20 processes, OLD (odd n) / NEW (even n), two at a time and always one OLD beside one NEW, seed = 6+n, `enc=aldric policy=skilled runs=10 arm=wpn.short.knife,arming_sword+heater_shield wall=2400`, beside GT's normal queue (load ~4 on 4 cores)
- gdb is present: every process runs under `gdb -batch -ex run -ex 'info registers' -ex 'bt 25' -ex 'thread apply all bt 6'` (SIGPIPE/SIGUSR1/SIGUSR2 passed through), with `ulimit -c unlimited`. gdb stops at the first SIGSEGV before Godot's own crash handler, so a death shows the faulting thread directly.
- parts follow as processes end; the first death goes up at once.
