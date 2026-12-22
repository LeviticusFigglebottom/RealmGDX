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

## Part 1 (13:48 UTC): job 2 crashed again — the crash is real and a race
Rerun: exit 134 after 643 s, again `The caller thread can't call the function propagate_notification() on this node` then signal 11, this time after 19 knife fights (first time after 2). So a scene-tree call from a worker thread, at a random moment. No SUMMARY (written only at the end). The 19 RESULT lines it printed (all wpn.short.knife vs aldric):
```
RESULT wpn.short.knife skilled run 0: loss in 27.1 s, hero hp 0, hits 15 (ripostes 0), taken 1 (caught mid-swing 0), blocks 8, parries 0, guard breaks 0, staggers dealt 1, enemy swings 10
RESULT wpn.short.knife skilled run 1: loss in 30.0 s, hero hp 0, hits 16 (ripostes 0), taken 1 (caught mid-swing 0), blocks 10, parries 0, guard breaks 0, staggers dealt 1, enemy swings 11
RESULT wpn.short.knife skilled run 2: loss in 24.5 s, hero hp 0, hits 12 (ripostes 0), taken 2 (caught mid-swing 0), blocks 7, parries 0, guard breaks 0, staggers dealt 1, enemy swings 9
RESULT wpn.short.knife skilled run 3: loss in 21.1 s, hero hp 0, hits 11 (ripostes 0), taken 2 (caught mid-swing 0), blocks 6, parries 0, guard breaks 0, staggers dealt 0, enemy swings 8
RESULT wpn.short.knife skilled run 4: loss in 17.2 s, hero hp 0, hits 10 (ripostes 0), taken 3 (caught mid-swing 0), blocks 4, parries 0, guard breaks 0, staggers dealt 0, enemy swings 7
RESULT wpn.short.knife skilled run 5: loss in 29.9 s, hero hp 0, hits 14 (ripostes 0), taken 0 (caught mid-swing 0), blocks 11, parries 0, guard breaks 0, staggers dealt 1, enemy swings 11
RESULT wpn.short.knife skilled run 6: loss in 18.2 s, hero hp 0, hits 9 (ripostes 0), taken 1 (caught mid-swing 0), blocks 6, parries 0, guard breaks 0, staggers dealt 0, enemy swings 7
RESULT wpn.short.knife skilled run 7: loss in 21.2 s, hero hp 0, hits 12 (ripostes 0), taken 1 (caught mid-swing 0), blocks 7, parries 0, guard breaks 0, staggers dealt 0, enemy swings 8
RESULT wpn.short.knife skilled run 8: loss in 20.7 s, hero hp 0, hits 11 (ripostes 0), taken 1 (caught mid-swing 0), blocks 7, parries 0, guard breaks 0, staggers dealt 0, enemy swings 8
RESULT wpn.short.knife skilled run 9: loss in 24.4 s, hero hp 0, hits 15 (ripostes 0), taken 2 (caught mid-swing 0), blocks 7, parries 0, guard breaks 0, staggers dealt 1, enemy swings 9
RESULT wpn.short.knife skilled run 10: loss in 21.1 s, hero hp 0, hits 11 (ripostes 0), taken 1 (caught mid-swing 0), blocks 7, parries 0, guard breaks 0, staggers dealt 0, enemy swings 8
RESULT wpn.short.knife skilled run 11: loss in 15.0 s, hero hp 0, hits 7 (ripostes 0), taken 2 (caught mid-swing 0), blocks 4, parries 0, guard breaks 0, staggers dealt 0, enemy swings 6
RESULT wpn.short.knife skilled run 12: win in 27.6 s, hero hp 100, hits 16 (ripostes 1), taken 0 (caught mid-swing 0), blocks 10, parries 0, guard breaks 0, staggers dealt 1, enemy swings 10
RESULT wpn.short.knife skilled run 13: win in 30.9 s, hero hp 100, hits 18 (ripostes 0), taken 0 (caught mid-swing 0), blocks 11, parries 0, guard breaks 0, staggers dealt 1, enemy swings 11
RESULT wpn.short.knife skilled run 14: win in 27.9 s, hero hp 100, hits 19 (ripostes 0), taken 1 (caught mid-swing 0), blocks 9, parries 0, guard breaks 0, staggers dealt 1, enemy swings 10
RESULT wpn.short.knife skilled run 15: loss in 35.9 s, hero hp 0, hits 23 (ripostes 1), taken 1 (caught mid-swing 0), blocks 10, parries 0, guard breaks 0, staggers dealt 1, enemy swings 13
RESULT wpn.short.knife skilled run 16: loss in 30.0 s, hero hp 0, hits 16 (ripostes 0), taken 0 (caught mid-swing 0), blocks 11, parries 0, guard breaks 0, staggers dealt 1, enemy swings 11
RESULT wpn.short.knife skilled run 17: loss in 22.0 s, hero hp 0, hits 13 (ripostes 1), taken 1 (caught mid-swing 0), blocks 7, parries 0, guard breaks 0, staggers dealt 1, enemy swings 8
RESULT wpn.short.knife skilled run 18: loss in 35.7 s, hero hp 0, hits 20 (ripostes 0), taken 1 (caught mid-swing 0), blocks 10, parries 0, guard breaks 0, staggers dealt 1, enemy swings 13
```
Note: every knife fight is lost with `taken 1` and `hero hp 0`: one blow from Aldric kills the hero outright in every run.

GT goes on with jobs 3-8 (runner B now on job 4) and will try job 2 once more at the end; split runs (runs=10 three times) would lose less to the crash, say if you want that.

## Part 2 (14:14 UTC): job 4 (aldric; great, bastard_longsword, thin, stiletto) — exit 0, 1538 s, all four arms accepted, 0 SCRIPT ERROR
```
SUMMARY {"arm":"wpn.blade.great","enc":"aldric","enemy_swings_per_fight":1.5,"guard_breaks_per_fight":0.0,"hits_per_fight":5.4,"hits_taken_per_fight":0.3,"mean_hp_left":1.0,"mean_time_s":6.9,"mean_win_s":6.9,"parries_per_fight":0.4,"policy":"skilled","ripostes_per_fight":2.0,"runs":30,"staggers_per_fight":2.6,"win_rate":1.0}
SUMMARY {"arm":"bastard_longsword","enc":"aldric","enemy_swings_per_fight":4.1,"guard_breaks_per_fight":0.0,"hits_per_fight":9.5,"hits_taken_per_fight":1.0,"mean_hp_left":0.87,"mean_time_s":12.6,"mean_win_s":12.5,"parries_per_fight":0.9,"policy":"skilled","ripostes_per_fight":1.9,"runs":30,"staggers_per_fight":2.5,"win_rate":0.87}
SUMMARY {"arm":"wpn.blade.thin","enc":"aldric","enemy_swings_per_fight":8.0,"guard_breaks_per_fight":0.0,"hits_per_fight":17.0,"hits_taken_per_fight":1.2,"mean_hp_left":0.47,"mean_time_s":19.9,"mean_win_s":26.7,"parries_per_fight":2.8,"policy":"skilled","ripostes_per_fight":2.7,"runs":30,"staggers_per_fight":0.3,"win_rate":0.47}
SUMMARY {"arm":"wpn.short.stiletto","enc":"aldric","enemy_swings_per_fight":7.5,"guard_breaks_per_fight":0.0,"hits_per_fight":11.2,"hits_taken_per_fight":0.9,"mean_hp_left":0.57,"mean_time_s":19.5,"mean_win_s":20.3,"parries_per_fight":0.0,"policy":"skilled","ripostes_per_fight":0.0,"runs":30,"staggers_per_fight":0.0,"win_rate":0.57}
```

## Part 3 (14:16 UTC): job 1 (bandits; knife, sickle, maul, ash_spear) — exit 0, 2705 s, all four arms accepted, 0 SCRIPT ERROR
```
SUMMARY {"arm":"wpn.short.knife","enc":"bandits","enemy_swings_per_fight":20.3,"guard_breaks_per_fight":0.0,"hits_per_fight":15.0,"hits_taken_per_fight":5.5,"mean_hp_left":0.08,"mean_time_s":35.7,"mean_win_s":53.2,"parries_per_fight":0.0,"policy":"skilled","ripostes_per_fight":0.8,"runs":30,"staggers_per_fight":1.7,"win_rate":0.3}
SUMMARY {"arm":"wpn.short.sickle","enc":"bandits","enemy_swings_per_fight":18.7,"guard_breaks_per_fight":0.0,"hits_per_fight":15.1,"hits_taken_per_fight":5.8,"mean_hp_left":0.14,"mean_time_s":35.1,"mean_win_s":42.9,"parries_per_fight":0.0,"policy":"skilled","ripostes_per_fight":1.3,"runs":30,"staggers_per_fight":3.0,"win_rate":0.43}
SUMMARY {"arm":"wpn.blunt.maul","enc":"bandits","enemy_swings_per_fight":15.3,"guard_breaks_per_fight":0.0,"hits_per_fight":7.4,"hits_taken_per_fight":5.2,"mean_hp_left":0.15,"mean_time_s":32.8,"mean_win_s":35.4,"parries_per_fight":0.1,"policy":"skilled","ripostes_per_fight":0.0,"runs":30,"staggers_per_fight":5.0,"win_rate":0.6}
SUMMARY {"arm":"ash_spear","enc":"bandits","enemy_swings_per_fight":11.9,"guard_breaks_per_fight":0.0,"hits_per_fight":12.1,"hits_taken_per_fight":4.3,"mean_hp_left":0.32,"mean_time_s":29.5,"mean_win_s":30.3,"parries_per_fight":0.2,"policy":"skilled","ripostes_per_fight":2.0,"runs":30,"staggers_per_fight":3.8,"win_rate":0.9}
```

## Change (14:22 UTC, from REQ_1222_141521_weapons-point)
Job 3 (bandits) had only reached run 10 of wpn.blade.great, so it was restarted as `wpn.blade.great,bastard_longsword` (thin and stiletto left out). The two point jobs (thin + stiletto vs aldric and vs bandits, on f2331f51) follow; they are answered in RES_1222_141521_weapons-point.md.

## Part 4 (14:33 UTC): job 6 (aldric; dagger, mace+heater_shield, flail, lucerne) — exit 0, 1315 s, all four arms accepted, 0 SCRIPT ERROR
```
SUMMARY {"arm":"wpn.short.dagger","enc":"aldric","enemy_swings_per_fight":8.5,"guard_breaks_per_fight":0.0,"hits_per_fight":14.2,"hits_taken_per_fight":1.1,"mean_hp_left":0.5,"mean_time_s":22.6,"mean_win_s":23.2,"parries_per_fight":0.0,"policy":"skilled","ripostes_per_fight":0.4,"runs":30,"staggers_per_fight":0.8,"win_rate":0.5}
SUMMARY {"arm":"wpn.blunt.mace+heater_shield","enc":"aldric","enemy_swings_per_fight":7.7,"guard_breaks_per_fight":0.0,"hits_per_fight":10.1,"hits_taken_per_fight":1.0,"mean_hp_left":0.7,"mean_time_s":23.0,"mean_win_s":21.6,"parries_per_fight":0.2,"policy":"skilled","ripostes_per_fight":1.0,"runs":30,"staggers_per_fight":2.8,"win_rate":0.7}
SUMMARY {"arm":"wpn.blunt.flail","enc":"aldric","enemy_swings_per_fight":1.9,"guard_breaks_per_fight":0.0,"hits_per_fight":8.5,"hits_taken_per_fight":0.4,"mean_hp_left":1.0,"mean_time_s":11.1,"mean_win_s":11.1,"parries_per_fight":0.1,"policy":"skilled","ripostes_per_fight":2.8,"runs":30,"staggers_per_fight":4.2,"win_rate":1.0}
SUMMARY {"arm":"wpn.polearm.lucerne","enc":"aldric","enemy_swings_per_fight":2.0,"guard_breaks_per_fight":0.0,"hits_per_fight":5.1,"hits_taken_per_fight":0.7,"mean_hp_left":1.0,"mean_time_s":7.8,"mean_win_s":7.8,"parries_per_fight":0.1,"policy":"skilled","ripostes_per_fight":0.9,"runs":30,"staggers_per_fight":2.2,"win_rate":1.0}
```

## Part 5 (14:37 UTC): job 3 (bandits; great, bastard_longsword — thin and stiletto left out as asked) — exit 0, 1031 s, 0 SCRIPT ERROR
```
SUMMARY {"arm":"wpn.blade.great","enc":"bandits","enemy_swings_per_fight":8.5,"guard_breaks_per_fight":0.0,"hits_per_fight":6.4,"hits_taken_per_fight":3.1,"mean_hp_left":0.5,"mean_time_s":31.2,"mean_win_s":31.5,"parries_per_fight":0.4,"policy":"skilled","ripostes_per_fight":1.1,"runs":30,"staggers_per_fight":2.7,"win_rate":0.97}
SUMMARY {"arm":"bastard_longsword","enc":"bandits","enemy_swings_per_fight":11.2,"guard_breaks_per_fight":0.0,"hits_per_fight":9.6,"hits_taken_per_fight":4.2,"mean_hp_left":0.36,"mean_time_s":28.4,"mean_win_s":30.1,"parries_per_fight":0.8,"policy":"skilled","ripostes_per_fight":1.8,"runs":30,"staggers_per_fight":3.7,"win_rate":0.83}
```
Still to come: job 5 and 7 (runner A, after the weapons-point aldric job), job 8 (runner B), then the weapons-point bandits job and one more try of job 2.

## Part 6 (14:52 UTC): job 5 (aldric; arming_sword+heater_shield, ...) CRASHED after 93 s (1 fight)
Same as job 2: `The caller thread can't call the function propagate_notification() on this node`, then signal 11. That is 3 crashes in 7 aldric jobs (jobs 4, 6 and the weapons-point aldric job ran through). GT retries job 5 after job 7.

## Part 7 (15:07 UTC): job 7 (aldric; boar_spear, halberd, glaive, chopper) — exit 0, 1001 s, all four arms accepted, 0 SCRIPT ERROR
```
SUMMARY {"arm":"wpn.polearm.boar_spear","enc":"aldric","enemy_swings_per_fight":4.3,"guard_breaks_per_fight":0.0,"hits_per_fight":11.0,"hits_taken_per_fight":1.0,"mean_hp_left":1.0,"mean_time_s":13.2,"mean_win_s":13.2,"parries_per_fight":0.1,"policy":"skilled","ripostes_per_fight":1.7,"runs":30,"staggers_per_fight":2.8,"win_rate":1.0}
SUMMARY {"arm":"halberd","enc":"aldric","enemy_swings_per_fight":0.4,"guard_breaks_per_fight":0.0,"hits_per_fight":5.1,"hits_taken_per_fight":0.1,"mean_hp_left":1.0,"mean_time_s":5.6,"mean_win_s":5.6,"parries_per_fight":0.1,"policy":"skilled","ripostes_per_fight":2.0,"runs":30,"staggers_per_fight":4.4,"win_rate":1.0}
SUMMARY {"arm":"wpn.polearm.glaive","enc":"aldric","enemy_swings_per_fight":0.5,"guard_breaks_per_fight":0.0,"hits_per_fight":7.0,"hits_taken_per_fight":0.1,"mean_hp_left":1.0,"mean_time_s":7.4,"mean_win_s":7.4,"parries_per_fight":0.1,"policy":"skilled","ripostes_per_fight":2.8,"runs":30,"staggers_per_fight":3.9,"win_rate":1.0}
SUMMARY {"arm":"wpn.blade.chopper","enc":"aldric","enemy_swings_per_fight":8.1,"guard_breaks_per_fight":0.0,"hits_per_fight":12.2,"hits_taken_per_fight":1.0,"mean_hp_left":0.7,"mean_time_s":22.6,"mean_win_s":22.1,"parries_per_fight":0.0,"policy":"skilled","ripostes_per_fight":1.3,"runs":30,"staggers_per_fight":2.2,"win_rate":0.7}
```
Job 5 retry started (runner A).

## Part 8 (15:13 UTC): job 8 (bandits; arming_sword+heater_shield, curved+buckler, chopper, flail) — exit 0, 2240 s, all four arms accepted, 0 SCRIPT ERROR
```
SUMMARY {"arm":"arming_sword+heater_shield","enc":"bandits","enemy_swings_per_fight":14.2,"guard_breaks_per_fight":0.0,"hits_per_fight":13.2,"hits_taken_per_fight":4.4,"mean_hp_left":0.32,"mean_time_s":33.7,"mean_win_s":33.8,"parries_per_fight":0.1,"policy":"skilled","ripostes_per_fight":2.6,"runs":30,"staggers_per_fight":4.1,"win_rate":0.97}
SUMMARY {"arm":"wpn.blade.curved+buckler","enc":"bandits","enemy_swings_per_fight":14.0,"guard_breaks_per_fight":0.0,"hits_per_fight":13.1,"hits_taken_per_fight":4.2,"mean_hp_left":0.32,"mean_time_s":33.1,"mean_win_s":33.5,"parries_per_fight":0.2,"policy":"skilled","ripostes_per_fight":2.6,"runs":30,"staggers_per_fight":4.0,"win_rate":0.93}
SUMMARY {"arm":"wpn.blade.chopper","enc":"bandits","enemy_swings_per_fight":16.1,"guard_breaks_per_fight":0.0,"hits_per_fight":12.2,"hits_taken_per_fight":5.2,"mean_hp_left":0.28,"mean_time_s":35.7,"mean_win_s":36.7,"parries_per_fight":0.2,"policy":"skilled","ripostes_per_fight":2.3,"runs":30,"staggers_per_fight":3.6,"win_rate":0.9}
SUMMARY {"arm":"wpn.blunt.flail","enc":"bandits","enemy_swings_per_fight":15.0,"guard_breaks_per_fight":0.0,"hits_per_fight":11.9,"hits_taken_per_fight":5.2,"mean_hp_left":0.27,"mean_time_s":35.7,"mean_win_s":36.5,"parries_per_fight":0.0,"policy":"skilled","ripostes_per_fight":2.2,"runs":30,"staggers_per_fight":5.3,"win_rate":0.93}
```
Left: job 5 retry (running, runner A) and one more try of job 2 (runner B, after the weapons-point bandits job).

## Part 9 (15:30 UTC): job 5 retry (aldric; arming_sword+heater_shield, curved+buckler, great_dane_axe, heavy.axe+heater_shield) — exit 0, 1303 s, all four arms accepted, 0 SCRIPT ERROR
```
SUMMARY {"arm":"arming_sword+heater_shield","enc":"aldric","enemy_swings_per_fight":5.8,"guard_breaks_per_fight":0.0,"hits_per_fight":13.0,"hits_taken_per_fight":0.6,"mean_hp_left":0.97,"mean_time_s":15.0,"mean_win_s":14.8,"parries_per_fight":0.1,"policy":"skilled","ripostes_per_fight":1.5,"runs":30,"staggers_per_fight":2.0,"win_rate":0.97}
SUMMARY {"arm":"wpn.blade.curved+buckler","enc":"aldric","enemy_swings_per_fight":8.1,"guard_breaks_per_fight":0.1,"hits_per_fight":13.5,"hits_taken_per_fight":0.7,"mean_hp_left":0.53,"mean_time_s":20.7,"mean_win_s":19.1,"parries_per_fight":0.0,"policy":"skilled","ripostes_per_fight":0.8,"runs":30,"staggers_per_fight":1.3,"win_rate":0.53}
SUMMARY {"arm":"great_dane_axe","enc":"aldric","enemy_swings_per_fight":2.0,"guard_breaks_per_fight":0.0,"hits_per_fight":5.6,"hits_taken_per_fight":0.6,"mean_hp_left":1.0,"mean_time_s":8.2,"mean_win_s":8.2,"parries_per_fight":0.4,"policy":"skilled","ripostes_per_fight":1.5,"runs":30,"staggers_per_fight":2.3,"win_rate":1.0}
SUMMARY {"arm":"wpn.heavy.axe+heater_shield","enc":"aldric","enemy_swings_per_fight":5.7,"guard_breaks_per_fight":0.0,"hits_per_fight":8.5,"hits_taken_per_fight":0.7,"mean_hp_left":0.83,"mean_time_s":17.3,"mean_win_s":17.2,"parries_per_fight":0.0,"policy":"skilled","ripostes_per_fight":0.8,"runs":30,"staggers_per_fight":2.4,"win_rate":0.83}
```
Left: one more try of job 2 (runner B, after the weapons-point bandits job).

## Part 10 (15:58 UTC): job 2 third try (aldric; knife, sickle, maul, ash_spear) — exit 0, 1549 s, all four arms accepted, 0 SCRIPT ERROR. The table is complete.
```
SUMMARY {"arm":"wpn.short.knife","enc":"aldric","enemy_swings_per_fight":7.8,"guard_breaks_per_fight":0.0,"hits_per_fight":11.4,"hits_taken_per_fight":1.0,"mean_hp_left":0.1,"mean_time_s":20.8,"mean_win_s":28.8,"parries_per_fight":0.0,"policy":"skilled","ripostes_per_fight":0.1,"runs":30,"staggers_per_fight":0.5,"win_rate":0.1}
SUMMARY {"arm":"wpn.short.sickle","enc":"aldric","enemy_swings_per_fight":8.8,"guard_breaks_per_fight":0.0,"hits_per_fight":12.7,"hits_taken_per_fight":1.0,"mean_hp_left":0.43,"mean_time_s":24.3,"mean_win_s":26.5,"parries_per_fight":0.0,"policy":"skilled","ripostes_per_fight":0.2,"runs":30,"staggers_per_fight":1.2,"win_rate":0.43}
SUMMARY {"arm":"wpn.blunt.maul","enc":"aldric","enemy_swings_per_fight":1.8,"guard_breaks_per_fight":0.0,"hits_per_fight":6.0,"hits_taken_per_fight":1.1,"mean_hp_left":0.97,"mean_time_s":11.4,"mean_win_s":11.0,"parries_per_fight":0.0,"policy":"skilled","ripostes_per_fight":0.0,"runs":30,"staggers_per_fight":5.0,"win_rate":0.97}
SUMMARY {"arm":"ash_spear","enc":"aldric","enemy_swings_per_fight":4.5,"guard_breaks_per_fight":0.0,"hits_per_fight":11.6,"hits_taken_per_fight":1.1,"mean_hp_left":1.0,"mean_time_s":13.5,"mean_win_s":13.5,"parries_per_fight":0.0,"policy":"skilled","ripostes_per_fight":1.7,"runs":30,"staggers_per_fight":2.2,"win_rate":1.0}
```
Crash tally for this table: 3 of 8 aldric runs in this table crashed (job 2 twice, job 5 once; plus 0 of 1 in weapons-point), 0 of 4 bandits runs; every crash is the propagate_notification-from-a-thread error then signal 11.
