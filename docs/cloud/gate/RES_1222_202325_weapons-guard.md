# Result 1222_202325_weapons-guard (final)
- branch: claude/fix-playtest2-fights @ b7e024ed (AFTER), 7913eaf7 (BEFORE); Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 11 pass, 0 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 10 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

- The suites of this request run on 996f4ee5: RES_1222_203833_weapons-guard2.md. data_tools ran on b7e024ed before that note came.

Fights, arming sword and heater, 10 runs each, BEFORE (7913eaf7) -> AFTER (b7e024ed). Ten runs is little: a win_rate moves by 0.1 with one fight.

| policy | enc | win_rate | mean_time_s | mean_hp_left | guard_breaks_per_fight |
|---|---|---|---|---|---|
| careless | aldric | 0.2 -> 0.2 | 8.4 -> 8.4 | 0.2 -> 0.2 | 0.0 -> 0.0 |
| careless | bandits | 0.7 -> 0.7 | 21.8 -> 21.8 | 0.28 -> 0.28 | 0.0 -> 0.0 |
| careless | spider | 0.4 -> 0.4 | 7.6 -> 7.6 | 0.06 -> 0.06 | 0.0 -> 0.0 |
| guard | aldric | 1.0 -> 1.0 | 20.3 -> 20.3 | 1.0 -> 1.0 | 0.0 -> 0.0 |
| guard | bandits | 0.5 -> 0.9 | 54.5 -> 50.1 | 0.16 -> 0.41 | 1.3 -> 1.2 |
| guard | spider | 0.4 -> 0.2 | 12.8 -> 11.1 | 0.13 -> 0.1 | 0.0 -> 0.0 |
| skilled | aldric | 1.0 -> 1.0 | 15.2 -> 15.5 | 1.0 -> 1.0 | 0.0 -> 0.0 |
| skilled | bandits | 0.7 -> 0.8 | 29.8 -> 35.7 | 0.29 -> 0.43 | 0.0 -> 0.0 |
| skilled | spider | 0.7 -> 0.7 | 9.9 -> 11.2 | 0.3 -> 0.42 | 0.0 -> 0.0 |

```
AFTER_careless
SUMMARY {"arm":"arming_sword+heater_shield","enc":"aldric","enemy_swings_per_fight":3.4,"guard_breaks_per_fight":0.0,"hits_per_fight":8.9,"hits_taken_per_fight":2.8,"mean_hp_left":0.2,"mean_time_s":8.4,"mean_win_s":10.3,"parries_per_fight":0.0,"policy":"careless","ripostes_per_fight":1.0,"runs":10,"staggers_per_fight":1.3,"win_rate":0.2}
SUMMARY {"arm":"arming_sword+heater_shield","enc":"spider","enemy_swings_per_fight":6.4,"guard_breaks_per_fight":0.0,"hits_per_fight":5.8,"hits_taken_per_fight":3.3,"mean_hp_left":0.06,"mean_time_s":7.6,"mean_win_s":8.2,"parries_per_fight":0.0,"policy":"careless","ripostes_per_fight":0.0,"runs":10,"staggers_per_fight":0.2,"win_rate":0.4}
SUMMARY {"arm":"arming_sword+heater_shield","enc":"bandits","enemy_swings_per_fight":9.7,"guard_breaks_per_fight":0.0,"hits_per_fight":11.8,"hits_taken_per_fight":4.3,"mean_hp_left":0.28,"mean_time_s":21.8,"mean_win_s":24.6,"parries_per_fight":0.0,"policy":"careless","ripostes_per_fight":2.0,"runs":10,"staggers_per_fight":3.2,"win_rate":0.7}
AFTER_guard
SUMMARY {"arm":"arming_sword+heater_shield","enc":"aldric","enemy_swings_per_fight":8.2,"guard_breaks_per_fight":0.0,"hits_per_fight":16.2,"hits_taken_per_fight":0.0,"mean_hp_left":1.0,"mean_time_s":20.3,"mean_win_s":20.3,"parries_per_fight":0.0,"policy":"guard","ripostes_per_fight":1.0,"runs":10,"staggers_per_fight":1.0,"win_rate":1.0}
SUMMARY {"arm":"arming_sword+heater_shield","enc":"spider","enemy_swings_per_fight":9.5,"guard_breaks_per_fight":0.0,"hits_per_fight":3.7,"hits_taken_per_fight":3.5,"mean_hp_left":0.1,"mean_time_s":11.1,"mean_win_s":8.5,"parries_per_fight":0.3,"policy":"guard","ripostes_per_fight":0.3,"runs":10,"staggers_per_fight":0.0,"win_rate":0.2}
SUMMARY {"arm":"arming_sword+heater_shield","enc":"bandits","enemy_swings_per_fight":23.5,"guard_breaks_per_fight":1.2,"hits_per_fight":13.3,"hits_taken_per_fight":4.3,"mean_hp_left":0.41,"mean_time_s":50.1,"mean_win_s":39.0,"parries_per_fight":0.2,"policy":"guard","ripostes_per_fight":2.7,"runs":10,"staggers_per_fight":3.7,"win_rate":0.9}
AFTER_skilled
SUMMARY {"arm":"arming_sword+heater_shield","enc":"aldric","enemy_swings_per_fight":5.7,"guard_breaks_per_fight":0.0,"hits_per_fight":12.7,"hits_taken_per_fight":0.8,"mean_hp_left":1.0,"mean_time_s":15.5,"mean_win_s":15.5,"parries_per_fight":0.0,"policy":"skilled","ripostes_per_fight":1.7,"runs":10,"staggers_per_fight":2.4,"win_rate":1.0}
SUMMARY {"arm":"arming_sword+heater_shield","enc":"spider","enemy_swings_per_fight":8.2,"guard_breaks_per_fight":0.0,"hits_per_fight":4.3,"hits_taken_per_fight":1.9,"mean_hp_left":0.42,"mean_time_s":11.2,"mean_win_s":7.9,"parries_per_fight":2.7,"policy":"skilled","ripostes_per_fight":1.6,"runs":10,"staggers_per_fight":0.0,"win_rate":0.7}
SUMMARY {"arm":"arming_sword+heater_shield","enc":"bandits","enemy_swings_per_fight":15.6,"guard_breaks_per_fight":0.0,"hits_per_fight":11.5,"hits_taken_per_fight":4.5,"mean_hp_left":0.43,"mean_time_s":35.7,"mean_win_s":32.5,"parries_per_fight":0.3,"policy":"skilled","ripostes_per_fight":2.2,"runs":10,"staggers_per_fight":3.3,"win_rate":0.8}
BEFORE_careless
SUMMARY {"arm":"arming_sword+heater_shield","enc":"aldric","enemy_swings_per_fight":3.4,"guard_breaks_per_fight":0.0,"hits_per_fight":8.9,"hits_taken_per_fight":2.8,"mean_hp_left":0.2,"mean_time_s":8.4,"mean_win_s":10.3,"parries_per_fight":0.0,"policy":"careless","ripostes_per_fight":1.0,"runs":10,"staggers_per_fight":1.3,"win_rate":0.2}
SUMMARY {"arm":"arming_sword+heater_shield","enc":"spider","enemy_swings_per_fight":6.4,"guard_breaks_per_fight":0.0,"hits_per_fight":5.8,"hits_taken_per_fight":3.3,"mean_hp_left":0.06,"mean_time_s":7.6,"mean_win_s":8.2,"parries_per_fight":0.0,"policy":"careless","ripostes_per_fight":0.0,"runs":10,"staggers_per_fight":0.2,"win_rate":0.4}
SUMMARY {"arm":"arming_sword+heater_shield","enc":"bandits","enemy_swings_per_fight":9.7,"guard_breaks_per_fight":0.0,"hits_per_fight":11.8,"hits_taken_per_fight":4.3,"mean_hp_left":0.28,"mean_time_s":21.8,"mean_win_s":24.6,"parries_per_fight":0.0,"policy":"careless","ripostes_per_fight":2.0,"runs":10,"staggers_per_fight":3.2,"win_rate":0.7}
BEFORE_guard
SUMMARY {"arm":"arming_sword+heater_shield","enc":"aldric","enemy_swings_per_fight":8.2,"guard_breaks_per_fight":0.0,"hits_per_fight":16.2,"hits_taken_per_fight":0.0,"mean_hp_left":1.0,"mean_time_s":20.3,"mean_win_s":20.3,"parries_per_fight":0.0,"policy":"guard","ripostes_per_fight":1.0,"runs":10,"staggers_per_fight":1.0,"win_rate":1.0}
SUMMARY {"arm":"arming_sword+heater_shield","enc":"spider","enemy_swings_per_fight":8.2,"guard_breaks_per_fight":0.0,"hits_per_fight":4.5,"hits_taken_per_fight":2.6,"mean_hp_left":0.13,"mean_time_s":12.8,"mean_win_s":16.5,"parries_per_fight":0.4,"policy":"guard","ripostes_per_fight":0.4,"runs":10,"staggers_per_fight":0.0,"win_rate":0.4}
SUMMARY {"arm":"arming_sword+heater_shield","enc":"bandits","enemy_swings_per_fight":28.0,"guard_breaks_per_fight":1.3,"hits_per_fight":11.9,"hits_taken_per_fight":4.7,"mean_hp_left":0.16,"mean_time_s":54.5,"mean_win_s":53.8,"parries_per_fight":0.1,"policy":"guard","ripostes_per_fight":1.6,"runs":10,"staggers_per_fight":2.6,"win_rate":0.5}
BEFORE_skilled
SUMMARY {"arm":"arming_sword+heater_shield","enc":"aldric","enemy_swings_per_fight":5.7,"guard_breaks_per_fight":0.0,"hits_per_fight":12.8,"hits_taken_per_fight":0.7,"mean_hp_left":1.0,"mean_time_s":15.2,"mean_win_s":15.2,"parries_per_fight":0.2,"policy":"skilled","ripostes_per_fight":1.7,"runs":10,"staggers_per_fight":2.0,"win_rate":1.0}
SUMMARY {"arm":"arming_sword+heater_shield","enc":"spider","enemy_swings_per_fight":7.2,"guard_breaks_per_fight":0.0,"hits_per_fight":4.8,"hits_taken_per_fight":2.6,"mean_hp_left":0.3,"mean_time_s":9.9,"mean_win_s":9.1,"parries_per_fight":1.5,"policy":"skilled","ripostes_per_fight":1.3,"runs":10,"staggers_per_fight":0.0,"win_rate":0.7}
SUMMARY {"arm":"arming_sword+heater_shield","enc":"bandits","enemy_swings_per_fight":12.7,"guard_breaks_per_fight":0.0,"hits_per_fight":11.3,"hits_taken_per_fight":4.3,"mean_hp_left":0.29,"mean_time_s":29.8,"mean_win_s":33.2,"parries_per_fight":0.5,"policy":"skilled","ripostes_per_fight":2.3,"runs":10,"staggers_per_fight":3.5,"win_rate":0.7}
```

pt_barrow_style_guard (DUELS block to the end):
```
DUELS
  guard 7 | 13 s | hp 64 -> 2 | swings 13, hits 6, foe hp -156, kills 1 | tells 6, hurt 13 | guards 6 dodges 0 | staggered 0 | met { "?": 6 }
  guard 6 | 6 s | hp 2 -> 0 DOWN | swings 2, hits 2, foe hp -49, kills 0 | tells 2, hurt 1 | guards 2 dodges 0 | staggered 0 | met { "?": 2 }
  guard 6 | 6 s | hp 6 -> 6 | swings 5, hits 2, foe hp -53, kills 2 | tells 4, hurt 1 | guards 4 dodges 0 | staggered 0 | met { "?": 2 }
  guard 4 | 10 s | hp 6 -> 5 | swings 7, hits 2, foe hp -49, kills 2 | tells 4, hurt 1 | guards 2 dodges 0 | staggered 0 | met { "?": 2 }
  guard 2 | 4 s | hp 5 -> 0 DOWN | swings 3, hits 2, foe hp -34, kills 0 | tells 2, hurt 1 | guards 2 dodges 0 | staggered 0 | met { "?": 2 }
  guard 2 | 7 s | hp 40 -> 12 | swings 10, hits 4, foe hp -75, kills 2 | tells 5, hurt 4 | guards 4 dodges 0 | staggered 0 | met { "?": 5 }
errors 0 warnings 0 []
  [d1 19:37 +97m] (8179,7) DUNGEON:Hollowbone Barrow Hollowbone Barrow |  | THE BARROW'S END => alive 0 of 7, downs 3, prompts {  }, 120 s below | prompt '' | panel '' |  | slow 0 ms
```

pt_fights_only_crag (DUELS block to the end):
```
DUELS
  guard vs the crag's outlaws (start) | 38 s | hp 100 -> 82 | swings 26, hits 11, foe hp -233, kills 3 | tells 12, hurt 5 times | guards 7 dodges 0 | staggered 3 | met { "guard_break": 1, "hit": 2, "blocked": 3 }
errors 0 warnings 0 []
```

pt_fights_only_wolves (DUELS block to the end):
```
DUELS
  mash vs wolves (start) | 60 s | hp 100 -> 69 | swings 23, hits 3, foe hp -99, kills 2 | tells 4, hurt 4 times | guards 0 dodges 0 | staggered 0 | met { "hit": 4 }
  guard vs wolves (start) | 6 s | hp 69 -> 69 | swings 6, hits 2, foe hp -68, kills 1 | tells 0, hurt 0 times | guards 0 dodges 0 | staggered 0 | met { "hit": 1 }
errors 0 warnings 0 []
```

pt_fights_only_yard (DUELS block to the end):
```
DUELS
  mash vs Ser Aldric (start) | 4 s | hp 100 -> 0 DOWN | swings 12, hits 6, foe hp -89, kills 0 | tells 2, hurt 1 times | guards 0 dodges 0 | staggered 0 | met { "hit": 1 }
  guard vs Ser Aldric (start) | 28 s | hp 100 -> 100 | swings 22, hits 12, foe hp -202, kills 1 | tells 10, hurt 9 times | guards 10 dodges 0 | staggered 1 | met { "downed": 1, "blocked": 9 }
  parry vs Ser Aldric (start) | 21 s | hp 100 -> 100 | swings 23, hits 6, foe hp -200, kills 1 | tells 7, hurt 0 times | guards 7 dodges 0 | staggered 7 | met { "blocked": 1, "parried": 7 }
  dodge vs Ser Aldric (start) | 23 s | hp 100 -> 100 | swings 38, hits 14, foe hp -187, kills 1 | tells 9, hurt 1 times | guards 0 dodges 8 | staggered 1 | met { "parried": 1, "hit": 1 }
errors 0 warnings 0 []
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| data_tools | PASS | 565 | 0.9 |  |
| fights_careless_AFTER | PASS | 310 | 2.4 |  |
| fights_careless_BEFORE | PASS | 315 | 2.4 |  |
| fights_guard_AFTER | PASS | 558 | 2.4 |  |
| fights_guard_BEFORE | PASS | 632 | 2.4 |  |
| fights_skilled_AFTER | PASS | 426 | 2.4 |  |
| fights_skilled_BEFORE | PASS | 398 | 2.4 |  |
| pt_barrow style=guard | PASS | 208 | 2.4 |  |
| pt_fights only=crag | PASS | 152 | 2.5 |  |
| pt_fights only=wolves | PASS | 182 | 2.5 |  |
| pt_fights only=yard | PASS | 258 | 2.5 |  |
