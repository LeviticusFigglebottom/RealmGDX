# Result 1222_100137_weapons-table (in parts)
- branch: claude/prod-weapons @ eae0daab0582c89289d24b5bbe9184c44df19e60; Godot 4.8-beta5 Linux headless, `--fixed-fps 60`, niced, one job at a time beside the queue
- pace: about 40 min a group of 4 weapons x 30 fights here, so all 10 jobs take ~7 h. Parts are appended below as each job ends.

## Part 0 (10:50 UTC)
- bandits group 1 ran to the end (exit 0, 2406 s, 120 RESULT lines, all four arms accepted), but GT lost its SUMMARY lines: they are written to the `out=` file, and GT had pointed `out=` into a temporary user dir it deleted. Fixed (out now goes to GT's log folder); bandits group 1 is rerun last. Order now: bandits 2-5, aldric 1-5, bandits 1.

## Part 1 (11:26 UTC): bandits, group 2 — exit 0, 2090 s, all four arms accepted, 0 SCRIPT ERROR
```
SUMMARY {"arm":"bastard_longsword","enc":"bandits","enemy_swings_per_fight":14.1,"guard_breaks_per_fight":0.0,"hits_per_fight":8.7,"hits_taken_per_fight":5.3,"mean_hp_left":0.18,"mean_time_s":32.0,"mean_win_s":36.2,"parries_per_fight":0.8,"policy":"skilled","ripostes_per_fight":2.0,"runs":30,"staggers_per_fight":3.5,"win_rate":0.7}
SUMMARY {"arm":"wpn.blade.great","enc":"bandits","enemy_swings_per_fight":11.1,"guard_breaks_per_fight":0.0,"hits_per_fight":7.5,"hits_taken_per_fight":3.8,"mean_hp_left":0.38,"mean_time_s":27.5,"mean_win_s":29.2,"parries_per_fight":0.3,"policy":"skilled","ripostes_per_fight":1.6,"runs":30,"staggers_per_fight":4.0,"win_rate":0.83}
SUMMARY {"arm":"great_dane_axe","enc":"bandits","enemy_swings_per_fight":10.4,"guard_breaks_per_fight":0.0,"hits_per_fight":8.5,"hits_taken_per_fight":3.8,"mean_hp_left":0.37,"mean_time_s":27.7,"mean_win_s":27.4,"parries_per_fight":0.0,"policy":"skilled","ripostes_per_fight":1.8,"runs":30,"staggers_per_fight":4.7,"win_rate":0.9}
SUMMARY {"arm":"wpn.heavy.axe+heater_shield","enc":"bandits","enemy_swings_per_fight":13.7,"guard_breaks_per_fight":0.0,"hits_per_fight":9.5,"hits_taken_per_fight":3.7,"mean_hp_left":0.4,"mean_time_s":32.3,"mean_win_s":33.7,"parries_per_fight":0.1,"policy":"skilled","ripostes_per_fight":1.5,"runs":30,"staggers_per_fight":4.0,"win_rate":0.9}
```

## Part 2 (11:58 UTC): bandits, group 3 — exit 0, 1962 s, all four arms accepted, 0 SCRIPT ERROR
```
SUMMARY {"arm":"wpn.short.knife","enc":"bandits","enemy_swings_per_fight":18.2,"guard_breaks_per_fight":0.0,"hits_per_fight":15.3,"hits_taken_per_fight":5.9,"mean_hp_left":0.04,"mean_time_s":30.5,"mean_win_s":50.0,"parries_per_fight":0.1,"policy":"skilled","ripostes_per_fight":0.7,"runs":30,"staggers_per_fight":1.6,"win_rate":0.13}
SUMMARY {"arm":"wpn.short.dagger","enc":"bandits","enemy_swings_per_fight":17.4,"guard_breaks_per_fight":0.0,"hits_per_fight":16.3,"hits_taken_per_fight":4.9,"mean_hp_left":0.25,"mean_time_s":35.3,"mean_win_s":41.4,"parries_per_fight":0.1,"policy":"skilled","ripostes_per_fight":0.9,"runs":30,"staggers_per_fight":2.0,"win_rate":0.63}
SUMMARY {"arm":"wpn.short.stiletto","enc":"bandits","enemy_swings_per_fight":17.5,"guard_breaks_per_fight":0.0,"hits_per_fight":13.8,"hits_taken_per_fight":4.9,"mean_hp_left":0.21,"mean_time_s":33.2,"mean_win_s":40.0,"parries_per_fight":0.1,"policy":"skilled","ripostes_per_fight":0.1,"runs":30,"staggers_per_fight":0.4,"win_rate":0.57}
SUMMARY {"arm":"wpn.short.sickle","enc":"bandits","enemy_swings_per_fight":18.4,"guard_breaks_per_fight":0.0,"hits_per_fight":14.7,"hits_taken_per_fight":6.4,"mean_hp_left":0.03,"mean_time_s":31.2,"mean_win_s":52.2,"parries_per_fight":0.0,"policy":"skilled","ripostes_per_fight":0.8,"runs":30,"staggers_per_fight":1.7,"win_rate":0.17}
```

## Part 3 (12:28 UTC): bandits, group 4 — exit 0, 1751 s, all four arms accepted, 0 SCRIPT ERROR
```
SUMMARY {"arm":"wpn.blunt.mace+heater_shield","enc":"bandits","enemy_swings_per_fight":14.2,"guard_breaks_per_fight":0.0,"hits_per_fight":11.6,"hits_taken_per_fight":4.5,"mean_hp_left":0.29,"mean_time_s":33.6,"mean_win_s":35.4,"parries_per_fight":0.0,"policy":"skilled","ripostes_per_fight":2.1,"runs":30,"staggers_per_fight":4.8,"win_rate":0.83}
SUMMARY {"arm":"wpn.blunt.flail","enc":"bandits","enemy_swings_per_fight":16.2,"guard_breaks_per_fight":0.0,"hits_per_fight":11.1,"hits_taken_per_fight":4.9,"mean_hp_left":0.33,"mean_time_s":39.8,"mean_win_s":37.1,"parries_per_fight":0.0,"policy":"skilled","ripostes_per_fight":2.2,"runs":30,"staggers_per_fight":5.1,"win_rate":0.7}
SUMMARY {"arm":"wpn.polearm.lucerne","enc":"bandits","enemy_swings_per_fight":9.9,"guard_breaks_per_fight":0.0,"hits_per_fight":8.0,"hits_taken_per_fight":3.4,"mean_hp_left":0.47,"mean_time_s":27.5,"mean_win_s":26.6,"parries_per_fight":0.2,"policy":"skilled","ripostes_per_fight":0.4,"runs":30,"staggers_per_fight":4.2,"win_rate":0.9}
SUMMARY {"arm":"wpn.blunt.maul","enc":"bandits","enemy_swings_per_fight":12.5,"guard_breaks_per_fight":0.0,"hits_per_fight":5.1,"hits_taken_per_fight":5.9,"mean_hp_left":0.07,"mean_time_s":24.5,"mean_win_s":36.9,"parries_per_fight":0.1,"policy":"skilled","ripostes_per_fight":0.0,"runs":30,"staggers_per_fight":3.2,"win_rate":0.27}
```

## Part 4 (12:53 UTC): bandits, group 5 — exit 0, 1466 s, all four arms accepted, 0 SCRIPT ERROR
```
SUMMARY {"arm":"ash_spear","enc":"bandits","enemy_swings_per_fight":13.4,"guard_breaks_per_fight":0.0,"hits_per_fight":12.9,"hits_taken_per_fight":5.3,"mean_hp_left":0.2,"mean_time_s":30.1,"mean_win_s":32.8,"parries_per_fight":0.0,"policy":"skilled","ripostes_per_fight":1.9,"runs":30,"staggers_per_fight":3.9,"win_rate":0.67}
SUMMARY {"arm":"wpn.polearm.boar_spear","enc":"bandits","enemy_swings_per_fight":11.3,"guard_breaks_per_fight":0.0,"hits_per_fight":11.5,"hits_taken_per_fight":3.7,"mean_hp_left":0.37,"mean_time_s":28.4,"mean_win_s":29.0,"parries_per_fight":0.2,"policy":"skilled","ripostes_per_fight":1.8,"runs":30,"staggers_per_fight":4.8,"win_rate":0.9}
SUMMARY {"arm":"halberd","enc":"bandits","enemy_swings_per_fight":8.5,"guard_breaks_per_fight":0.0,"hits_per_fight":8.5,"hits_taken_per_fight":2.8,"mean_hp_left":0.55,"mean_time_s":24.3,"mean_win_s":24.3,"parries_per_fight":0.1,"policy":"skilled","ripostes_per_fight":2.0,"runs":30,"staggers_per_fight":4.8,"win_rate":1.0}
SUMMARY {"arm":"wpn.polearm.glaive","enc":"bandits","enemy_swings_per_fight":9.9,"guard_breaks_per_fight":0.0,"hits_per_fight":10.1,"hits_taken_per_fight":3.3,"mean_hp_left":0.46,"mean_time_s":27.4,"mean_win_s":27.4,"parries_per_fight":0.2,"policy":"skilled","ripostes_per_fight":2.0,"runs":30,"staggers_per_fight":5.1,"win_rate":0.97}
```

## Part 5 (13:27 UTC): aldric, group 1 — ran to the end, all four arms accepted, 0 SCRIPT ERROR (its exit code was not captured: GT swapped its runner script while it ran)
```
SUMMARY {"arm":"arming_sword+heater_shield","enc":"aldric","enemy_swings_per_fight":5.8,"guard_breaks_per_fight":0.0,"hits_per_fight":13.0,"hits_taken_per_fight":0.6,"mean_hp_left":0.97,"mean_time_s":15.0,"mean_win_s":14.8,"parries_per_fight":0.1,"policy":"skilled","ripostes_per_fight":1.5,"runs":30,"staggers_per_fight":2.0,"win_rate":0.97}
SUMMARY {"arm":"wpn.blade.curved+buckler","enc":"aldric","enemy_swings_per_fight":8.1,"guard_breaks_per_fight":0.0,"hits_per_fight":13.7,"hits_taken_per_fight":0.8,"mean_hp_left":0.5,"mean_time_s":20.7,"mean_win_s":19.1,"parries_per_fight":0.0,"policy":"skilled","ripostes_per_fight":0.8,"runs":30,"staggers_per_fight":1.2,"win_rate":0.5}
SUMMARY {"arm":"wpn.blade.thin","enc":"aldric","enemy_swings_per_fight":8.1,"guard_breaks_per_fight":0.0,"hits_per_fight":17.6,"hits_taken_per_fight":1.0,"mean_hp_left":0.53,"mean_time_s":20.3,"mean_win_s":25.0,"parries_per_fight":3.0,"policy":"skilled","ripostes_per_fight":3.0,"runs":30,"staggers_per_fight":0.2,"win_rate":0.53}
SUMMARY {"arm":"wpn.blade.chopper","enc":"aldric","enemy_swings_per_fight":6.8,"guard_breaks_per_fight":0.0,"hits_per_fight":11.6,"hits_taken_per_fight":0.7,"mean_hp_left":0.83,"mean_time_s":18.8,"mean_win_s":18.0,"parries_per_fight":0.0,"policy":"skilled","ripostes_per_fight":1.5,"runs":30,"staggers_per_fight":2.4,"win_rate":0.83}
```
Next: aldric 2, aldric 3 (dagger, stiletto), aldric 4 (mace+heater_shield, flail, lucerne), aldric 5 (boar_spear, halberd, glaive), then the bandits group 1 rerun.

## Closed (13:31 UTC)
Stopped as asked by REQ_1222_132550_weapons-table2: aldric group 2 was running and is dropped (no SUMMARY written); aldric 3-5 and the bandits group 1 rerun are not run. Parts 1-5 above are the whole result of this request. The new table runs as RES_1222_132550_weapons-table2.md (two niced runners: jobs 1 and 2 first).
