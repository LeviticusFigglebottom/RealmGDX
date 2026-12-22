# Result 1222_203833_weapons-guard2 (part, 21:05 UTC)
- branch: claude/fix-playtest2-fights @ 996f4ee5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 10 pass, 0 red; SCRIPT ERROR 0; leaks at exit: fights_careless_wpn.blade.long: WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).; fights_careless_wpn.heavy.great_axe: WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).; fights_guard_wpn.blade.long: WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).; fights_guard_wpn.heavy.great_axe: WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).; test_bout_and_guard: WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).

- The tool knows no `wpn.sword.long` or `wpn.axe.great`; the nearest ids are `wpn.blade.long` and `wpn.heavy.great_axe`.

Two-handed, no shield, 10 runs each:
```
careless_wpn.blade.long
SUMMARY {"arm":"wpn.blade.long","enc":"aldric","enemy_swings_per_fight":3.7,"guard_breaks_per_fight":0.0,"hits_per_fight":7.3,"hits_taken_per_fight":3.2,"mean_hp_left":0.1,"mean_time_s":9.4,"mean_win_s":11.2,"parries_per_fight":0.0,"policy":"careless","ripostes_per_fight":0.8,"runs":10,"staggers_per_fight":1.0,"win_rate":0.1}
SUMMARY {"arm":"wpn.blade.long","enc":"bandits","enemy_swings_per_fight":9.6,"guard_breaks_per_fight":0.0,"hits_per_fight":9.9,"hits_taken_per_fight":4.8,"mean_hp_left":0.23,"mean_time_s":25.2,"mean_win_s":29.6,"parries_per_fight":0.0,"policy":"careless","ripostes_per_fight":1.9,"runs":10,"staggers_per_fight":3.8,"win_rate":0.6}
careless_wpn.heavy.great_axe
SUMMARY {"arm":"wpn.heavy.great_axe","enc":"aldric","enemy_swings_per_fight":2.1,"guard_breaks_per_fight":0.0,"hits_per_fight":6.3,"hits_taken_per_fight":1.8,"mean_hp_left":1.0,"mean_time_s":8.8,"mean_win_s":8.8,"parries_per_fight":0.0,"policy":"careless","ripostes_per_fight":1.7,"runs":10,"staggers_per_fight":2.9,"win_rate":1.0}
SUMMARY {"arm":"wpn.heavy.great_axe","enc":"bandits","enemy_swings_per_fight":8.4,"guard_breaks_per_fight":0.0,"hits_per_fight":8.0,"hits_taken_per_fight":3.9,"mean_hp_left":0.33,"mean_time_s":23.9,"mean_win_s":24.8,"parries_per_fight":0.0,"policy":"careless","ripostes_per_fight":2.4,"runs":10,"staggers_per_fight":4.6,"win_rate":0.9}
guard_wpn.blade.long
SUMMARY {"arm":"wpn.blade.long","enc":"aldric","enemy_swings_per_fight":6.6,"guard_breaks_per_fight":0.0,"hits_per_fight":13.3,"hits_taken_per_fight":0.0,"mean_hp_left":1.0,"mean_time_s":19.5,"mean_win_s":19.5,"parries_per_fight":0.0,"policy":"guard","ripostes_per_fight":1.0,"runs":10,"staggers_per_fight":1.8,"win_rate":1.0}
SUMMARY {"arm":"wpn.blade.long","enc":"bandits","enemy_swings_per_fight":24.6,"guard_breaks_per_fight":1.8,"hits_per_fight":11.1,"hits_taken_per_fight":4.5,"mean_hp_left":0.33,"mean_time_s":53.7,"mean_win_s":41.9,"parries_per_fight":0.2,"policy":"guard","ripostes_per_fight":1.9,"runs":10,"staggers_per_fight":4.1,"win_rate":0.8}
guard_wpn.heavy.great_axe
SUMMARY {"arm":"wpn.heavy.great_axe","enc":"aldric","enemy_swings_per_fight":5.6,"guard_breaks_per_fight":0.0,"hits_per_fight":6.5,"hits_taken_per_fight":0.2,"mean_hp_left":1.0,"mean_time_s":17.2,"mean_win_s":17.2,"parries_per_fight":0.3,"policy":"guard","ripostes_per_fight":1.1,"runs":10,"staggers_per_fight":2.1,"win_rate":1.0}
SUMMARY {"arm":"wpn.heavy.great_axe","enc":"bandits","enemy_swings_per_fight":16.1,"guard_breaks_per_fight":1.3,"hits_per_fight":8.5,"hits_taken_per_fight":3.5,"mean_hp_left":0.48,"mean_time_s":39.1,"mean_win_s":39.1,"parries_per_fight":0.0,"policy":"guard","ripostes_per_fight":2.1,"runs":10,"staggers_per_fight":5.0,"win_rate":1.0}
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| fights_careless_wpn.blade.long | PASS | 270 | 2.4 |  |
| fights_careless_wpn.heavy.great_axe | PASS | 218 | 2.4 |  |
| fights_guard_wpn.blade.long | PASS | 504 | 2.5 |  |
| fights_guard_wpn.heavy.great_axe | PASS | 348 | 2.5 |  |
| test_bout_and_guard | PASS | 116 | 2.5 | engine ERROR lines: 240 |
| test_combat_brains | PASS | 36 | 1.2 |  |
| test_combat_feedback_vfx | PASS | 2 | 0.1 |  |
| test_combat_impact_feel | PASS | 2 | 0.3 |  |
| test_combat_profiles | PASS | 4 | 0.2 |  |
| test_combat_rules | PASS | 4 | 0.2 |  |

To come: data_tools, test_combat_sys, test_crafting_integrated, test_foes_come, test_item_loop, test_items_valley_live, test_orientation_live, test_overhaul_p6b_live_combat, test_person_foe, test_rig, test_valley_life
