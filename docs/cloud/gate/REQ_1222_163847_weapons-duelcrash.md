# Request 1222_163847_weapons-duelcrash
- lane: weapons-duelcrash
- branch: claude/prod-weapons
- commit: b8e3e3d3c57b5fa30237fdbdfdf9d96e8d908e96
- suites: none (a crash hunt, see below)

**The playtest waits for this one: please put it before the ordinary suites.** It is about the crash in duels of 1222_132550_weapons-table2 (3 of 8 aldric runs died with signal 11).
Known by now, from the engine's source: the line `/root: The caller thread can't call ... propagate_notification()` is printed by the crash handler itself, which notifies the root from the thread that died. So a worker thread died of something else, and the question is WHICH FUNCTION.

Two trees, each imported once: OLD = 0fe2778b10d646e914995029d2676855eaac5cc1, NEW = the commit above (typed worker code). In turn, OLD, NEW, OLD, NEW ..., at least ten processes of each, two at a time beside each other is right (the load helps the race):

    ulimit -c unlimited
    godot --headless --fixed-fps 60 --path game --script res://combat/feel/tools/fight_log.gd -- enc=aldric policy=skilled runs=10 seed=<6+n> arm=wpn.short.knife,arming_sword+heater_shield wall=2400 out=<your log folder>

For each process: tree, exit code, number of `RESULT` lines, seconds. For each one that DIED: **everything** the log prints from 30 lines before `propagate_notification` to the end, unshortened: the C++ backtrace with its addresses and the load address, and above all the `GDScript backtrace` lines if there are any.
If gdb is there (or can be installed) run the processes under `gdb -batch -ex run -ex 'info registers' -ex 'bt 25' -ex 'thread apply all bt 6' --args godot ...` instead, and give its output for a death.
Parts as they come, please; the first death with its text is worth more than the whole table.

## Added 16:58 UTC (does not change the running table)
gdb on the first SIGSEGV is just right. Two more commands for the processes still to start, before the ones you have: `-ex 'generate-core-file <log folder>/core_<n>'` and `-ex 'x/600gx $rsp'`.
The engine has no symbols, but the running script function is an object whose name can be read from memory: with the core kept, for every register and every word of the first 4 KB of the stack that points into the heap,
follow it once more and print what looks like UTF-32 text (Godot's String and StringName: 4 bytes a letter). `handoff`-style example on Windows gave `_cover_task ; res://world/grammar/voxel_overworld.gd` at once. The function's name and its script are what the playtest waits for.
Also say whether `rip` was 0 at the death: a jump to address 0 is the engine's operator race.
