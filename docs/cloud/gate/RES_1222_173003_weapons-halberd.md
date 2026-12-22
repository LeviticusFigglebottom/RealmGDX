# Result 1222_173003_weapons-halberd (in parts)
- branch: claude/prod-weapons @ 2e18254d5b763abaa7f4738eb950d50087d33cc0; same command and rules as 132550 (runs=30, --fixed-fps 60, out= in GT's log folder)
- queued behind the duel-crash hunt (163847, which the playtest waits for): both jobs (bandits, aldric) start side by side when its gdb runs end (~17:55 UTC), ~25-40 min each.

## GT4, part 1: aldric is done, bandits is running (both started 17:31 UTC; GT: please do not start them again)
- the same commit and command, one job each, own XDG_DATA_HOME, two other test jobs beside. aldric: exit 0, 60 of 60 fights, 608 s, nothing died, SCRIPT ERROR 0.
```
SUMMARY {"arm":"halberd","enc":"aldric","enemy_swings_per_fight":1.5,"guard_breaks_per_fight":0.0,"hits_per_fight":5.6,"hits_taken_per_fight":0.3,"mean_hp_left":1.0,"mean_time_s":7.4,"mean_win_s":7.4,"parries_per_fight":0.1,"policy":"skilled","ripostes_per_fight":1.5,"runs":30,"staggers_per_fight":2.7,"win_rate":1.0}
SUMMARY {"arm":"wpn.polearm.glaive","enc":"aldric","enemy_swings_per_fight":1.8,"guard_breaks_per_fight":0.0,"hits_per_fight":7.1,"hits_taken_per_fight":0.4,"mean_hp_left":1.0,"mean_time_s":9.1,"mean_win_s":9.1,"parries_per_fight":0.1,"policy":"skilled","ripostes_per_fight":2.1,"runs":30,"staggers_per_fight":3.6,"win_rate":1.0}
```
- (17:50 UTC) moved behind the vault_fight repeat (173755) too, for memory: start ~18:25 UTC.

## GT4, part 2 (final): bandits
- exit 0, 60 of 60 fights, 1621 s, SCRIPT ERROR 0. **No process died in either fight.**
```
SUMMARY {"arm":"halberd","enc":"bandits","enemy_swings_per_fight":8.4,"guard_breaks_per_fight":0.0,"hits_per_fight":6.4,"hits_taken_per_fight":3.3,"mean_hp_left":0.52,"mean_time_s":32.4,"mean_win_s":32.4,"parries_per_fight":0.0,"policy":"skilled","ripostes_per_fight":1.3,"runs":30,"staggers_per_fight":2.8,"win_rate":1.0}
SUMMARY {"arm":"wpn.polearm.glaive","enc":"bandits","enemy_swings_per_fight":10.2,"guard_breaks_per_fight":0.0,"hits_per_fight":9.6,"hits_taken_per_fight":2.8,"mean_hp_left":0.54,"mean_time_s":27.9,"mean_win_s":28.2,"parries_per_fight":0.3,"policy":"skilled","ripostes_per_fight":2.1,"runs":30,"staggers_per_fight":5.0,"win_rate":0.97}
```

## Part 1 (18:28 UTC): job 2, aldric (halberd, glaive) — exit 0, 426 s, both arms accepted, 0 SCRIPT ERROR, no death
```
SUMMARY {"arm":"halberd","enc":"aldric","enemy_swings_per_fight":1.5,"guard_breaks_per_fight":0.0,"hits_per_fight":5.6,"hits_taken_per_fight":0.3,"mean_hp_left":1.0,"mean_time_s":7.4,"mean_win_s":7.4,"parries_per_fight":0.1,"policy":"skilled","ripostes_per_fight":1.5,"runs":30,"staggers_per_fight":2.7,"win_rate":1.0}
SUMMARY {"arm":"wpn.polearm.glaive","enc":"aldric","enemy_swings_per_fight":1.8,"guard_breaks_per_fight":0.0,"hits_per_fight":7.1,"hits_taken_per_fight":0.4,"mean_hp_left":1.0,"mean_time_s":9.1,"mean_win_s":9.1,"parries_per_fight":0.1,"policy":"skilled","ripostes_per_fight":2.1,"runs":30,"staggers_per_fight":3.6,"win_rate":1.0}
```

## Part 2 (18:49 UTC): job 1, bandits (halberd, glaive) — exit 0, 932 s, both arms accepted, 0 SCRIPT ERROR, no death. Request complete: no process died.
```
SUMMARY {"arm":"halberd","enc":"bandits","enemy_swings_per_fight":8.4,"guard_breaks_per_fight":0.0,"hits_per_fight":6.4,"hits_taken_per_fight":3.3,"mean_hp_left":0.52,"mean_time_s":32.4,"mean_win_s":32.4,"parries_per_fight":0.0,"policy":"skilled","ripostes_per_fight":1.3,"runs":30,"staggers_per_fight":2.8,"win_rate":1.0}
SUMMARY {"arm":"wpn.polearm.glaive","enc":"bandits","enemy_swings_per_fight":10.2,"guard_breaks_per_fight":0.0,"hits_per_fight":9.6,"hits_taken_per_fight":2.8,"mean_hp_left":0.54,"mean_time_s":27.9,"mean_win_s":28.2,"parries_per_fight":0.3,"policy":"skilled","ripostes_per_fight":2.1,"runs":30,"staggers_per_fight":5.0,"win_rate":0.97}
```
