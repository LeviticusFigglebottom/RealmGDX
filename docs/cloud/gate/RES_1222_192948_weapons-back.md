# Result 1222_192948_weapons-back (part, 19:38 UTC)
- branch: claude/prod-weapons-back @ 446875fe; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 0 pass, 0 red; SCRIPT ERROR 0; leaks at exit: none

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|

To come: flank_1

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
