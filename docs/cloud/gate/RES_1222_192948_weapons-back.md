# Result 1222_192948_weapons-back (final)
- branch: claude/prod-weapons-back @ 446875fe; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- **All three measurements done, nothing died.** From behind (policy flank, bandits, 30 fights an arm):

| arm | win_rate | backs a fight | mean_time_s | mean_hp_left | hits taken |
|---|---|---|---|---|---|
| wpn.short.knife | 0.63 | 6.5 | 59.3 | 0.31 | 5.9 |
| wpn.short.dagger | 0.87 | 7.3 | 46.0 | 0.48 | 4.5 |
| wpn.short.sickle | 0.73 | 7.1 | 53.8 | 0.35 | 5.6 |
| wpn.short.stiletto | 0.77 | 4.7 | 47.3 | 0.47 | 4.6 |
| arming_sword+heater_shield | 0.3 | 0.0 | 45.7 | 0.09 | 7.2 |


## Part 1: job 1 (knife, dagger; flank) — exit 0, 1496 s, both arms accepted, 0 SCRIPT ERROR, no death
```
SUMMARY {"arm":"wpn.short.knife","backs_per_fight":6.5,"enc":"bandits","enemy_swings_per_fight":34.0,"guard_breaks_per_fight":0.0,"hits_per_fight":15.3,"hits_taken_per_fight":5.9,"mean_hp_left":0.31,"mean_time_s":59.3,"mean_win_s":57.5,"parries_per_fight":0.0,"policy":"flank","ripostes_per_fight":0.3,"runs":30,"staggers_per_fight":0.9,"win_rate":0.63}
SUMMARY {"arm":"wpn.short.dagger","backs_per_fight":7.3,"enc":"bandits","enemy_swings_per_fight":23.9,"guard_breaks_per_fight":0.0,"hits_per_fight":13.1,"hits_taken_per_fight":4.5,"mean_hp_left":0.48,"mean_time_s":46.0,"mean_win_s":46.8,"parries_per_fight":0.0,"policy":"flank","ripostes_per_fight":0.1,"runs":30,"staggers_per_fight":0.4,"win_rate":0.87}
```

## GT4: measurement 1, 60 of 60 fights, exit 0, 1923 s, SCRIPT ERROR 0
```
SUMMARY {"arm":"wpn.short.knife","backs_per_fight":6.5,"enc":"bandits","enemy_swings_per_fight":34.0,"guard_breaks_per_fight":0.0,"hits_per_fight":15.3,"hits_taken_per_fight":5.9,"mean_hp_left":0.31,"mean_time_s":59.3,"mean_win_s":57.5,"parries_per_fight":0.0,"policy":"flank","ripostes_per_fight":0.3,"runs":30,"staggers_per_fight":0.9,"win_rate":0.63}
SUMMARY {"arm":"wpn.short.dagger","backs_per_fight":7.3,"enc":"bandits","enemy_swings_per_fight":23.9,"guard_breaks_per_fight":0.0,"hits_per_fight":13.1,"hits_taken_per_fight":4.5,"mean_hp_left":0.48,"mean_time_s":46.0,"mean_win_s":46.8,"parries_per_fight":0.0,"policy":"flank","ripostes_per_fight":0.1,"runs":30,"staggers_per_fight":0.4,"win_rate":0.87}
```

## GT4: measurement 2, 60 of 60 fights, exit 0, 1882 s, SCRIPT ERROR 0 (measurement 3 follows)
```
SUMMARY {"arm":"wpn.short.sickle","backs_per_fight":7.1,"enc":"bandits","enemy_swings_per_fight":28.6,"guard_breaks_per_fight":0.0,"hits_per_fight":10.6,"hits_taken_per_fight":5.6,"mean_hp_left":0.35,"mean_time_s":53.8,"mean_win_s":53.1,"parries_per_fight":0.0,"policy":"flank","ripostes_per_fight":0.3,"runs":30,"staggers_per_fight":1.5,"win_rate":0.73}
SUMMARY {"arm":"wpn.short.stiletto","backs_per_fight":4.7,"enc":"bandits","enemy_swings_per_fight":24.8,"guard_breaks_per_fight":0.0,"hits_per_fight":13.6,"hits_taken_per_fight":4.6,"mean_hp_left":0.47,"mean_time_s":47.3,"mean_win_s":45.4,"parries_per_fight":0.0,"policy":"flank","ripostes_per_fight":0.2,"runs":30,"staggers_per_fight":0.3,"win_rate":0.77}
```

## GT4: measurement 3, 30 of 30 fights, exit 0, 732 s, SCRIPT ERROR 0
```
SUMMARY {"arm":"arming_sword+heater_shield","backs_per_fight":0.0,"enc":"bandits","enemy_swings_per_fight":26.5,"guard_breaks_per_fight":0.0,"hits_per_fight":10.0,"hits_taken_per_fight":7.2,"mean_hp_left":0.09,"mean_time_s":45.7,"mean_win_s":52.7,"parries_per_fight":0.0,"policy":"flank","ripostes_per_fight":0.3,"runs":30,"staggers_per_fight":2.1,"win_rate":0.3}
```
