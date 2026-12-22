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
