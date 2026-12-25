# Result 1225_133707_perf-sums_gt8 (final, 14:07 UTC, by GT8)
- branch: claude/prod-perf-sums@e16b3709; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| long_ride | PASS | 0 | 641 | 0 | 1 |

**long_ride** (rc=0, 641 s)
```
```

**Taken by GT8, 13:38 UTC: the ride of the note, on a box with everything else held still.** What is not named here is not mine.

**The ride ran whole: 641 s, on a box with nothing beside it (everything else held or not begun). SCRIPT ERROR lines: 0.** It ran under the folders of my own box instead of /tmp/ct; every other argument is the note's.

MINUTE and LEG lines:
```
MINUTE 1 | longest frame 595 ms at (315.0, -50.0) (not the machine's 595) | 24 over 60 ms | longest wait for ground 0 ms | memory 3033 MB | at (368.0, 117.0), 579 m
LEG to hamlet_3 (8 houses), 97 s, 3472 frames: middle 25.4, 99th 63.6, 99.9th 176.6, longest 595 ms; over 33 / 50 / 100 ms: 583 / 104 / 8; the card middle 0.0, 99th 0.0 ms; memory 3162 MB, card 0 MB
MINUTE 2 | longest frame 480 ms at (199.0, 513.0) (not the machine's 480) | 31 over 60 ms | longest wait for ground 0 ms | memory 3236 MB | at (176.0, 517.0), 583 m
MINUTE 3 | longest frame 232 ms at (-49.0, 481.0) (not the machine's 232) | 13 over 60 ms | longest wait for ground 0 ms | memory 3144 MB | at (-215.0, 340.0), 507 m
MINUTE 4 | longest frame 184 ms at (-404.0, 42.0) (not the machine's 184) | 31 over 60 ms | longest wait for ground 0 ms | memory 3400 MB | at (-580.0, 83.0), 592 m
MINUTE 5 | longest frame 145 ms at (-615.0, 65.0) (not the machine's 145) | 34 over 60 ms | longest wait for ground 0 ms | memory 3539 MB | at (-1102.0, 118.0), 545 m
MINUTE 6 | longest frame 1235 ms at (-1422.0, 154.0) (not the machine's 1235) | 38 over 60 ms | longest wait for ground 0 ms | memory 3772 MB | at (-1426.0, 45.0), 540 m
MINUTE 7 | longest frame 230 ms at (-1407.0, -66.0) (not the machine's 230) | 41 over 60 ms | longest wait for ground 0 ms | memory 3942 MB | at (-1601.0, -381.0), 525 m
LEG to (the time is out), 383 s, 13607 frames: middle 25.6, 99th 64.6, 99.9th 112.4, longest 1235 ms; over 33 / 50 / 100 ms: 2849 / 508 / 16; the card middle 0.0, 99th 0.0 ms; memory 3818 MB, card 0 MB
LEG to ALL, 480 s, 17079 frames: middle 25.6, 99th 64.3, 99.9th 117.0, longest 1235 ms; over 33 / 50 / 100 ms: 3432 / 612 / 24; the card middle 0.0, 99th 0.0 ms; memory 3818 MB, card 0 MB
```
All lines that begin with SUM (426):
```
SUMS of 60 s, 36.2 frames a second; clocks read 39917 times a second; people: valley 19, crowd drawn 1 of -1
SUM   172.3 ms/s    36.2 times/s     4764 us each, longest   455.9 ms  living_valley.gd _process:2251
SUM   154.1 ms/s    36.2 times/s     4262 us each, longest    91.8 ms  living_valley.gd _process:2249
SUM   102.8 ms/s    36.2 times/s     2843 us each, longest   217.6 ms  valley_band_view.gd _process:113
SUM   102.2 ms/s     8.7 times/s    11730 us each, longest   217.5 ms  valley_band_view.gd tick_focus:138
SUM    99.8 ms/s     8.7 times/s    11452 us each, longest   217.2 ms  living_valley.gd key_use:3655
SUM    96.0 ms/s     8.7 times/s    11014 us each, longest   216.6 ms  living_valley.gd interact_target:3627
SUM    60.8 ms/s     8.7 times/s     6972 us each, longest   212.1 ms  living_valley.gd interact_candidates:3571
SUM    44.7 ms/s    36.2 times/s     1235 us each, longest    53.4 ms  living_valley.gd _process:2242
SUM    40.9 ms/s    36.2 times/s     1130 us each, longest     3.0 ms  living_valley.gd _process:2241
SUM    37.4 ms/s    36.2 times/s     1035 us each, longest     3.7 ms  ai_director.gd tick:437
SUM    27.3 ms/s    36.2 times/s      756 us each, longest    89.8 ms  PART valley_life townlife
SUM    24.6 ms/s    36.2 times/s      680 us each, longest     4.5 ms  PART valley_life wayside
SUM    24.1 ms/s    36.2 times/s      667 us each, longest     5.7 ms  ai_director.gd tick:458
SUM    22.2 ms/s    36.2 times/s      615 us each, longest   446.8 ms  ai_director.gd tick:434
SUM    21.5 ms/s    36.2 times/s      594 us each, longest    31.2 ms  valley_war_band.gd frame:404
SUM    21.2 ms/s     8.7 times/s     2437 us each, longest     6.6 ms  living_valley.gd interact_candidates:3521
SUM    21.0 ms/s    36.2 times/s      582 us each, longest     1.7 ms  valley_hud.gd _process:1213
SUM    20.5 ms/s    36.2 times/s      566 us each, longest    43.0 ms  ai_director.gd tick:431
SUM    20.3 ms/s    36.2 times/s      560 us each, longest     5.6 ms  wildlife_herds.gd tick:676
SUM    16.5 ms/s    36.2 times/s      456 us each, longest     5.5 ms  ai_director.gd tick:467
SUM    15.8 ms/s    36.2 times/s      437 us each, longest     1.8 ms  living_valley.gd _process:2253
SUM    15.7 ms/s    36.2 times/s      434 us each, longest     9.3 ms  valley_sellswords.gd tick:118
SUM    14.3 ms/s    36.2 times/s      395 us each, longest     0.9 ms  ai_director.gd tick:444
SUM    12.6 ms/s    36.2 times/s      347 us each, longest    28.9 ms  PART valley_life roadlife
SUM    11.8 ms/s    36.2 times/s      326 us each, longest    64.3 ms  PART valley_life places
SUM    11.2 ms/s    36.2 times/s      311 us each, longest     1.5 ms  valley_life.gd tick:169
SUM    10.7 ms/s    36.2 times/s      295 us each, longest   444.7 ms  settlement_crowd.gd tick:624
SUM    10.6 ms/s    36.2 times/s      293 us each, longest     3.1 ms  valley_service.gd tick:285
SUM     9.9 ms/s    36.2 times/s      275 us each, longest     0.7 ms  road_traffic.gd tick:575
SUM     9.8 ms/s    36.2 times/s      271 us each, longest     1.5 ms  PART valley_life magic
SUM     9.5 ms/s    36.2 times/s      263 us each, longest    28.7 ms  road_life.gd on_valley_tick:163
SUM     8.7 ms/s    36.2 times/s      242 us each, longest     0.8 ms  valley_deeds_presenter.gd tick:1163
SUM     8.4 ms/s    36.2 times/s      233 us each, longest    87.9 ms  PART town_life fair
SUM     8.0 ms/s    59.1 times/s      136 us each, longest     0.5 ms  valley_saddle.gd _physics_process:430
SUM     7.6 ms/s    36.2 times/s      210 us each, longest     1.5 ms  PART town_life visitors
SUM     7.3 ms/s    36.2 times/s      203 us each, longest     2.6 ms  valley_hud.gd _process:1214
SUM     6.9 ms/s    36.2 times/s      190 us each, longest    87.9 ms  town_fair.gd tick:420
SUM     6.8 ms/s    36.2 times/s      188 us each, longest     1.5 ms  ai_director.gd tick:406
SUM     6.7 ms/s    36.2 times/s      186 us each, longest     1.2 ms  town_visitors.gd tick:168
SUM     6.7 ms/s    36.2 times/s      185 us each, longest     1.6 ms  ai_director.gd tick:474
SUM     6.6 ms/s    36.2 times/s      182 us each, longest    10.8 ms  PART valley_life stories
SUM     6.3 ms/s    36.2 times/s      173 us each, longest     0.5 ms  living_valley.gd _process:2231
SUM     6.1 ms/s    36.2 times/s      168 us each, longest     0.6 ms  PART valley_life plots
SUM     6.0 ms/s     8.7 times/s      692 us each, longest     1.7 ms  town_life.gd interact_candidates:307
SUM     5.7 ms/s    59.1 times/s       96 us each, longest     0.3 ms  valley_mounts.gd _physics_process:1656
SUM     5.4 ms/s    32.6 times/s      166 us each, longest     2.7 ms  settlement_crowd.gd tick:666
SUM     5.1 ms/s    36.2 times/s      141 us each, longest     0.4 ms  living_valley.gd _process:2254
SUM     5.1 ms/s    70.5 times/s       72 us each, longest     0.7 ms  yard_animals.gd tick:488
SUM     5.0 ms/s    36.2 times/s      138 us each, longest     4.8 ms  ai_director.gd tick:465
SUM     4.8 ms/s    59.1 times/s       82 us each, longest     0.4 ms  valley_family.gd _physics_process:359
SUM     4.7 ms/s    36.2 times/s      129 us each, longest     0.8 ms  PART valley_life companions
SUM     4.4 ms/s    36.2 times/s      123 us each, longest     0.4 ms  PART town_life kin
SUM     4.3 ms/s    32.6 times/s      131 us each, longest     0.7 ms  settlement_crowd.gd tick:671
SUM     4.3 ms/s    36.2 times/s      118 us each, longest     0.6 ms  combat_feel_hooks.gd tick:276
SUM     4.2 ms/s     8.7 times/s      479 us each, longest     1.5 ms  earth_ways.gd interact_candidates:235
SUM     4.0 ms/s    36.2 times/s      111 us each, longest     0.3 ms  ai_director.gd tick:463
SUM     4.0 ms/s    36.2 times/s      110 us each, longest     7.1 ms  PART valley_life villains
SUM     3.9 ms/s    36.2 times/s      108 us each, longest     0.3 ms  PART valley_life wild
SUM     3.9 ms/s    36.2 times/s      107 us each, longest     0.3 ms  living_valley.gd _tick_live_combat:5582
SUM     3.7 ms/s    36.2 times/s      103 us each, longest     1.4 ms  valley_deeds_presenter.gd tick:1164
SUM     3.7 ms/s    59.1 times/s       62 us each, longest     0.4 ms  valley_family.gd interact_target:1199
SUM     3.5 ms/s    36.2 times/s       96 us each, longest     0.6 ms  plot_life.gd on_valley_tick:112
SUM     3.3 ms/s    36.2 times/s       91 us each, longest     0.9 ms  living_valley.gd _process:2244
SUM     3.3 ms/s    36.2 times/s       90 us each, longest     0.3 ms  valley_magic_life.gd on_valley_tick:142
SUM     3.2 ms/s    36.2 times/s       88 us each, longest     0.2 ms  PART valley_life factions
SUM     3.1 ms/s    36.2 times/s       85 us each, longest     0.3 ms  valley_war_band.gd frame:399
SUM     3.0 ms/s    36.2 times/s       83 us each, longest     0.2 ms  town_kin.gd tick:202
SUM     2.8 ms/s     8.7 times/s      326 us each, longest     0.5 ms  living_valley.gd interact_candidates:3538
SUM     2.7 ms/s    36.2 times/s       75 us each, longest     1.9 ms  living_valley.gd _process:2256
SUM     2.6 ms/s    59.1 times/s       44 us each, longest     0.4 ms  valley_family.gd _physics_process:357
SUMS of 60 s, 38.1 frames a second; clocks read 42514 times a second; people: valley 19, crowd drawn 3 of -1
SUM   177.8 ms/s    38.1 times/s     4665 us each, longest   107.6 ms  living_valley.gd _process:2251
SUM   154.0 ms/s    38.1 times/s     4040 us each, longest   110.8 ms  living_valley.gd _process:2249
SUM   102.5 ms/s    38.1 times/s     2690 us each, longest    30.4 ms  valley_band_view.gd _process:113
SUM   101.9 ms/s     9.1 times/s    11262 us each, longest    30.4 ms  valley_band_view.gd tick_focus:138
SUM    99.6 ms/s     9.1 times/s    11002 us each, longest    30.1 ms  living_valley.gd key_use:3655
SUM    95.8 ms/s     9.1 times/s    10580 us each, longest    29.5 ms  living_valley.gd interact_target:3627
SUM    57.6 ms/s     9.1 times/s     6362 us each, longest    18.2 ms  living_valley.gd interact_candidates:3571
SUM    44.8 ms/s    38.1 times/s     1176 us each, longest    73.8 ms  living_valley.gd _process:2242
SUM    41.7 ms/s    38.1 times/s     1095 us each, longest     2.3 ms  living_valley.gd _process:2241
SUM    38.6 ms/s    38.1 times/s     1013 us each, longest     2.4 ms  ai_director.gd tick:437
SUM    29.0 ms/s    38.1 times/s      762 us each, longest     3.3 ms  PART valley_life wayside
SUM    26.7 ms/s    38.1 times/s      699 us each, longest   106.1 ms  PART valley_life townlife
SUM    23.4 ms/s     9.1 times/s     2582 us each, longest     5.2 ms  living_valley.gd interact_candidates:3521
SUM    22.5 ms/s    38.1 times/s      590 us each, longest     1.9 ms  valley_hud.gd _process:1213
SUM    21.8 ms/s    38.1 times/s      572 us each, longest     2.5 ms  ai_director.gd tick:434
SUM    21.7 ms/s    38.1 times/s      568 us each, longest    40.6 ms  valley_war_band.gd frame:404
SUM    21.5 ms/s    38.1 times/s      564 us each, longest     5.4 ms  ai_director.gd tick:458
SUM    20.7 ms/s    38.1 times/s      543 us each, longest   102.2 ms  ai_director.gd tick:431
SUM    17.6 ms/s    38.1 times/s      462 us each, longest     1.8 ms  wildlife_herds.gd tick:676
SUM    17.6 ms/s    38.1 times/s      461 us each, longest     1.9 ms  living_valley.gd _process:2253
SUM    16.6 ms/s    38.1 times/s      434 us each, longest     5.3 ms  ai_director.gd tick:467
SUM    15.7 ms/s    38.1 times/s      412 us each, longest    10.1 ms  valley_sellswords.gd tick:118
SUM    14.3 ms/s    38.1 times/s      374 us each, longest     0.8 ms  ai_director.gd tick:444
SUM    12.3 ms/s    38.1 times/s      323 us each, longest     2.0 ms  ai_director.gd tick:406
SUM    11.4 ms/s    38.1 times/s      298 us each, longest     0.7 ms  valley_life.gd tick:169
SUM    11.4 ms/s    38.1 times/s      298 us each, longest   105.6 ms  PART town_life visitors
SUM    10.5 ms/s    38.1 times/s      275 us each, longest   105.5 ms  town_visitors.gd tick:168
SUM    10.5 ms/s    38.1 times/s      275 us each, longest     3.3 ms  valley_service.gd tick:285
SUM    10.4 ms/s    38.1 times/s      273 us each, longest     0.8 ms  valley_deeds_presenter.gd tick:1163
SUM    10.3 ms/s    38.1 times/s      271 us each, longest    15.1 ms  PART valley_life places
SUM     9.9 ms/s    38.1 times/s      261 us each, longest     0.6 ms  road_traffic.gd tick:575
SUM     9.8 ms/s    38.1 times/s      258 us each, longest     0.9 ms  PART valley_life magic
SUM     9.5 ms/s    38.1 times/s      249 us each, longest     1.3 ms  settlement_crowd.gd tick:666
SUM     9.4 ms/s    38.1 times/s      246 us each, longest     1.5 ms  settlement_crowd.gd tick:671
SUM     9.2 ms/s    38.1 times/s      241 us each, longest    24.8 ms  PART valley_life roadlife
SUM     7.7 ms/s    38.1 times/s      203 us each, longest     2.6 ms  valley_hud.gd _process:1214
SUM     7.7 ms/s    59.8 times/s      128 us each, longest     0.4 ms  valley_saddle.gd _physics_process:430
SUM     7.2 ms/s    38.1 times/s      188 us each, longest    12.1 ms  PART valley_life stories
SUM     6.7 ms/s    38.1 times/s      176 us each, longest     1.0 ms  ai_director.gd tick:465
SUM     6.7 ms/s    88.0 times/s       76 us each, longest     0.9 ms  yard_animals.gd tick:488
SUM     6.4 ms/s     9.1 times/s      709 us each, longest     1.8 ms  town_life.gd interact_candidates:307
SUM     6.4 ms/s    38.1 times/s      167 us each, longest    24.7 ms  road_life.gd on_valley_tick:163
SUM     6.3 ms/s    38.1 times/s      166 us each, longest     0.5 ms  living_valley.gd _process:2231
SUM     6.2 ms/s    38.1 times/s      163 us each, longest     1.8 ms  ai_director.gd tick:474
SUM     6.0 ms/s    38.1 times/s      159 us each, longest     0.5 ms  PART valley_life plots
SUM     5.3 ms/s    59.8 times/s       89 us each, longest     0.2 ms  valley_mounts.gd _physics_process:1656
SUM     5.2 ms/s    38.1 times/s      137 us each, longest     0.3 ms  living_valley.gd _process:2254
SUM     4.7 ms/s    38.1 times/s      123 us each, longest     0.6 ms  PART valley_life companions
SUM     4.6 ms/s    59.8 times/s       77 us each, longest     0.7 ms  valley_family.gd _physics_process:359
SUM     4.4 ms/s    38.1 times/s      116 us each, longest     0.3 ms  combat_feel_hooks.gd tick:276
SUM     4.4 ms/s    38.1 times/s      116 us each, longest     0.3 ms  PART town_life kin
SUM     4.1 ms/s    38.1 times/s      109 us each, longest     6.9 ms  PART valley_life villains
SUM     4.0 ms/s    38.1 times/s      106 us each, longest     0.3 ms  ai_director.gd tick:463
SUM     4.0 ms/s    38.1 times/s      106 us each, longest     0.3 ms  PART valley_life wild
SUM     4.0 ms/s     9.1 times/s      445 us each, longest     1.1 ms  earth_ways.gd interact_candidates:235
SUM     3.9 ms/s    38.1 times/s      103 us each, longest     0.5 ms  PART town_life fair
SUM     3.9 ms/s    38.1 times/s      102 us each, longest     0.3 ms  living_valley.gd _tick_live_combat:5582
SUM     3.8 ms/s    38.1 times/s       99 us each, longest     1.4 ms  valley_deeds_presenter.gd tick:1164
SUM     3.5 ms/s    59.8 times/s       59 us each, longest     0.6 ms  valley_family.gd interact_target:1199
SUM     3.4 ms/s    38.1 times/s       90 us each, longest     0.3 ms  plot_life.gd on_valley_tick:112
SUM     3.3 ms/s    38.1 times/s       86 us each, longest     0.2 ms  valley_magic_life.gd on_valley_tick:142
SUM     3.2 ms/s    38.1 times/s       85 us each, longest     1.1 ms  living_valley.gd _process:2244
SUM     3.1 ms/s    38.1 times/s       83 us each, longest     0.2 ms  PART valley_life factions
SUM     3.1 ms/s    38.1 times/s       81 us each, longest     0.2 ms  valley_war_band.gd frame:399
SUM     3.1 ms/s    38.1 times/s       80 us each, longest   101.6 ms  valley_residents.gd tick:652
SUM     3.0 ms/s    38.1 times/s       79 us each, longest     0.2 ms  town_kin.gd tick:202
SUM     3.0 ms/s    38.1 times/s       78 us each, longest     0.3 ms  town_fair.gd tick:420
SUM     2.8 ms/s     9.1 times/s      311 us each, longest     0.5 ms  living_valley.gd interact_candidates:3538
SUM     2.7 ms/s    38.1 times/s       70 us each, longest     1.2 ms  living_valley.gd _process:2256
SUM     2.7 ms/s     9.1 times/s      296 us each, longest     0.7 ms  living_valley.gd interact_candidates:3603
SUMS of 60 s, 36.2 frames a second; clocks read 38520 times a second; people: valley 19, crowd drawn 0 of -1
SUM   168.3 ms/s    36.2 times/s     4651 us each, longest    42.9 ms  living_valley.gd _process:2249
SUM   141.9 ms/s    36.2 times/s     3920 us each, longest    21.6 ms  living_valley.gd _process:2251
SUM   109.5 ms/s    36.2 times/s     3026 us each, longest   141.2 ms  valley_band_view.gd _process:113
SUM   108.9 ms/s     8.9 times/s    12239 us each, longest   141.1 ms  valley_band_view.gd tick_focus:138
SUM   106.4 ms/s     8.9 times/s    11960 us each, longest   140.9 ms  living_valley.gd key_use:3655
SUM   102.5 ms/s     8.9 times/s    11516 us each, longest   140.4 ms  living_valley.gd interact_target:3627
SUM    64.8 ms/s     8.9 times/s     7279 us each, longest   135.4 ms  living_valley.gd interact_candidates:3571
SUM    44.5 ms/s    36.2 times/s     1229 us each, longest     7.2 ms  living_valley.gd _process:2242
SUM    41.7 ms/s    36.2 times/s     1153 us each, longest     9.0 ms  living_valley.gd _process:2241
SUM    36.5 ms/s    36.2 times/s     1010 us each, longest     9.0 ms  PART valley_life wayside
SUM    36.3 ms/s    36.2 times/s     1004 us each, longest     5.0 ms  ai_director.gd tick:437
SUM    23.9 ms/s     8.9 times/s     2685 us each, longest     7.2 ms  living_valley.gd interact_candidates:3521
SUM    22.5 ms/s    36.2 times/s      623 us each, longest     3.9 ms  valley_hud.gd _process:1213
SUM    21.2 ms/s    36.2 times/s      587 us each, longest     3.9 ms  valley_war_band.gd frame:404
SUM    21.1 ms/s    36.2 times/s      583 us each, longest     4.2 ms  PART valley_life townlife
SUM    21.1 ms/s    36.2 times/s      583 us each, longest     6.1 ms  ai_director.gd tick:458
SUM    20.8 ms/s    36.2 times/s      574 us each, longest    19.2 ms  ai_director.gd tick:431
SUM    17.2 ms/s    36.2 times/s      476 us each, longest     6.0 ms  wildlife_herds.gd tick:676
SUM    16.1 ms/s    36.2 times/s      444 us each, longest     7.9 ms  living_valley.gd _process:2253
SUM    15.9 ms/s    36.2 times/s      439 us each, longest     3.8 ms  valley_sellswords.gd tick:118
SUM    14.9 ms/s    36.2 times/s      412 us each, longest     2.4 ms  ai_director.gd tick:467
SUM    14.8 ms/s    36.2 times/s      409 us each, longest    31.9 ms  PART valley_life places
SUM    14.2 ms/s    36.2 times/s      393 us each, longest    36.0 ms  PART valley_life roadlife
SUM    13.6 ms/s    36.2 times/s      376 us each, longest     4.5 ms  ai_director.gd tick:444
SUM    11.3 ms/s    36.2 times/s      313 us each, longest     2.3 ms  valley_life.gd tick:169
SUM    11.1 ms/s    36.2 times/s      307 us each, longest    35.9 ms  road_life.gd on_valley_tick:163
SUM    10.8 ms/s    36.2 times/s      298 us each, longest     4.3 ms  valley_service.gd tick:285
SUM    10.1 ms/s    36.2 times/s      280 us each, longest     3.5 ms  PART valley_life magic
SUM     9.2 ms/s    36.2 times/s      255 us each, longest     4.4 ms  road_traffic.gd tick:575
SUM     8.8 ms/s    36.2 times/s      242 us each, longest     7.7 ms  valley_deeds_presenter.gd tick:1163
SUM     8.2 ms/s    36.2 times/s      228 us each, longest     6.2 ms  valley_hud.gd _process:1214
SUM     8.1 ms/s    59.7 times/s      136 us each, longest     1.9 ms  valley_saddle.gd _physics_process:430
SUM     7.9 ms/s    36.2 times/s      217 us each, longest     0.6 ms  PART town_life visitors
SUM     7.6 ms/s    36.2 times/s      209 us each, longest    15.9 ms  PART valley_life stories
SUM     7.2 ms/s    36.2 times/s      198 us each, longest     0.6 ms  town_visitors.gd tick:168
SUM     6.9 ms/s    36.2 times/s      191 us each, longest     8.5 ms  ai_director.gd tick:474
SUM     6.6 ms/s    36.2 times/s      183 us each, longest     7.2 ms  PART valley_life plots
SUM     6.4 ms/s    36.2 times/s      176 us each, longest     0.5 ms  living_valley.gd _process:2231
SUM     6.3 ms/s     8.9 times/s      703 us each, longest     1.7 ms  town_life.gd interact_candidates:307
SUM     5.9 ms/s    59.7 times/s       98 us each, longest     3.3 ms  valley_mounts.gd _physics_process:1656
SUM     5.3 ms/s    36.2 times/s      147 us each, longest     0.4 ms  living_valley.gd _process:2254
SUM     4.9 ms/s    59.7 times/s       83 us each, longest     3.7 ms  valley_family.gd _physics_process:359
SUM     4.9 ms/s    36.2 times/s      135 us each, longest     8.2 ms  PART valley_life companions
SUM     4.6 ms/s     8.9 times/s      517 us each, longest     4.4 ms  earth_ways.gd interact_candidates:235
SUM     4.6 ms/s    36.2 times/s      126 us each, longest     8.1 ms  PART valley_life villains
SUM     4.5 ms/s    36.2 times/s      124 us each, longest     0.3 ms  combat_feel_hooks.gd tick:276
SUM     4.4 ms/s    36.2 times/s      123 us each, longest     0.3 ms  PART town_life kin
SUM     4.4 ms/s    36.2 times/s      121 us each, longest     3.9 ms  ai_director.gd tick:434
SUM     4.1 ms/s    36.2 times/s      114 us each, longest     1.5 ms  ai_director.gd tick:463
SUM     4.0 ms/s    36.2 times/s      111 us each, longest     3.6 ms  living_valley.gd _tick_live_combat:5582
SUM     3.8 ms/s    59.7 times/s       64 us each, longest     3.7 ms  valley_family.gd interact_target:1199
SUM     3.8 ms/s    36.2 times/s      105 us each, longest     0.3 ms  valley_deeds_presenter.gd tick:1164
SUM     3.7 ms/s    36.2 times/s      103 us each, longest     2.2 ms  PART valley_life wild
SUM     3.6 ms/s    36.2 times/s      100 us each, longest     2.8 ms  plot_life.gd on_valley_tick:112
SUM     3.5 ms/s    36.2 times/s       96 us each, longest     4.6 ms  ai_director.gd tick:410
SUM     3.4 ms/s    36.2 times/s       94 us each, longest     3.2 ms  valley_magic_life.gd on_valley_tick:142
SUM     3.4 ms/s    36.2 times/s       93 us each, longest     0.6 ms  living_valley.gd _process:2244
SUM     3.2 ms/s    36.2 times/s       88 us each, longest     6.0 ms  valley_war_band.gd frame:399
SUM     3.2 ms/s    36.2 times/s       88 us each, longest     0.3 ms  PART valley_life factions
SUM     3.0 ms/s    36.2 times/s       84 us each, longest     0.2 ms  town_kin.gd tick:202
SUM     2.9 ms/s     8.9 times/s      324 us each, longest     0.5 ms  living_valley.gd interact_candidates:3538
SUM     2.8 ms/s    36.2 times/s       76 us each, longest     1.4 ms  living_valley.gd _process:2256
SUM     2.7 ms/s     3.7 times/s      733 us each, longest     4.5 ms  we_weather_life.gd tick:97
SUM     2.7 ms/s    36.2 times/s       75 us each, longest     7.9 ms  PART valley_life property
SUM     2.7 ms/s    44.6 times/s       61 us each, longest     0.2 ms  yard_animals.gd tick:488
SUM     2.6 ms/s    59.7 times/s       44 us each, longest     0.2 ms  valley_family.gd _physics_process:357
SUM     2.6 ms/s    36.2 times/s       72 us each, longest     0.2 ms  ai_director.gd tick:482
SUM     2.6 ms/s     8.9 times/s      291 us each, longest     7.4 ms  living_valley.gd interact_candidates:3603
SUM     2.6 ms/s    36.2 times/s       71 us each, longest     1.0 ms  PART valley_life skill_book
SUM     2.5 ms/s    36.2 times/s       70 us each, longest     4.8 ms  PART valley_life skills
SUMS of 60 s, 33.6 frames a second; clocks read 36128 times a second; people: valley 19, crowd drawn 0 of -1
SUM   171.2 ms/s    33.6 times/s     5098 us each, longest    39.1 ms  living_valley.gd _process:2249
SUM   132.0 ms/s    33.6 times/s     3930 us each, longest    29.7 ms  living_valley.gd _process:2251
SUM   102.8 ms/s    33.6 times/s     3060 us each, longest    30.7 ms  valley_band_view.gd _process:113
SUM   102.1 ms/s     8.8 times/s    11626 us each, longest    30.5 ms  valley_band_view.gd tick_focus:138
SUM    99.5 ms/s     8.8 times/s    11333 us each, longest    29.9 ms  living_valley.gd key_use:3655
SUM    95.5 ms/s     8.8 times/s    10876 us each, longest    28.7 ms  living_valley.gd interact_target:3627
SUM    58.7 ms/s     8.8 times/s     6682 us each, longest    16.2 ms  living_valley.gd interact_candidates:3571
SUM    52.9 ms/s    33.6 times/s     1577 us each, longest     7.3 ms  PART valley_life wayside
SUM    43.6 ms/s    33.6 times/s     1299 us each, longest     8.9 ms  living_valley.gd _process:2242
SUM    42.8 ms/s    33.6 times/s     1276 us each, longest    31.2 ms  valley_world.gd _process:2056
SUM    41.9 ms/s    33.6 times/s     1247 us each, longest     5.2 ms  living_valley.gd _process:2241
SUM    37.1 ms/s    33.6 times/s     1105 us each, longest     7.7 ms  ai_director.gd tick:437
SUM    22.4 ms/s     8.8 times/s     2552 us each, longest     9.0 ms  living_valley.gd interact_candidates:3521
SUM    21.6 ms/s    33.6 times/s      644 us each, longest     4.6 ms  valley_hud.gd _process:1213
SUM    20.8 ms/s    33.6 times/s      620 us each, longest     4.2 ms  valley_war_band.gd frame:404
SUM    20.6 ms/s    33.6 times/s      614 us each, longest    26.2 ms  ai_director.gd tick:431
SUM    19.8 ms/s    33.6 times/s      590 us each, longest     6.1 ms  ai_director.gd tick:458
SUM    16.0 ms/s    33.6 times/s      477 us each, longest     1.2 ms  living_valley.gd _process:2253
SUM    15.9 ms/s    33.6 times/s      473 us each, longest     6.0 ms  wildlife_herds.gd tick:676
SUM    15.5 ms/s    33.6 times/s      462 us each, longest     4.1 ms  valley_sellswords.gd tick:118
SUM    13.7 ms/s    33.6 times/s      407 us each, longest     1.4 ms  PART valley_life townlife
SUM    13.6 ms/s    33.6 times/s      405 us each, longest    28.7 ms  PART valley_life roadlife
SUM    12.9 ms/s    33.6 times/s      385 us each, longest     4.9 ms  ai_director.gd tick:467
SUM    12.9 ms/s    33.6 times/s      383 us each, longest     7.9 ms  ai_director.gd tick:444
SUM    12.4 ms/s    33.6 times/s      369 us each, longest    30.4 ms  PART valley_life places
SUM    11.2 ms/s    33.6 times/s      334 us each, longest     0.8 ms  valley_life.gd tick:169
SUM    10.7 ms/s    33.6 times/s      318 us each, longest     8.0 ms  valley_service.gd tick:285
SUM    10.5 ms/s    33.6 times/s      313 us each, longest    28.6 ms  road_life.gd on_valley_tick:163
SUM    10.0 ms/s    33.6 times/s      297 us each, longest     1.0 ms  PART valley_life magic
SUM     8.9 ms/s    33.6 times/s      266 us each, longest     0.7 ms  valley_deeds_presenter.gd tick:1163
SUM     8.7 ms/s    59.7 times/s      145 us each, longest     0.8 ms  valley_saddle.gd _physics_process:430
SUM     8.6 ms/s    33.6 times/s      257 us each, longest     7.7 ms  road_traffic.gd tick:575
SUM     8.0 ms/s    33.6 times/s      240 us each, longest     4.2 ms  valley_hud.gd _process:1214
SUM     6.6 ms/s    33.6 times/s      198 us each, longest    10.9 ms  PART valley_life stories
SUM     6.3 ms/s    33.6 times/s      188 us each, longest     0.7 ms  living_valley.gd _process:2231
SUM     6.2 ms/s    59.7 times/s      105 us each, longest     0.4 ms  valley_mounts.gd _physics_process:1656
SUM     6.2 ms/s    33.6 times/s      184 us each, longest     4.4 ms  ai_director.gd tick:474
SUM     6.1 ms/s    33.6 times/s      182 us each, longest     2.3 ms  PART valley_life plots
SUM     5.3 ms/s    33.6 times/s      157 us each, longest     0.3 ms  living_valley.gd _process:2254
SUM     5.1 ms/s    59.7 times/s       86 us each, longest     0.5 ms  valley_family.gd _physics_process:359
SUM     4.7 ms/s    33.6 times/s      141 us each, longest     0.8 ms  PART valley_life companions
SUM     4.5 ms/s     8.8 times/s      517 us each, longest     1.4 ms  earth_ways.gd interact_candidates:235
SUM     4.4 ms/s    33.6 times/s      130 us each, longest     0.4 ms  PART town_life kin
SUM     4.4 ms/s     8.8 times/s      496 us each, longest     1.9 ms  town_life.gd interact_candidates:307
SUM     4.2 ms/s    33.6 times/s      125 us each, longest     0.3 ms  combat_feel_hooks.gd tick:276
SUM     4.1 ms/s    33.6 times/s      121 us each, longest     6.8 ms  PART valley_life villains
SUM     4.0 ms/s    33.6 times/s      118 us each, longest     0.3 ms  ai_director.gd tick:463
SUM     3.9 ms/s    59.7 times/s       65 us each, longest     0.4 ms  valley_family.gd interact_target:1199
SUM     3.9 ms/s    33.6 times/s      115 us each, longest     0.4 ms  living_valley.gd _tick_live_combat:5582
SUM     3.7 ms/s    33.6 times/s      110 us each, longest     0.3 ms  valley_deeds_presenter.gd tick:1164
SUM     3.6 ms/s    33.6 times/s      108 us each, longest     1.1 ms  PART valley_life wild
SUM     3.5 ms/s    33.6 times/s      105 us each, longest     2.2 ms  plot_life.gd on_valley_tick:112
SUM     3.4 ms/s    33.6 times/s      100 us each, longest     0.8 ms  living_valley.gd _process:2244
SUM     3.3 ms/s    33.6 times/s       98 us each, longest     1.3 ms  ai_director.gd tick:410
SUM     3.3 ms/s    33.6 times/s       97 us each, longest     0.4 ms  valley_magic_life.gd on_valley_tick:142
SUM     3.1 ms/s    33.6 times/s       92 us each, longest     0.2 ms  PART valley_life factions
SUM     3.0 ms/s    33.6 times/s       91 us each, longest     0.2 ms  valley_war_band.gd frame:399
SUM     3.0 ms/s     8.8 times/s      344 us each, longest     0.6 ms  living_valley.gd interact_candidates:3538
SUM     3.0 ms/s    33.6 times/s       89 us each, longest     0.3 ms  town_kin.gd tick:202
SUM     2.9 ms/s    59.7 times/s       48 us each, longest     0.7 ms  valley_family.gd _physics_process:357
SUM     2.8 ms/s    33.6 times/s       85 us each, longest     4.6 ms  PART valley_life skill_book
SUM     2.7 ms/s    33.6 times/s       82 us each, longest     1.5 ms  living_valley.gd _process:2256
SUM     2.6 ms/s     3.7 times/s      702 us each, longest     1.3 ms  we_weather_life.gd tick:97
SUM     2.6 ms/s    33.6 times/s       78 us each, longest    70.5 ms  living_valley.gd _process:2198
SUM     2.6 ms/s    33.6 times/s       77 us each, longest     1.2 ms  PART valley_life property
SUM     2.6 ms/s     8.8 times/s      291 us each, longest     0.7 ms  living_valley.gd interact_candidates:3603
SUM     2.5 ms/s    33.6 times/s       75 us each, longest     0.3 ms  ai_director.gd tick:482
SUM     2.5 ms/s    33.6 times/s       74 us each, longest     0.2 ms  ai_director.gd tick:440
SUM     2.4 ms/s    33.6 times/s       72 us each, longest     0.5 ms  PART valley_life skills
SUM     2.4 ms/s    33.6 times/s       71 us each, longest     0.7 ms  valley_magic_life.gd on_valley_tick:148
SUMS of 60 s, 34.0 frames a second; clocks read 35743 times a second; people: valley 19, crowd drawn 0 of -1
SUM   173.2 ms/s    34.0 times/s     5088 us each, longest    47.1 ms  living_valley.gd _process:2249
SUM   152.6 ms/s    34.0 times/s     4484 us each, longest  1207.3 ms  living_valley.gd _process:2251
SUM   107.1 ms/s    34.0 times/s     3145 us each, longest    25.2 ms  valley_band_view.gd _process:113
SUM   106.5 ms/s     8.6 times/s    12378 us each, longest    25.0 ms  valley_band_view.gd tick_focus:138
SUM   104.0 ms/s     8.6 times/s    12088 us each, longest    24.7 ms  living_valley.gd key_use:3655
SUM    99.9 ms/s     8.6 times/s    11612 us each, longest    23.9 ms  living_valley.gd interact_target:3627
SUM    57.3 ms/s     8.6 times/s     6660 us each, longest    14.0 ms  living_valley.gd interact_candidates:3571
SUM    52.5 ms/s    34.0 times/s     1543 us each, longest     6.9 ms  PART valley_life wayside
SUM    42.8 ms/s    34.0 times/s     1256 us each, longest     3.6 ms  living_valley.gd _process:2242
SUM    41.1 ms/s    34.0 times/s     1207 us each, longest     5.1 ms  living_valley.gd _process:2241
SUM    37.6 ms/s    34.0 times/s     1105 us each, longest     3.4 ms  ai_director.gd tick:437
SUM    28.5 ms/s     8.6 times/s     3309 us each, longest     7.7 ms  living_valley.gd interact_candidates:3521
SUM    25.4 ms/s    34.0 times/s      745 us each, longest  1190.6 ms  ai_director.gd tick:434
SUM    21.1 ms/s    34.0 times/s      620 us each, longest     2.3 ms  valley_hud.gd _process:1213
SUM    20.4 ms/s    34.0 times/s      599 us each, longest  1177.4 ms  settlement_crowd.gd tick:624
SUM    20.4 ms/s    34.0 times/s      599 us each, longest     1.5 ms  valley_war_band.gd frame:404
SUM    20.1 ms/s    34.0 times/s      591 us each, longest    14.3 ms  ai_director.gd tick:458
SUM    17.9 ms/s    34.0 times/s      526 us each, longest    18.6 ms  ai_director.gd tick:431
SUM    16.5 ms/s    34.0 times/s      483 us each, longest     9.2 ms  wildlife_herds.gd tick:676
SUM    16.1 ms/s    34.0 times/s      473 us each, longest     1.2 ms  living_valley.gd _process:2253
SUM    15.3 ms/s    34.0 times/s      448 us each, longest     1.2 ms  valley_sellswords.gd tick:118
SUM    13.9 ms/s    34.0 times/s      409 us each, longest    29.9 ms  PART valley_life townlife
SUM    13.5 ms/s    34.0 times/s      396 us each, longest    29.2 ms  PART valley_life roadlife
SUM    12.6 ms/s    34.0 times/s      370 us each, longest     0.9 ms  ai_director.gd tick:444
SUM    12.0 ms/s    34.0 times/s      351 us each, longest    43.6 ms  PART valley_life places
SUM    11.2 ms/s    34.0 times/s      328 us each, longest     5.7 ms  ai_director.gd tick:467
SUM    10.9 ms/s    34.0 times/s      320 us each, longest     0.7 ms  valley_life.gd tick:169
SUM    10.7 ms/s    34.0 times/s      314 us each, longest     2.6 ms  valley_service.gd tick:285
SUM    10.6 ms/s    34.0 times/s      312 us each, longest    29.0 ms  road_life.gd on_valley_tick:163
SUM     9.7 ms/s    34.0 times/s      285 us each, longest     1.2 ms  PART valley_life magic
SUM     9.4 ms/s    34.0 times/s      276 us each, longest    16.2 ms  PART valley_life stories
SUM     9.2 ms/s    34.0 times/s      270 us each, longest     0.8 ms  valley_deeds_presenter.gd tick:1163
SUM     8.5 ms/s    34.0 times/s      250 us each, longest     0.7 ms  road_traffic.gd tick:575
SUM     8.5 ms/s    58.7 times/s      144 us each, longest     3.5 ms  valley_saddle.gd _physics_process:430
SUM     7.7 ms/s    34.0 times/s      227 us each, longest     2.8 ms  valley_hud.gd _process:1214
SUM     6.8 ms/s    34.0 times/s      201 us each, longest     2.8 ms  ai_director.gd tick:474
SUM     6.3 ms/s    34.0 times/s      186 us each, longest     0.6 ms  living_valley.gd _process:2231
SUM     5.9 ms/s    34.0 times/s      175 us each, longest     0.8 ms  PART valley_life plots
SUM     5.9 ms/s    34.0 times/s      173 us each, longest    11.4 ms  PART valley_life villains
SUM     5.9 ms/s    58.7 times/s      100 us each, longest     0.3 ms  valley_mounts.gd _physics_process:1656
SUM     5.5 ms/s    58.7 times/s       94 us each, longest     0.8 ms  valley_family.gd _physics_process:359
SUM     5.1 ms/s     8.6 times/s      593 us each, longest     3.1 ms  town_life.gd interact_candidates:307
SUM     5.0 ms/s    34.0 times/s      147 us each, longest     0.4 ms  living_valley.gd _process:2254
SUM     4.5 ms/s    34.0 times/s      134 us each, longest     0.8 ms  PART valley_life companions
SUM     4.4 ms/s    34.0 times/s      130 us each, longest     0.4 ms  combat_feel_hooks.gd tick:276
SUM     4.3 ms/s    58.7 times/s       74 us each, longest     0.8 ms  valley_family.gd interact_target:1199
SUM     4.3 ms/s     8.6 times/s      502 us each, longest     1.5 ms  earth_ways.gd interact_candidates:235
SUM     4.2 ms/s    34.0 times/s      124 us each, longest     0.3 ms  PART town_life kin
SUM     3.9 ms/s    34.0 times/s      115 us each, longest     3.9 ms  living_valley.gd _tick_live_combat:5582
SUM     3.9 ms/s     7.0 times/s      560 us each, longest    12.5 ms  settlement_crowd.gd tick:666
SUM     3.9 ms/s    34.0 times/s      114 us each, longest     0.2 ms  ai_director.gd tick:463
SUM     3.6 ms/s    34.0 times/s      105 us each, longest     0.3 ms  PART valley_life wild
SUM     3.6 ms/s    34.0 times/s      105 us each, longest     0.2 ms  valley_deeds_presenter.gd tick:1164
SUM     3.4 ms/s    34.0 times/s      100 us each, longest     0.4 ms  plot_life.gd on_valley_tick:112
SUM     3.4 ms/s    34.0 times/s       99 us each, longest     1.7 ms  ai_director.gd tick:410
SUM     3.2 ms/s    34.0 times/s       94 us each, longest     0.9 ms  living_valley.gd _process:2244
SUM     3.2 ms/s    34.0 times/s       93 us each, longest     0.3 ms  valley_magic_life.gd on_valley_tick:142
SUM     3.1 ms/s    34.0 times/s       90 us each, longest     0.3 ms  PART valley_life factions
SUM     2.9 ms/s    34.0 times/s       86 us each, longest     0.2 ms  valley_war_band.gd frame:399
SUM     2.9 ms/s    34.0 times/s       85 us each, longest     0.3 ms  town_kin.gd tick:202
SUM     2.9 ms/s    58.7 times/s       49 us each, longest     0.2 ms  valley_family.gd _physics_process:357
SUM     2.8 ms/s     8.6 times/s      329 us each, longest     0.5 ms  living_valley.gd interact_candidates:3538
SUM     2.7 ms/s     3.7 times/s      743 us each, longest     1.7 ms  we_weather_life.gd tick:97
SUM     2.7 ms/s    34.0 times/s       80 us each, longest     2.7 ms  realm_arrivals_view.gd tick:177
SUM     2.7 ms/s    34.0 times/s       80 us each, longest     1.5 ms  PART valley_life skill_book
SUM     2.6 ms/s    34.0 times/s       77 us each, longest     1.2 ms  living_valley.gd _process:2256
SUM     2.6 ms/s    41.0 times/s       62 us each, longest     0.1 ms  yard_animals.gd tick:488
SUM     2.5 ms/s     8.6 times/s      296 us each, longest     0.8 ms  living_valley.gd interact_candidates:3603
SUM     2.5 ms/s    34.0 times/s       74 us each, longest     1.7 ms  PART valley_life property
SUM     2.5 ms/s    34.0 times/s       72 us each, longest     0.3 ms  ai_director.gd tick:482
SUMS of 60 s, 34.2 frames a second; clocks read 35345 times a second; people: valley 19, crowd drawn 0 of -1
SUM   169.8 ms/s    34.2 times/s     4967 us each, longest    53.0 ms  living_valley.gd _process:2249
SUM   132.1 ms/s    34.2 times/s     3864 us each, longest    51.0 ms  living_valley.gd _process:2251
SUM   108.9 ms/s    34.2 times/s     3184 us each, longest   168.8 ms  valley_band_view.gd _process:113
SUM   108.2 ms/s     8.8 times/s    12348 us each, longest   168.8 ms  valley_band_view.gd tick_focus:138
SUM   105.6 ms/s     8.8 times/s    12053 us each, longest   168.5 ms  living_valley.gd key_use:3655
SUM   101.4 ms/s     8.8 times/s    11567 us each, longest   167.9 ms  living_valley.gd interact_target:3627
SUM    62.0 ms/s     8.8 times/s     7076 us each, longest   162.5 ms  living_valley.gd interact_candidates:3571
SUM    47.2 ms/s    34.2 times/s     1379 us each, longest     5.8 ms  PART valley_life wayside
SUM    45.9 ms/s    34.2 times/s     1341 us each, longest     3.5 ms  living_valley.gd _process:2241
SUM    45.5 ms/s    34.2 times/s     1330 us each, longest     6.7 ms  living_valley.gd _process:2242
SUM    36.7 ms/s    34.2 times/s     1073 us each, longest     3.2 ms  ai_director.gd tick:437
SUM    24.4 ms/s     8.8 times/s     2789 us each, longest    10.5 ms  living_valley.gd interact_candidates:3521
SUM    22.0 ms/s    34.2 times/s      643 us each, longest     6.0 ms  ai_director.gd tick:458
SUM    21.8 ms/s    34.2 times/s      638 us each, longest     2.0 ms  valley_war_band.gd frame:404
SUM    21.2 ms/s    34.2 times/s      621 us each, longest     2.2 ms  valley_hud.gd _process:1213
SUM    17.9 ms/s    34.2 times/s      524 us each, longest     5.9 ms  wildlife_herds.gd tick:676
SUM    16.9 ms/s    34.2 times/s      494 us each, longest     1.5 ms  living_valley.gd _process:2253
SUM    16.5 ms/s    34.2 times/s      483 us each, longest    44.7 ms  ai_director.gd tick:431
SUM    16.3 ms/s    34.2 times/s      476 us each, longest     1.3 ms  valley_sellswords.gd tick:118
SUM    14.6 ms/s    34.2 times/s      427 us each, longest    18.7 ms  PART valley_life townlife
SUM    13.1 ms/s    34.2 times/s      383 us each, longest     1.4 ms  ai_director.gd tick:444
SUM    12.5 ms/s    34.2 times/s      365 us each, longest     4.5 ms  ai_director.gd tick:467
SUM    12.3 ms/s    34.2 times/s      361 us each, longest    47.2 ms  PART valley_life roadlife
SUM    11.9 ms/s    34.2 times/s      348 us each, longest    28.1 ms  PART valley_life places
SUM    11.7 ms/s    34.2 times/s      342 us each, longest     0.7 ms  valley_life.gd tick:169
SUM    11.1 ms/s    34.2 times/s      325 us each, longest     1.2 ms  valley_service.gd tick:285
SUM    10.4 ms/s    34.2 times/s      305 us each, longest     1.0 ms  PART valley_life magic
SUM     9.6 ms/s    34.2 times/s      281 us each, longest    47.1 ms  road_life.gd on_valley_tick:163
SUM     9.6 ms/s    34.2 times/s      280 us each, longest     1.3 ms  valley_deeds_presenter.gd tick:1163
SUM     8.9 ms/s    59.7 times/s      150 us each, longest     0.6 ms  valley_saddle.gd _physics_process:430
SUM     8.7 ms/s    34.2 times/s      256 us each, longest     1.0 ms  road_traffic.gd tick:575
SUM     7.7 ms/s    34.2 times/s      226 us each, longest    14.8 ms  PART valley_life stories
SUM     7.2 ms/s    34.2 times/s      210 us each, longest     2.5 ms  valley_hud.gd _process:1214
SUM     6.8 ms/s    34.2 times/s      198 us each, longest     0.6 ms  living_valley.gd _process:2231
SUM     6.4 ms/s    59.7 times/s      106 us each, longest     0.3 ms  valley_mounts.gd _physics_process:1656
SUM     6.3 ms/s    34.2 times/s      184 us each, longest     0.4 ms  PART valley_life plots
SUM     6.1 ms/s    34.2 times/s      180 us each, longest     1.9 ms  ai_director.gd tick:474
SUM     5.5 ms/s    34.2 times/s      161 us each, longest     0.3 ms  living_valley.gd _process:2254
SUM     5.3 ms/s    59.7 times/s       88 us each, longest     0.3 ms  valley_family.gd _physics_process:359
SUM     5.1 ms/s     8.8 times/s      580 us each, longest     1.3 ms  town_life.gd interact_candidates:307
SUM     4.9 ms/s    34.2 times/s      143 us each, longest     0.8 ms  PART valley_life companions
SUM     4.7 ms/s    34.2 times/s      138 us each, longest     7.3 ms  PART valley_life villains
SUM     4.6 ms/s    34.2 times/s      135 us each, longest     0.7 ms  combat_feel_hooks.gd tick:276
SUM     4.5 ms/s    34.2 times/s      132 us each, longest     0.3 ms  PART town_life kin
SUM     4.5 ms/s     8.8 times/s      514 us each, longest     1.3 ms  earth_ways.gd interact_candidates:235
SUM     4.1 ms/s    34.2 times/s      119 us each, longest     0.3 ms  ai_director.gd tick:463
SUM     4.0 ms/s    59.7 times/s       67 us each, longest     0.2 ms  valley_family.gd interact_target:1199
SUM     4.0 ms/s    34.2 times/s      116 us each, longest     0.5 ms  living_valley.gd _tick_live_combat:5582
SUM     3.8 ms/s    34.2 times/s      112 us each, longest     0.3 ms  valley_deeds_presenter.gd tick:1164
SUM     3.8 ms/s    34.2 times/s      110 us each, longest     0.4 ms  PART valley_life wild
SUM     3.7 ms/s    34.2 times/s      107 us each, longest     1.7 ms  ai_director.gd tick:410
SUM     3.6 ms/s    34.2 times/s      106 us each, longest     0.3 ms  plot_life.gd on_valley_tick:112
SUM     3.4 ms/s    34.2 times/s      100 us each, longest     0.8 ms  living_valley.gd _process:2244
SUM     3.3 ms/s    34.2 times/s       98 us each, longest     0.4 ms  valley_magic_life.gd on_valley_tick:142
SUM     3.2 ms/s    34.2 times/s       94 us each, longest     0.2 ms  PART valley_life factions
SUM     3.2 ms/s    34.2 times/s       93 us each, longest     0.3 ms  valley_war_band.gd frame:399
SUM     3.2 ms/s    34.2 times/s       92 us each, longest     8.7 ms  ai_director.gd tick:434
SUM     3.1 ms/s    34.2 times/s       90 us each, longest     0.2 ms  town_kin.gd tick:202
SUM     3.0 ms/s    59.7 times/s       51 us each, longest     0.2 ms  valley_family.gd _physics_process:357
SUM     3.0 ms/s     8.8 times/s      344 us each, longest     0.5 ms  living_valley.gd interact_candidates:3538
SUM     3.0 ms/s     3.8 times/s      790 us each, longest     1.6 ms  we_weather_life.gd tick:97
SUM     2.9 ms/s    34.2 times/s       84 us each, longest     1.1 ms  PART valley_life skill_book
SUM     2.8 ms/s    34.2 times/s       82 us each, longest     1.5 ms  living_valley.gd _process:2256
SUM     2.6 ms/s    34.2 times/s       77 us each, longest     1.2 ms  PART valley_life property
SUM     2.6 ms/s     8.8 times/s      300 us each, longest     0.6 ms  living_valley.gd interact_candidates:3603
SUM     2.6 ms/s    34.2 times/s       76 us each, longest     2.9 ms  realm_arrivals_view.gd tick:177
SUM     2.6 ms/s    34.2 times/s       75 us each, longest     0.2 ms  ai_director.gd tick:440
SUM     2.6 ms/s    34.2 times/s       75 us each, longest     0.2 ms  ai_director.gd tick:482
SUM     2.5 ms/s    38.4 times/s       66 us each, longest     0.2 ms  yard_animals.gd tick:488
SUM     2.5 ms/s    34.2 times/s       73 us each, longest     0.6 ms  PART valley_life skills
```

