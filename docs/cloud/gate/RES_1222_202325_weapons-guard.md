# Result 1222_202325_weapons-guard (part, 20:42 UTC)
- branch: claude/fix-playtest2-fights @ b7e024ed (AFTER), 7913eaf7 (BEFORE); Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 1 pass, 0 red; SCRIPT ERROR 0; leaks at exit: none

- The suites of this request run on 996f4ee5: RES_1222_203833_weapons-guard2.md. data_tools ran on b7e024ed before that note came.

Fights, arming sword and heater, 10 runs each (BEFORE = 7913eaf7, AFTER = b7e024ed):
```
AFTER_careless
SUMMARY {"arm":"arming_sword+heater_shield","enc":"aldric","enemy_swings_per_fight":3.4,"guard_breaks_per_fight":0.0,"hits_per_fight":8.9,"hits_taken_per_fight":2.8,"mean_hp_left":0.2,"mean_time_s":8.4,"mean_win_s":10.3,"parries_per_fight":0.0,"policy":"careless","ripostes_per_fight":1.0,"runs":10,"staggers_per_fight":1.3,"win_rate":0.2}
BEFORE_careless
SUMMARY {"arm":"arming_sword+heater_shield","enc":"aldric","enemy_swings_per_fight":3.4,"guard_breaks_per_fight":0.0,"hits_per_fight":8.9,"hits_taken_per_fight":2.8,"mean_hp_left":0.2,"mean_time_s":8.4,"mean_win_s":10.3,"parries_per_fight":0.0,"policy":"careless","ripostes_per_fight":1.0,"runs":10,"staggers_per_fight":1.3,"win_rate":0.2}
SUMMARY {"arm":"arming_sword+heater_shield","enc":"bandits","enemy_swings_per_fight":9.7,"guard_breaks_per_fight":0.0,"hits_per_fight":11.8,"hits_taken_per_fight":4.3,"mean_hp_left":0.28,"mean_time_s":21.8,"mean_win_s":24.6,"parries_per_fight":0.0,"policy":"careless","ripostes_per_fight":2.0,"runs":10,"staggers_per_fight":3.2,"win_rate":0.7}
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| data_tools | PASS | 565 | 0.9 |  |

To come: fights_careless_AFTER, fights_careless_BEFORE, fights_guard_AFTER, fights_guard_BEFORE, fights_skilled_AFTER, fights_skilled_BEFORE
