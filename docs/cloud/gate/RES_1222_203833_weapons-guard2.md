# Result 1222_203833_weapons-guard2 (final)
- branch: claude/fix-playtest2-fights @ 996f4ee5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 20 pass, 1 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 9 runs, 366 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

- **test_crafting_integrated C1 is old**: trial-s4b b0ed0215 and b7e024ed fail it with the same line (42 of 43). The worked examples in examples.json want other `light_damage` numbers than the game now derives (example C: 11.3, not 9.3): the examples are to be derived anew, or the weapon values looked at.
- data_tools is green: mod_lint asks for **no** new expected.json.
- test_bout_and_guard passes but prints 240 engine errors: `!is_inside_tree()` in get_global_transform, from rig_actor.gd:1282 `_segment` < `emit_anim_event` (865) < `_on_fsm_state` (896).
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
| data_tools | PASS | 488 | 0.9 |  |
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
| test_combat_sys | PASS | 2 | 0.2 |  |
| test_crafting_integrated | **FAIL** (exit 1) | 2 | 0.2 |  |
| test_foes_come | PASS | 348 | 2.7 |  |
| test_item_loop | PASS | 26 | 1.2 |  |
| test_items_valley_live | PASS | 84 | 2.8 |  |
| test_orientation_live | PASS | 154 | 4.2 |  |
| test_overhaul_p6b_live_combat | PASS | 90 | 4.8 |  |
| test_person_foe | PASS | 12 | 0.3 |  |
| test_rig | PASS | 124 | 0.3 |  |
| test_valley_life | PASS | 108 | 2.5 |  |

```
test_crafting_integrated
  [FAIL] [C1] examples.json derivation parity: 7/7 worked examples match across heat, precision, 15 axes, essences, stats & quirks (Example C: bog iron alone, peat hearth, water quench, no temper (what a poor fen village makes): stats.light_damage 11.3 != 9.3; Example F: obsidian knife (knapped; no fire, no quench): stats.light_damage 14.4 != 11.8; Example G: bronze spearhead from copper + tin (1/8), wood fire with bellows, water quench (barely matters): stats.light_damage 25.9 != 22.5)
  INTEGRATED CRAFTING GATES: FAIL (42/43 passed, 249 ms)
```
