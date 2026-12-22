# Result 1222_132550_weapons-table2 (in parts)
- branch: claude/prod-weapons @ 3aecfd7088f1d160d3df7096e6df518387586db6; Godot 4.8-beta5 Linux headless, `--fixed-fps 60`, out= in GT's log folder
- two niced runners beside the queue (memory: ~2 GB each): runner A does jobs 1, 3, 5, 7; runner B does 2, 4, 6, 8. About 25-40 min a job here, so ~2.5 h in all.

## Part 0 (13:37 UTC): job 2 (aldric; knife, sickle, maul, ash_spear) CRASHED, being rerun
Exit 134 after 226 s, no SUMMARY (the out file is written only at the end). Two fights ran (knife: two losses, 27.1 s and 30.0 s), then:
```
ERROR: /root: The caller thread can't call the function `propagate_notification()` on this node. Use `call_deferred()` or `call_deferred_thread_group()` instead.
   at: propagate_notification (scene/main/node.cpp:2610)
handle_crash: Program crashed with signal 11
```
A node tree call from a worker thread (something in fight_log's loop or what it drives touches the scene tree off the main thread; on a loaded 4-core box the race is more likely). GT reruns job 2 now (runner B: 2, 4, 6, 8; runner A: 1, 3, 5, 7) and reports whether it repeats. Also: GT's runner was hit by the box's memory limit once (13:31); no fight job was among the victims.
