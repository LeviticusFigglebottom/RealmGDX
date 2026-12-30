# Result 1230_135433_creatures_gt3 (final, 14:17 UTC, by GT3)
- branch: claude/prod-creatures-lenstrial @ 247e173e8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**The lords' own bodies under WEAPONS' lens: 46 of 52, 0 SCRIPT ERROR, 116 big figures looked at.** Six rows:
- **BC1:** boss_rime_wight (2.70 m) is HIDDEN for some looks, in the open and in the hall; boss_pillar_troll x1.35 (3.33 m, 3 looks) and boss_flood_spirit x1.35 (3.38 m, 1 look) go OUTSIDE the picture, above it, in the hall only. (Corrected 14:13 UTC: I had called all three hidden.)
- **BC9, locked on, out of the middle** (corrected 14:17 UTC, by the test's own rule): boss_rat_king (1.4 m) in the open: the hero's belt stands too HIGH, 0.16 and 0.11 where 0.1 is the most, at 1.7 and 3.0 m; boss_naga_oracle (3.1 m) in the hall: its breast lies under the middle, -0.03 where 0 is the least, at 1.7 m.
- BC2 to BC8 are green, the planted faults told. The rows whole:
```
  [FAIL] BC1 :: boss_rime_wight x1.00 (rime_wight), 2.70 m, open: hidden 1 (chest to chest 0 of 33 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 201 free rear2 weapon_r 1.0 side 0 hidden at 0.8 m; looks up rear2 weapon_r 1.0 side 0 hidden at 0.8 m; locked rear2 weapon_r 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: boss_pillar_troll x1.35 (pillar_troll), 3.33 m, hall: hidden 0 (chest to chest 0 of 36 winds-up), outside 3 (chest to chest 3), the head of the one he is locked on 0, of 216 locked rear weapon_r 0.6 side 1 outside (-0.22, 1.09) at 0.8 m; locked rear weapon_r 0.8 side 1 outside (-0.22, 1.09) at 0.8 m; locked rear weapon_r 1.0 side 1 outside (-0.19, 1.06) at 0.8 m; 
  [FAIL] BC1 :: boss_flood_spirit x1.35 (flood_spirit), 3.38 m, hall: hidden 0 (chest to chest 0 of 18 winds-up), outside 1 (chest to chest 3), the head of the one he is locked on 0, of 162 locked rear weapon_r 0.6 side 1 outside (-0.27, 1.03) at 0.8 m; locked rear weapon_r 0.8 side 1 outside (-0.26, 1.05) at 0.8 m; locked rear weapon_r 1.0 side 1 outside (-0.25, 1.07) at 0.8 m; 
  [FAIL] BC1 :: boss_rime_wight x1.00 (rime_wight), 2.70 m, hall: hidden 1 (chest to chest 0 of 33 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 201 free rear2 weapon_r 1.0 side 0 hidden at 0.8 m; looks up rear2 weapon_r 1.0 side 0 hidden at 0.8 m; locked rear2 weapon_r 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC9 :: 21 lords, open, locked: outside or out of the middle ["boss_rat_king (1.4 m): [\"1.7 m the middle: breast (0.01, 0.35) crest (0.01, 0.5) belt (-0.32, 0.16)\", \"3.0 m the middle: breast (0.11, 0.37) crest (0.11, 0.5) belt (-0.32, 0.11)\"]"]
  [FAIL] BC9 :: 21 lords, hall, locked: outside or out of the middle ["boss_naga_oracle (3.1 m): [\"1.7 m the middle: breast (-0.07, -0.03) crest (-0.07, 0.38) belt (-0.37, -0.46)\"]"]
```


0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_big_foe_camera | **red** | 71 | 3.1 | 2 |

test_big_foe_camera:
```
  [FAIL] BC1 :: boss_rime_wight x1.00 (rime_wight), 2.70 m, open: hidden 1 (chest to chest 0 of 33 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 201 free rear2 weapon_r 1.0 side 0 hidden at 0.8 m; looks up rear2 weapon_r 1.0 side 0 hidden at 0.8 m; locked rear2 weapon_r 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: boss_pillar_troll x1.35 (pillar_troll), 3.33 m, hall: hidden 0 (chest to chest 0 of 36 winds-up), outside 3 (chest to chest 3), the head of the one he is locked on 0, of 216 locked rear weapon_r 0.6 side 1 outside (-0.22, 1.09) at 0.8 m; locked rear weapon_r 0.8 side 1 outside (-0.22, 1.09) at 0.8 m; locked rear weapon_r 1.0 side 1 outside (-0.19, 1.06) at 0.8 m; 
  [FAIL] BC1 :: boss_flood_spirit x1.35 (flood_spirit), 3.38 m, hall: hidden 0 (chest to chest 0 of 18 winds-up), outside 1 (chest to chest 3), the head of the one he is locked on 0, of 162 locked rear weapon_r 0.6 side 1 outside (-0.27, 1.03) at 0.8 m; locked rear weapon_r 0.8 side 1 outside (-0.26, 1.05) at 0.8 m; locked rear weapon_r 1.0 side 1 outside (-0.25, 1.07) at 0.8 m; 
  [FAIL] BC1 :: boss_rime_wight x1.00 (rime_wight), 2.70 m, hall: hidden 1 (chest to chest 0 of 33 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 201 free rear2 weapon_r 1.0 side 0 hidden at 0.8 m; looks up rear2 weapon_r 1.0 side 0 hidden at 0.8 m; locked rear2 weapon_r 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC9 :: 21 lords, open, locked: outside or out of the middle ["boss_rat_king (1.4 m): [\"1.7 m the middle: breast (0.01, 0.35) crest (0.01, 0.5) belt (-0.32, 0.16)\", \"3.0 m the middle: breast (0.11, 0.37) crest (0.11, 0.5) belt (-0.32, 0.11)\"]"]
  [FAIL] BC9 :: 21 lords, hall, locked: outside or out of the middle ["boss_naga_oracle (3.1 m): [\"1.7 m the middle: breast (-0.07, -0.03) crest (-0.07, 0.38) belt (-0.37, -0.46)\"]"]
```
