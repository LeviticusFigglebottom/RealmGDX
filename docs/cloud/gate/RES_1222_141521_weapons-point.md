# Result 1222_141521_weapons-point (in parts)
- branch: claude/prod-weapons @ f2331f51e2ca452afecc7df532f7c870a4b3f1e0; Godot 4.8-beta5 Linux headless
- the 5 quick suites are queued at the front; the two fight jobs (aldric, bandits: thin + stiletto, runs=30) run on the fight runners after their current jobs.

## Part 1 (14:28 UTC): the quick suites — all PASS, SCRIPT ERROR 0
| suite | verdict | seconds |
|---|---|---|
| test_combat_rules | PASS 56 checks | 2 |
| test_directional_live | PASS 133 checks | 3 |
| test_overhaul_p6a_weapons | PASS | 2 |
| test_saddle_fight | PASS 111 checks | 28 |
| test_swing_contact | PASS 30 checks | 105 |

The fight jobs: aldric (thin + stiletto) runs after table2's job 3 on runner A; bandits after jobs 6 and 8 on runner B.

## Part 2 (14:49 UTC): aldric (thin, stiletto) — exit 0, 667 s, both arms accepted, 0 SCRIPT ERROR
```
SUMMARY {"arm":"wpn.blade.thin","enc":"aldric","enemy_swings_per_fight":5.1,"guard_breaks_per_fight":0.0,"hits_per_fight":11.4,"hits_taken_per_fight":0.7,"mean_hp_left":1.0,"mean_time_s":12.3,"mean_win_s":12.3,"parries_per_fight":2.3,"policy":"skilled","ripostes_per_fight":2.3,"runs":30,"staggers_per_fight":0.2,"win_rate":1.0}
SUMMARY {"arm":"wpn.short.stiletto","enc":"aldric","enemy_swings_per_fight":7.7,"guard_breaks_per_fight":0.0,"hits_per_fight":11.9,"hits_taken_per_fight":0.9,"mean_hp_left":0.47,"mean_time_s":19.5,"mean_win_s":22.1,"parries_per_fight":0.0,"policy":"skilled","ripostes_per_fight":0.0,"runs":30,"staggers_per_fight":0.0,"win_rate":0.47}
```
The bandits job follows on runner B after table2's job 8.

## Part 3 (15:33 UTC): bandits (thin, stiletto) — exit 0, 1077 s, both arms accepted, 0 SCRIPT ERROR. This request is complete.
```
SUMMARY {"arm":"wpn.blade.thin","enc":"bandits","enemy_swings_per_fight":12.4,"guard_breaks_per_fight":0.0,"hits_per_fight":13.5,"hits_taken_per_fight":4.0,"mean_hp_left":0.46,"mean_time_s":30.2,"mean_win_s":30.2,"parries_per_fight":1.4,"policy":"skilled","ripostes_per_fight":1.8,"runs":30,"staggers_per_fight":1.8,"win_rate":1.0}
SUMMARY {"arm":"wpn.short.stiletto","enc":"bandits","enemy_swings_per_fight":17.9,"guard_breaks_per_fight":0.0,"hits_per_fight":14.3,"hits_taken_per_fight":4.7,"mean_hp_left":0.21,"mean_time_s":35.3,"mean_win_s":43.0,"parries_per_fight":0.0,"policy":"skilled","ripostes_per_fight":0.2,"runs":30,"staggers_per_fight":0.5,"win_rate":0.53}
```
