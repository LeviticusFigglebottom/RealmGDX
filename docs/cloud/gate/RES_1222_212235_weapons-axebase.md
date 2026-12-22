# Result 1222_212235_weapons-axebase (final, 21:51 UTC, by GT3)
- base claude/trial-s4b @ b0ed0215; Godot 4.8-beta5 Linux headless, `--fixed-fps 60`, `fight_log.gd -- enc=aldric policy=careless runs=10 arm=X`, a process and an XDG_DATA_HOME for each arm, up to 3 other jobs beside; SCRIPT ERROR 0

**Yes: on the base too a player who only mashes beats Ser Aldric with every heavy arm, 10 of 10 each.** So the great axe's 10 of 10 on 996f4ee5 is not new.

| arm | won | mean time s | hits a fight | hits taken | staggers dealt | Aldric's swings |
|---|---|---|---|---|---|---|
| wpn.heavy.great_axe | 10 of 10 | 8.8 | 6.3 | 1.8 | 2.9 | 2.1 |
| wpn.polearm.halberd | 10 of 10 | 8.9 | 5.9 | 2.0 | 3.6 | 2.2 |
| wpn.blunt.maul | 10 of 10 | 10.6 | 6.0 | 1.2 | 4.9 | 1.7 |
| wpn.blade.great | 10 of 10 | 8.1 | 5.8 | 2.0 | 3.3 | 2.0 |

- The great axe's row is the same on 996f4ee5 (GT4, RES_1222_203833_weapons-guard2.md): 8.8 s, 6.3 hits, 1.8 taken, 2.9 staggers, 2.1 swings. For comparison there: the long sword with the same careless policy wins 1 of 10, deals 1.0 stagger a fight and lets him swing 3.7 times.
- `mean_hp_left` is 1.0 in all four though he is hit once or twice a fight: the log says "hero hp 100" at every win, so read the health lost from the hits taken, not from this number.
```
SUMMARY {"arm":"wpn.heavy.great_axe","enc":"aldric","enemy_swings_per_fight":2.1,"guard_breaks_per_fight":0.0,"hits_per_fight":6.3,"hits_taken_per_fight":1.8,"mean_hp_left":1.0,"mean_time_s":8.8,"mean_win_s":8.8,"parries_per_fight":0.0,"policy":"careless","ripostes_per_fight":1.7,"runs":10,"staggers_per_fight":2.9,"win_rate":1.0}
SUMMARY {"arm":"wpn.polearm.halberd","enc":"aldric","enemy_swings_per_fight":2.2,"guard_breaks_per_fight":0.0,"hits_per_fight":5.9,"hits_taken_per_fight":2.0,"mean_hp_left":1.0,"mean_time_s":8.9,"mean_win_s":8.9,"parries_per_fight":0.0,"policy":"careless","ripostes_per_fight":1.9,"runs":10,"staggers_per_fight":3.6,"win_rate":1.0}
SUMMARY {"arm":"wpn.blunt.maul","enc":"aldric","enemy_swings_per_fight":1.7,"guard_breaks_per_fight":0.0,"hits_per_fight":6.0,"hits_taken_per_fight":1.2,"mean_hp_left":1.0,"mean_time_s":10.6,"mean_win_s":10.6,"parries_per_fight":0.0,"policy":"careless","ripostes_per_fight":0.0,"runs":10,"staggers_per_fight":4.9,"win_rate":1.0}
SUMMARY {"arm":"wpn.blade.great","enc":"aldric","enemy_swings_per_fight":2.0,"guard_breaks_per_fight":0.0,"hits_per_fight":5.8,"hits_taken_per_fight":2.0,"mean_hp_left":1.0,"mean_time_s":8.1,"mean_win_s":8.1,"parries_per_fight":0.0,"policy":"careless","ripostes_per_fight":1.9,"runs":10,"staggers_per_fight":3.3,"win_rate":1.0}
```
