# Result 1223_004319_weapons-stagcuts2 (final)
- branch: NEW = claude/fix-bare-foes @ 60f4e564, OLD = claude/wip-stag-cuts @ 713f8261; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 0 pass, 12 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 12 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

**No difference between the two commits. A deer that runs is never met by the blade (0 of 18 deer), one that is held is always met, with the same health taken in every run.**
- Why, from the trace: the blade reaches 1.15 m and the lunge adds 0.45. A free deer is 2.1 to 2.3 m away at the press and 3.1 to 3.8 m ten ticks later; a held one 1.3 m both times. He runs more than a metre in ten ticks, so the blow lands behind him. A deer that flees is out of a dagger's reach before the blow, on both commits.
- Beside the question: on OLD the barrow's two giant spiders take no health from bolt or cut (EF4, EF5) in all six runs; on NEW in none.

Health taken by the cut (EF2). NEW = 60f4e564, OLD = 713f8261; held = EF_HOLD=1.

| commit | deer | run | hart | buck | yearling |
|---|---|---|---|---|---|
| NEW | free | 1 | 0.0 | 0.0 | 0.0 |
| NEW | free | 2 | 0.0 | 0.0 | 0.0 |
| NEW | free | 3 | 0.0 | 0.0 | 0.0 |
| NEW | held | 1 | 27.7 | 29.3 | 36.0 |
| NEW | held | 2 | 27.7 | 29.3 | 36.0 |
| NEW | held | 3 | 27.7 | 29.3 | 36.0 |
| OLD | free | 1 | 0.0 | 0.0 | 0.0 |
| OLD | free | 2 | 0.0 | 0.0 | 0.0 |
| OLD | free | 3 | 0.0 | 0.0 | 0.0 |
| OLD | held | 1 | 27.7 | 29.3 | 36.0 |
| OLD | held | 2 | 27.7 | 29.3 | 36.0 |
| OLD | held | 3 | 27.7 | 29.3 | 36.0 |

NEW_free_1:
```
      gap at the press 2.20, after 10/20/30/40 ticks [3.31, 4.45, 5.47, 6.5], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_hart cut try 1: hp 42.0 -> 42.0, state fleeing, he (150.2194, 8.0, 52.78741), me (149.928, 7.756536, 63.02528), met {  }
      gap at the press 2.13, after 10/20/30/40 ticks [3.12, 4.03, 4.97, 6.08], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_hart cut try 2: hp 42.0 -> 42.0, state fleeing, he (150.2194, 8.0, 43.8185), me (150.2194, 8.009279, 53.6328), met {  }
      gap at the press 2.10, after 10/20/30/40 ticks [3.08, 3.91, 4.84, 5.96], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_hart cut try 3: hp 42.0 -> 42.0, state fleeing, he (150.2194, 8.0, 34.98991), me (150.2194, 8.009332, 44.66368), met {  }
      gap at the press 2.10, after 10/20/30/40 ticks [3.2, 4.39, 5.56, 6.59], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_hart cut try 4: hp 42.0 -> 42.0, state fleeing, he (150.2195, 8.0, 25.51607), me (150.2193, 8.008955, 35.83496), met {  }
      gap at the press 2.17, after 10/20/30/40 ticks [3.15, 4.09, 5.07, 6.11], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_buck cut try 1: hp 36.0 -> 36.0, state fleeing, he (141.5729, 6.75, 49.81876), me (141.5731, 6.759334, 59.66671), met {  }
      gap at the press 2.15, after 10/20/30/40 ticks [3.21, 4.18, 5.22, 6.3], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_buck cut try 2: hp 36.0 -> 36.0, state fleeing, he (141.5725, 7.0, 40.5506), me (141.5731, 6.759356, 50.66417), met {  }
      gap at the press 2.14, after 10/20/30/40 ticks [3.77, 4.89, 5.98, 7.01], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_buck cut try 3: hp 36.0 -> 36.0, state fleeing, he (141.5725, 6.75, 30.61592), me (141.5725, 7.009476, 41.39579), met {  }
      gap at the press 2.24, after 10/20/30/40 ticks [3.62, 4.82, 5.78, 6.86], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_buck cut try 4: hp 36.0 -> 36.0, state fleeing, he (141.578, 7.0, 20.81773), me (141.5707, 6.91088, 31.46125), met {  }
      gap at the press 2.10, after 10/20/30/40 ticks [3.45, 4.43, 5.41, 6.51], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_yearling cut try 1: hp 36.0 -> 36.0, state fleeing, he (122.6306, 6.0, 67.86553), me (122.5701, 5.889895, 78.11892), met {  }
      gap at the press 2.15, after 10/20/30/40 ticks [3.43, 4.42, 5.43, 6.5], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_yearling cut try 2: hp 36.0 -> 36.0, state fleeing, he (122.6306, 6.0, 58.40772), me (122.6306, 6.009157, 68.71101), met {  }
      gap at the press 2.16, after 10/20/30/40 ticks [3.43, 4.43, 5.4, 6.5], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_yearling cut try 3: hp 36.0 -> 36.0, state fleeing, he (122.6306, 6.0, 48.98816), me (122.6306, 6.008962, 59.25332), met {  }
      gap at the press 2.15, after 10/20/30/40 ticks [3.1, 3.95, 4.92, 5.97], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_yearling cut try 4: hp 36.0 -> 36.0, state fleeing, he (122.6306, 6.5, 39.71471), me (122.6306, 6.008972, 49.83376), met {  }
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 0.0 } UNHURT ["stag_hart", "stag_buck", "stag_yearling"]
```

NEW_free_2:
```
      gap at the press 2.12, after 10/20/30/40 ticks [3.13, 4.04, 4.98, 6.05], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_hart cut try 1: hp 42.0 -> 42.0, state fleeing, he (150.1036, 8.0, 53.72815), me (149.9871, 7.616587, 63.51228), met {  }
      gap at the press 2.14, after 10/20/30/40 ticks [3.09, 3.96, 4.95, 6.07], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_hart cut try 2: hp 42.0 -> 42.0, state fleeing, he (150.1036, 8.0, 44.76598), me (150.1037, 8.00923, 54.57334), met {  }
      gap at the press 2.17, after 10/20/30/40 ticks [3.1, 4.02, 4.99, 6.07], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_hart cut try 3: hp 42.0 -> 42.0, state fleeing, he (150.1036, 8.0, 35.79646), me (150.1036, 8.008967, 45.61158), met {  }
      gap at the press 2.13, after 10/20/30/40 ticks [3.12, 4.04, 5.02, 6.07], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_hart cut try 4: hp 42.0 -> 42.0, state fleeing, he (150.1036, 8.0, 26.84023), me (150.1036, 8.009109, 36.64197), met {  }
      gap at the press 2.14, after 10/20/30/40 ticks [3.15, 4.05, 5.02, 6.09], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_buck cut try 1: hp 36.0 -> 36.0, state fleeing, he (142.1971, 6.75, 50.66325), me (142.1975, 6.758997, 60.46149), met {  }
      gap at the press 2.15, after 10/20/30/40 ticks [3.13, 4.15, 5.13, 6.2], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_buck cut try 2: hp 36.0 -> 36.0, state fleeing, he (142.1971, 7.0, 41.59942), me (142.1971, 6.759375, 51.50844), met {  }
      gap at the press 2.17, after 10/20/30/40 ticks [3.09, 3.94, 4.94, 5.95], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_buck cut try 3: hp 36.0 -> 36.0, state fleeing, he (142.1971, 7.0, 32.74685), me (142.1974, 7.008724, 42.44492), met {  }
      gap at the press 2.14, after 10/20/30/40 ticks [3.14, 3.95, 4.92, 5.97], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_buck cut try 4: hp 36.0 -> 36.0, state fleeing, he (142.1971, 7.0, 23.88364), me (142.1971, 7.009304, 33.59219), met {  }
      gap at the press 2.16, after 10/20/30/40 ticks [3.13, 3.97, 4.94, 5.99], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_yearling cut try 1: hp 36.0 -> 36.0, state fleeing, he (122.6938, 6.0, 67.96346), me (122.1063, 5.735902, 77.67049), met {  }
      gap at the press 2.14, after 10/20/30/40 ticks [3.1, 3.95, 4.94, 5.96], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_yearling cut try 2: hp 36.0 -> 36.0, state fleeing, he (122.6938, 6.0, 59.10738), me (122.6938, 6.009415, 68.80866), met {  }
      gap at the press 2.14, after 10/20/30/40 ticks [3.07, 3.93, 4.93, 5.98], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_yearling cut try 3: hp 36.0 -> 36.0, state fleeing, he (122.6926, 6.0, 50.28024), me (122.6941, 6.009473, 59.95286), met {  }
      gap at the press 2.18, after 10/20/30/40 ticks [3.15, 3.97, 4.96, 5.97], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_yearling cut try 4: hp 36.0 -> 36.0, state fleeing, he (122.6926, 6.5, 41.40726), me (122.6926, 6.009339, 51.12542), met {  }
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 0.0 } UNHURT ["stag_hart", "stag_buck", "stag_yearling"]
```

NEW_free_3:
```
      gap at the press 2.16, after 10/20/30/40 ticks [3.2, 4.24, 5.27, 6.32], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_hart cut try 1: hp 42.0 -> 42.0, state fleeing, he (150.1201, 8.0, 53.30278), me (149.9772, 7.637205, 63.35239), met {  }
      gap at the press 2.14, after 10/20/30/40 ticks [3.06, 3.93, 4.91, 5.93], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_hart cut try 2: hp 42.0 -> 42.0, state fleeing, he (150.1201, 8.0, 44.46529), me (150.1201, 8.008999, 54.14837), met {  }
      gap at the press 2.14, after 10/20/30/40 ticks [3.08, 3.94, 4.92, 5.98], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_hart cut try 3: hp 42.0 -> 42.0, state fleeing, he (150.1201, 8.0, 35.62183), me (150.1201, 8.008939, 45.31091), met {  }
      gap at the press 2.18, after 10/20/30/40 ticks [3.11, 3.97, 4.93, 5.98], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_hart cut try 4: hp 42.0 -> 42.0, state fleeing, he (150.1201, 8.0, 26.75272), me (150.1201, 8.009341, 36.46702), met {  }
      gap at the press 2.14, after 10/20/30/40 ticks [3.08, 3.95, 4.9, 5.96], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_buck cut try 1: hp 36.0 -> 36.0, state fleeing, he (141.7905, 6.75, 50.61091), me (141.7905, 6.759333, 60.2895), met {  }
      gap at the press 2.19, after 10/20/30/40 ticks [3.11, 3.97, 4.93, 5.98], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_buck cut try 2: hp 36.0 -> 36.0, state fleeing, he (141.7905, 7.0, 41.72192), me (141.7908, 6.759487, 51.45641), met {  }
      gap at the press 2.14, after 10/20/30/40 ticks [3.11, 4.01, 5.0, 6.04], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_buck cut try 3: hp 36.0 -> 36.0, state fleeing, he (141.7905, 7.0, 32.77663), me (141.7905, 7.009054, 42.56694), met {  }
      gap at the press 2.14, after 10/20/30/40 ticks [3.14, 4.02, 5.0, 6.07], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_buck cut try 4: hp 36.0 -> 36.0, state fleeing, he (141.7905, 7.0, 23.81958), me (141.7905, 7.009344, 33.62182), met {  }
      gap at the press 2.14, after 10/20/30/40 ticks [3.06, 3.95, 4.93, 5.99], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_yearling cut try 1: hp 36.0 -> 36.0, state fleeing, he (122.0663, 6.0, 68.01646), me (121.9845, 5.614383, 77.70666), met {  }
      gap at the press 2.16, after 10/20/30/40 ticks [3.55, 4.51, 5.57, 6.61], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_yearling cut try 2: hp 36.0 -> 36.0, state fleeing, he (122.0663, 6.0, 58.51425), me (122.0663, 6.008857, 68.86211), met {  }
      gap at the press 2.17, after 10/20/30/40 ticks [3.53, 4.53, 5.52, 6.59], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_yearling cut try 3: hp 36.0 -> 36.0, state fleeing, he (122.0663, 6.0, 49.01763), me (122.0664, 6.0089, 59.35992), met {  }
      gap at the press 2.17, after 10/20/30/40 ticks [3.15, 4.24, 5.18, 6.24], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_yearling cut try 4: hp 36.0 -> 36.0, state fleeing, he (122.0663, 6.0, 39.84883), me (122.0663, 6.008837, 49.86328), met {  }
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 0.0 } UNHURT ["stag_hart", "stag_buck", "stag_yearling"]
```

NEW_held_1:
```
      gap at the press 1.30, after 10/20/30/40 ticks [1.27, 1.17, 1.14, 1.13], the blade met { "hit": true, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.16999923706055, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "stag_hart", "contact_gap_m": 0.07130979156494, "contact_clip_t": 0.29605555555556, "contact_dist_m": 1.
    stag_hart cut try 1: hp 42.0 -> 14.3, state fleeing, he (150.0002, 8.0, 56.44133), me (149.9985, 8.000196, 57.70529), met {  }
      gap at the press 1.30, after 10/20/30/40 ticks [1.27, 1.17, 1.14, 1.13], the blade met { "hit": true, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.17000305175781, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "stag_buck", "contact_gap_m": 0.08131139135361, "contact_clip_t": 0.29605555555556, "contact_dist_m": 1.
    stag_buck cut try 1: hp 36.0 -> 6.7, state fleeing, he (168.0, 9.0, 96.96085), me (168.0, 9.000196, 98.18063), met {  }
      gap at the press 1.30, after 10/20/30/40 ticks [1.27, 1.17, 1.14, 1.13], the blade met { "hit": true, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.17000305175781, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "stag_yearling", "contact_gap_m": 0.09805922365189, "contact_clip_t": 0.29605555555556, "contact_dist_m"
    stag_yearling cut try 1: hp 36.0 -> 0.0, state defeated, he (141.3153, 7.0, 105.8638), me (141.3151, 7.258843, 106.9952), met {  }
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 27.7, "stag_buck": 29.3, "stag_yearling": 36.0 }
```

NEW_held_2:
```
      gap at the press 1.30, after 10/20/30/40 ticks [1.27, 1.17, 1.14, 1.13], the blade met { "hit": true, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.16999923706055, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "stag_hart", "contact_gap_m": 0.0720307097435, "contact_clip_t": 0.29605555555556, "contact_dist_m": 1.2
    stag_hart cut try 1: hp 42.0 -> 14.3, state fleeing, he (150.0002, 8.0, 56.41495), me (149.9985, 8.000196, 57.67891), met {  }
      gap at the press 1.30, after 10/20/30/40 ticks [1.27, 1.17, 1.14, 1.13], the blade met { "hit": true, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.17000305175781, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "stag_buck", "contact_gap_m": 0.08145724391937, "contact_clip_t": 0.29605555555556, "contact_dist_m": 1.
    stag_buck cut try 1: hp 36.0 -> 6.7, state fleeing, he (168.0, 9.0, 96.7458), me (168.0002, 9.00936, 98.00988), met {  }
      gap at the press 1.30, after 10/20/30/40 ticks [1.27, 1.17, 1.14, 1.13], the blade met { "hit": true, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.17000305175781, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "stag_yearling", "contact_gap_m": 0.09245793676376, "contact_clip_t": 0.29605555555556, "contact_dist_m"
    stag_yearling cut try 1: hp 36.0 -> 0.0, state defeated, he (141.2057, 7.0, 105.5987), me (141.2059, 7.258515, 106.7305), met {  }
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 27.7, "stag_buck": 29.3, "stag_yearling": 36.0 }
```

NEW_held_3:
```
      gap at the press 1.30, after 10/20/30/40 ticks [1.27, 1.17, 1.14, 1.13], the blade met { "hit": true, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.16999923706055, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "stag_hart", "contact_gap_m": 0.07116316413879, "contact_clip_t": 0.29605555555556, "contact_dist_m": 1.
    stag_hart cut try 1: hp 42.0 -> 14.3, state fleeing, he (150.0001, 8.0, 56.4865), me (149.9985, 8.000196, 57.70632), met {  }
      gap at the press 1.30, after 10/20/30/40 ticks [1.27, 1.17, 1.14, 1.13], the blade met { "hit": true, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.17000305175781, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "stag_buck", "contact_gap_m": 0.08119605636597, "contact_clip_t": 0.29605555555556, "contact_dist_m": 1.
    stag_buck cut try 1: hp 36.0 -> 6.7, state fleeing, he (168.0, 9.0, 96.83651), me (168.0001, 9.009356, 98.05642), met {  }
      gap at the press 1.30, after 10/20/30/40 ticks [1.27, 1.17, 1.14, 1.13], the blade met { "hit": true, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.17000305175781, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "stag_yearling", "contact_gap_m": 0.09351919746399, "contact_clip_t": 0.29605555555556, "contact_dist_m"
    stag_yearling cut try 1: hp 36.0 -> 0.0, state defeated, he (141.2009, 7.0, 105.5873), me (141.2011, 7.258526, 106.7191), met {  }
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 27.7, "stag_buck": 29.3, "stag_yearling": 36.0 }
```

OLD_free_1:
```
      gap at the press 2.19, after 10/20/30/40 ticks [3.52, 4.6, 5.64, 6.7], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_hart cut try 1: hp 42.0 -> 42.0, state fleeing, he (150.2281, 8.0, 52.57448), me (149.9295, 7.758744, 63.00092), met {  }
      gap at the press 2.17, after 10/20/30/40 ticks [3.21, 4.12, 5.14, 6.17], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_hart cut try 2: hp 42.0 -> 42.0, state fleeing, he (150.228, 8.0, 43.51534), me (150.2283, 8.009138, 53.4199), met {  }
      gap at the press 2.15, after 10/20/30/40 ticks [3.27, 4.33, 5.33, 6.4], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_hart cut try 3: hp 42.0 -> 42.0, state fleeing, he (150.228, 8.0, 34.22579), me (150.228, 8.009338, 44.36053), met {  }
      gap at the press 2.14, after 10/20/30/40 ticks [3.16, 4.04, 5.01, 6.06], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_hart cut try 4: hp 42.0 -> 42.0, state fleeing, he (150.228, 8.0, 25.14782), me (150.228, 8.009152, 35.07083), met {  }
      gap at the press 2.31, after 10/20/30/40 ticks [3.54, 4.5, 5.5, 6.6], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_buck cut try 1: hp 36.0 -> 36.0, state fleeing, he (141.1125, 6.75, 49.06489), me (141.1125, 6.759475, 59.38123), met {  }
      gap at the press 2.17, after 10/20/30/40 ticks [3.3, 4.43, 5.45, 6.51], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_buck cut try 2: hp 36.0 -> 36.0, state fleeing, he (141.1125, 7.0, 39.65192), me (141.1124, 6.759483, 49.90998), met {  }
      gap at the press 2.08, after 10/20/30/40 ticks [3.21, 4.29, 5.31, 6.3], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_buck cut try 3: hp 36.0 -> 36.0, state fleeing, he (141.1124, 6.75, 30.41193), me (141.1127, 7.009134, 40.49734), met {  }
      gap at the press 2.20, after 10/20/30/40 ticks [3.26, 4.32, 5.38, 6.35], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_buck cut try 4: hp 36.0 -> 36.0, state fleeing, he (141.1178, 7.0, 21.11151), me (141.1098, 6.774982, 31.25253), met {  }
      gap at the press 2.16, after 10/20/30/40 ticks [3.54, 4.54, 5.56, 6.6], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_yearling cut try 1: hp 36.0 -> 36.0, state fleeing, he (122.6241, 6.0, 67.71962), me (122.5645, 5.895106, 78.09238), met {  }
      gap at the press 2.11, after 10/20/30/40 ticks [3.12, 4.33, 5.32, 6.33], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_yearling cut try 2: hp 36.0 -> 36.0, state fleeing, he (122.6241, 6.0, 58.44552), me (122.6241, 6.009, 68.56461), met {  }
      gap at the press 2.15, after 10/20/30/40 ticks [3.34, 4.32, 5.3, 6.38], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_yearling cut try 3: hp 36.0 -> 36.0, state fleeing, he (122.6241, 6.0, 49.1767), me (122.6241, 6.008807, 59.29115), met {  }
      gap at the press 2.13, after 10/20/30/40 ticks [3.42, 4.42, 5.44, 6.49], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_yearling cut try 4: hp 36.0 -> 36.0, state fleeing, he (122.6229, 6.5, 39.81069), me (122.6244, 6.008675, 50.02218), met {  }
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 0.0 } UNHURT ["stag_hart", "stag_buck", "stag_yearling"]
```

OLD_free_2:
```
      gap at the press 2.18, after 10/20/30/40 ticks [3.16, 4.05, 5.04, 6.11], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_hart cut try 1: hp 42.0 -> 42.0, state fleeing, he (150.1055, 8.0, 54.53211), me (149.9869, 7.616553, 64.32423), met {  }
      gap at the press 2.19, after 10/20/30/40 ticks [3.09, 3.98, 4.97, 5.98], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_hart cut try 2: hp 42.0 -> 42.0, state fleeing, he (150.1055, 8.0, 45.65481), me (150.1055, 8.009443, 55.3773), met {  }
      gap at the press 2.16, after 10/20/30/40 ticks [3.12, 3.93, 4.93, 5.97], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_hart cut try 3: hp 42.0 -> 42.0, state fleeing, he (150.1054, 8.0, 36.77947), me (150.1057, 8.009198, 46.50019), met {  }
      gap at the press 2.14, after 10/20/30/40 ticks [3.07, 3.93, 4.92, 5.94], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_hart cut try 4: hp 42.0 -> 42.0, state fleeing, he (150.1054, 8.0, 27.95835), me (150.1054, 8.009341, 37.62466), met {  }
      gap at the press 2.14, after 10/20/30/40 ticks [3.11, 3.97, 4.95, 5.99], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_buck cut try 1: hp 36.0 -> 36.0, state fleeing, he (141.999, 6.75, 51.26495), me (141.9992, 6.759378, 60.95494), met {  }
      gap at the press 2.18, after 10/20/30/40 ticks [3.11, 3.97, 4.94, 5.99], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_buck cut try 2: hp 36.0 -> 36.0, state fleeing, he (141.999, 7.0, 42.39367), me (141.999, 6.759468, 52.11077), met {  }
      gap at the press 2.14, after 10/20/30/40 ticks [3.07, 3.95, 4.93, 5.99], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_buck cut try 3: hp 36.0 -> 36.0, state fleeing, he (141.999, 7.0, 33.54793), me (141.9991, 7.009438, 43.23967), met {  }
      gap at the press 2.18, after 10/20/30/40 ticks [3.11, 3.97, 4.96, 5.97], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_buck cut try 4: hp 36.0 -> 36.0, state fleeing, he (141.999, 7.0, 24.67686), me (141.9992, 7.009398, 34.39367), met {  }
      gap at the press 2.16, after 10/20/30/40 ticks [3.14, 3.97, 4.96, 6.01], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_yearling cut try 1: hp 36.0 -> 36.0, state fleeing, he (122.7271, 6.0, 67.85696), me (122.1241, 5.753651, 77.55052), met {  }
      gap at the press 2.18, after 10/20/30/40 ticks [3.11, 3.97, 4.96, 5.97], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_yearling cut try 2: hp 36.0 -> 36.0, state fleeing, he (122.7271, 6.0, 58.98414), me (122.7272, 6.009297, 68.70231), met {  }
      gap at the press 2.14, after 10/20/30/40 ticks [3.07, 3.93, 4.92, 5.97], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_yearling cut try 3: hp 36.0 -> 36.0, state fleeing, he (122.7272, 6.0, 50.11123), me (122.727, 6.008991, 59.8292), met {  }
      gap at the press 2.14, after 10/20/30/40 ticks [3.07, 3.92, 4.9, 5.97], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_yearling cut try 4: hp 36.0 -> 36.0, state fleeing, he (122.726, 6.5, 41.28253), me (122.7275, 6.009485, 50.95672), met {  }
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 0.0 } UNHURT ["stag_hart", "stag_buck", "stag_yearling"]
```

OLD_free_3:
```
      gap at the press 2.18, after 10/20/30/40 ticks [3.21, 4.17, 5.21, 6.22], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_hart cut try 1: hp 42.0 -> 42.0, state fleeing, he (145.9424, 7.5, 46.25058), me (145.9419, 7.008836, 56.18923), met {  }
      gap at the press 2.25, after 10/20/30/40 ticks [3.2, 4.09, 5.1, 6.11], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_hart cut try 2: hp 42.0 -> 42.0, state fleeing, he (146.4656, 7.5, 37.38157), me (145.8269, 7.380289, 47.2159), met {  }
      gap at the press 2.17, after 10/20/30/40 ticks [3.15, 3.96, 4.94, 5.98], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_hart cut try 3: hp 42.0 -> 42.0, state fleeing, he (146.4656, 7.0, 28.55114), me (146.4659, 7.509089, 38.22712), met {  }
      gap at the press 2.17, after 10/20/30/40 ticks [3.12, 3.97, 4.96, 5.96], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_hart cut try 4: hp 42.0 -> 42.0, state fleeing, he (146.912, 7.5, 19.67698), me (146.4138, 7.24264, 29.37376), met {  }
      gap at the press 2.14, after 10/20/30/40 ticks [3.1, 3.95, 4.93, 5.96], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_buck cut try 1: hp 36.0 -> 36.0, state fleeing, he (141.8791, 6.75, 51.00912), me (141.8789, 6.75898, 60.67662), met {  }
      gap at the press 2.18, after 10/20/30/40 ticks [3.11, 3.96, 4.95, 6.0], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_buck cut try 2: hp 36.0 -> 36.0, state fleeing, he (141.8791, 7.0, 42.15065), me (141.8793, 6.758943, 51.8546), met {  }
      gap at the press 2.18, after 10/20/30/40 ticks [3.11, 3.96, 4.94, 5.96], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_buck cut try 3: hp 36.0 -> 36.0, state fleeing, he (141.8791, 7.0, 33.26072), me (141.8791, 7.009461, 42.99584), met {  }
      gap at the press 2.14, after 10/20/30/40 ticks [3.05, 3.92, 4.9, 5.93], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_buck cut try 4: hp 36.0 -> 36.0, state fleeing, he (141.8791, 7.0, 24.42207), me (141.8791, 7.009064, 34.10628), met {  }
      gap at the press 2.15, after 10/20/30/40 ticks [3.17, 3.95, 4.95, 6.0], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_yearling cut try 1: hp 36.0 -> 36.0, state fleeing, he (122.7018, 6.0, 67.97478), me (122.1078, 5.737247, 77.65907), met {  }
      gap at the press 2.18, after 10/20/30/40 ticks [3.11, 3.97, 4.96, 5.97], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_yearling cut try 2: hp 36.0 -> 36.0, state fleeing, he (122.7018, 6.0, 59.10263), me (122.7018, 6.009421, 68.81986), met {  }
      gap at the press 2.14, after 10/20/30/40 ticks [3.16, 3.93, 4.92, 5.97], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_yearling cut try 3: hp 36.0 -> 36.0, state fleeing, he (122.7006, 6.0, 50.22963), me (122.702, 6.009108, 59.94805), met {  }
      gap at the press 2.14, after 10/20/30/40 ticks [3.07, 3.92, 4.9, 5.97], the blade met { "hit": false, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.45, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "" }
    stag_yearling cut try 4: hp 36.0 -> 36.0, state fleeing, he (122.7006, 6.5, 41.40041), me (122.7006, 6.009247, 51.07471), met {  }
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 0.0 } UNHURT ["stag_hart", "stag_buck", "stag_yearling"]
```

OLD_held_1:
```
      gap at the press 1.30, after 10/20/30/40 ticks [1.22, 1.15, 1.13, 1.13], the blade met { "hit": true, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.16999923706055, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "stag_hart", "contact_gap_m": 0.07178066825867, "contact_clip_t": 0.29605555555556, "contact_dist_m": 1.
    stag_hart cut try 1: hp 42.0 -> 14.3, state fleeing, he (150.0002, 8.0, 56.43137), me (149.9985, 8.000196, 57.6927), met {  }
      gap at the press 1.30, after 10/20/30/40 ticks [1.24, 1.15, 1.13, 1.13], the blade met { "hit": true, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.17000305175781, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "stag_buck", "contact_gap_m": 0.08162479257584, "contact_clip_t": 0.29605555555556, "contact_dist_m": 1.
    stag_buck cut try 1: hp 36.0 -> 6.7, state fleeing, he (168.0, 9.0, 96.46971), me (168.0, 9.000196, 97.69011), met {  }
      gap at the press 1.30, after 10/20/30/40 ticks [1.27, 1.15, 1.12, 1.11], the blade met { "hit": true, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.17000305175781, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "stag_yearling", "contact_gap_m": 0.08296714878082, "contact_clip_t": 0.29605555555556, "contact_dist_m"
    stag_yearling cut try 1: hp 36.0 -> 0.0, state defeated, he (140.9528, 7.0, 104.9888), me (140.9528, 7.168208, 106.0992), met {  }
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 27.7, "stag_buck": 29.3, "stag_yearling": 36.0 }
```

OLD_held_2:
```
      gap at the press 1.30, after 10/20/30/40 ticks [1.26, 1.16, 1.14, 1.13], the blade met { "hit": true, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.16999923706055, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "stag_hart", "contact_gap_m": 0.07233660078049, "contact_clip_t": 0.29605555555556, "contact_dist_m": 1.
    stag_hart cut try 1: hp 42.0 -> 14.3, state fleeing, he (150.0001, 8.0, 56.51112), me (149.9985, 8.000196, 57.73156), met {  }
      gap at the press 1.30, after 10/20/30/40 ticks [1.22, 1.15, 1.13, 1.13], the blade met { "hit": true, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.17000305175781, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "stag_buck", "contact_gap_m": 0.08137481069565, "contact_clip_t": 0.29605555555556, "contact_dist_m": 1.
    stag_buck cut try 1: hp 36.0 -> 6.7, state fleeing, he (168.0, 9.0, 96.7778), me (168.0001, 9.009358, 98.04279), met {  }
      gap at the press 1.30, after 10/20/30/40 ticks [1.27, 1.17, 1.14, 1.13], the blade met { "hit": true, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.17000305175781, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "stag_yearling", "contact_gap_m": 0.09095274066925, "contact_clip_t": 0.29605555555556, "contact_dist_m"
    stag_yearling cut try 1: hp 36.0 -> 0.0, state defeated, he (141.1682, 7.0, 105.5099), me (141.1681, 7.258831, 106.6412), met {  }
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 27.7, "stag_buck": 29.3, "stag_yearling": 36.0 }
```

OLD_held_3:
```
      gap at the press 1.30, after 10/20/30/40 ticks [1.27, 1.17, 1.14, 1.13], the blade met { "hit": true, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.16999923706055, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "stag_hart", "contact_gap_m": 0.07377813911438, "contact_clip_t": 0.29605555555556, "contact_dist_m": 1.
    stag_hart cut try 1: hp 42.0 -> 14.3, state fleeing, he (150.0002, 8.0, 56.47295), me (149.9985, 8.000196, 57.73691), met {  }
      gap at the press 1.30, after 10/20/30/40 ticks [1.27, 1.17, 1.14, 1.13], the blade met { "hit": true, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.17000305175781, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "stag_buck", "contact_gap_m": 0.08140002346039, "contact_clip_t": 0.29605555555556, "contact_dist_m": 1.
    stag_buck cut try 1: hp 36.0 -> 6.7, state fleeing, he (168.0, 9.0, 96.74773), me (168.0001, 9.009358, 98.0118), met {  }
      gap at the press 1.30, after 10/20/30/40 ticks [1.26, 1.16, 1.14, 1.13], the blade met { "hit": true, "reach_m": 1.145, "arc_deg": 120.0, "lunge_m": 0.17000305175781, "heavy": false, "profile": "tp", "archetype": "rondel_dagger", "target_id": "stag_yearling", "contact_gap_m": 0.09229712343216, "contact_clip_t": 0.29605555555556, "contact_dist_m"
    stag_yearling cut try 1: hp 36.0 -> 0.0, state defeated, he (141.2522, 7.0, 105.711), me (141.2522, 7.259329, 106.8425), met {  }
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 27.7, "stag_buck": 29.3, "stag_yearling": 36.0 }
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| NEW_free_1 | **FAIL** (exit 1) | 137 | 2.4 |  |
| NEW_free_2 | **FAIL** (exit 1) | 108 | 2.4 |  |
| NEW_free_3 | **FAIL** (exit 1) | 102 | 2.4 |  |
| NEW_held_1 | **FAIL** (exit 1) | 106 | 2.4 |  |
| NEW_held_2 | **FAIL** (exit 1) | 96 | 2.4 |  |
| NEW_held_3 | **FAIL** (exit 1) | 92 | 2.5 |  |
| OLD_free_1 | **FAIL** (exit 1) | 157 | 2.4 |  |
| OLD_free_2 | **FAIL** (exit 1) | 126 | 2.4 |  |
| OLD_free_3 | **FAIL** (exit 1) | 124 | 2.4 |  |
| OLD_held_1 | **FAIL** (exit 1) | 120 | 2.4 |  |
| OLD_held_2 | **FAIL** (exit 1) | 110 | 2.4 |  |
| OLD_held_3 | **FAIL** (exit 1) | 114 | 2.4 |  |

```
NEW_free_1
  [FAIL] EF1 the bolt takes health from every foe: { "stag_buck": 29.2, "stag_yearling": 29.1 }
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 0.0 } UNHURT ["stag_hart", "stag_buck", "stag_yearling"]
NEW_free_2
  [FAIL] EF1 the bolt takes health from every foe: { "stag_buck": 29.3, "stag_yearling": 29.1 }
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 0.0 } UNHURT ["stag_hart", "stag_buck", "stag_yearling"]
NEW_free_3
  [FAIL] EF1 the bolt takes health from every foe: { "stag_buck": 28.9, "stag_yearling": 28.9 }
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 0.0 } UNHURT ["stag_hart", "stag_buck", "stag_yearling"]
NEW_held_1
  [FAIL] EF1 the bolt takes health from every foe: { "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 29.0 } UNHURT ["stag_hart", "stag_buck"]
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 27.7, "stag_buck": 29.3, "stag_yearling": 36.0 }
NEW_held_2
  [FAIL] EF1 the bolt takes health from every foe: { "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 29.2 } UNHURT ["stag_hart", "stag_buck"]
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 27.7, "stag_buck": 29.3, "stag_yearling": 36.0 }
NEW_held_3
  [FAIL] EF1 the bolt takes health from every foe: { "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 29.0 } UNHURT ["stag_hart", "stag_buck"]
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 27.7, "stag_buck": 29.3, "stag_yearling": 36.0 }
OLD_free_1
  [FAIL] EF1 the bolt takes health from every foe: { "stag_buck": 29.1, "stag_yearling": 29.1 }
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 0.0 } UNHURT ["stag_hart", "stag_buck", "stag_yearling"]
  [FAIL] EF4 the bolt takes health from the barrow's foes: { "barrow_skeleton_1": 37.7, "barrow_skeleton_2": 37.7, "barrow_skeleton_3": 38.0, "barrow_giant_spider_4": 0.0, "barrow_giant_spider_5": 0.0, "barrow_goblin_tribe_6": 29.1, "barrow_goblin_tribe_7": 29.2, "barrow_goblin_tribe_8": 29.0 }, 5 of them before a wall UNHURT ["barrow_giant_spider_4", "barrow_giant_spider_5"]
  [FAIL] EF5 the cut takes health from the barrow's foes: { "barrow_skeleton_1": 19.4, "barrow_skeleton_2": 10.2, "barrow_skeleton_3": 15.1, "barrow_giant_spider_4": 0.0, "barrow_giant_spider_5": 0.0, "barrow_goblin_tribe_6": 29.3, "barrow_goblin_tribe_7": 21.6, "barrow_goblin_tribe_8": 13.9 }, 6 of them before a wall UNHURT ["barrow_giant_spider_4", "barrow_giant_spider_5"]
OLD_free_2
  [FAIL] EF1 the bolt takes health from every foe: { "stag_buck": 29.0, "stag_yearling": 29.2 }
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 0.0 } UNHURT ["stag_hart", "stag_buck", "stag_yearling"]
  [FAIL] EF4 the bolt takes health from the barrow's foes: { "barrow_skeleton_1": 37.7, "barrow_skeleton_2": 38.0, "barrow_skeleton_3": 38.0, "barrow_giant_spider_4": 0.0, "barrow_giant_spider_5": 0.0, "barrow_goblin_tribe_6": 29.2, "barrow_goblin_tribe_7": 29.0, "barrow_goblin_tribe_8": 29.0 }, 5 of them before a wall UNHURT ["barrow_giant_spider_4", "barrow_giant_spider_5"]
  [FAIL] EF5 the cut takes health from the barrow's foes: { "barrow_skeleton_1": 19.4, "barrow_skeleton_2": 10.2, "barrow_skeleton_3": 15.1, "barrow_giant_spider_4": 0.0, "barrow_giant_spider_5": 0.0, "barrow_goblin_tribe_6": 29.3, "barrow_goblin_tribe_7": 21.6, "barrow_goblin_tribe_8": 13.9 }, 6 of them before a wall UNHURT ["barrow_giant_spider_4", "barrow_giant_spider_5"]
OLD_free_3
  [FAIL] EF1 the bolt takes health from every foe: { "stag_hart": 29.0, "stag_buck": 28.9, "stag_yearling": 29.1 }
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 0.0 } UNHURT ["stag_hart", "stag_buck", "stag_yearling"]
  [FAIL] EF4 the bolt takes health from the barrow's foes: { "barrow_skeleton_1": 38.0, "barrow_skeleton_2": 37.7, "barrow_skeleton_3": 38.0, "barrow_giant_spider_4": 0.0, "barrow_giant_spider_5": 0.0, "barrow_goblin_tribe_6": 29.0, "barrow_goblin_tribe_7": 29.2, "barrow_goblin_tribe_8": 29.2 }, 5 of them before a wall UNHURT ["barrow_giant_spider_4", "barrow_giant_spider_5"]
  [FAIL] EF5 the cut takes health from the barrow's foes: { "barrow_skeleton_1": 19.4, "barrow_skeleton_2": 10.2, "barrow_skeleton_3": 15.1, "barrow_giant_spider_4": 0.0, "barrow_giant_spider_5": 0.0, "barrow_goblin_tribe_6": 29.3, "barrow_goblin_tribe_7": 21.6, "barrow_goblin_tribe_8": 13.9 }, 6 of them before a wall UNHURT ["barrow_giant_spider_4", "barrow_giant_spider_5"]
OLD_held_1
  [FAIL] EF1 the bolt takes health from every foe: { "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 29.1 } UNHURT ["stag_hart", "stag_buck"]
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 27.7, "stag_buck": 29.3, "stag_yearling": 36.0 }
  [FAIL] EF4 the bolt takes health from the barrow's foes: { "barrow_skeleton_1": 37.7, "barrow_skeleton_2": 37.8, "barrow_skeleton_3": 37.6, "barrow_giant_spider_4": 0.0, "barrow_giant_spider_5": 0.0, "barrow_goblin_tribe_6": 29.1, "barrow_goblin_tribe_7": 29.0, "barrow_goblin_tribe_8": 29.2 }, 5 of them before a wall UNHURT ["barrow_giant_spider_4", "barrow_giant_spider_5"]
  [FAIL] EF5 the cut takes health from the barrow's foes: { "barrow_skeleton_1": 19.4, "barrow_skeleton_2": 10.2, "barrow_skeleton_3": 15.1, "barrow_giant_spider_4": 0.0, "barrow_giant_spider_5": 0.0, "barrow_goblin_tribe_6": 29.3, "barrow_goblin_tribe_7": 21.6, "barrow_goblin_tribe_8": 13.9 }, 6 of them before a wall UNHURT ["barrow_giant_spider_4", "barrow_giant_spider_5"]
OLD_held_2
  [FAIL] EF1 the bolt takes health from every foe: { "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 29.0 } UNHURT ["stag_hart", "stag_buck"]
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 27.7, "stag_buck": 29.3, "stag_yearling": 36.0 }
  [FAIL] EF4 the bolt takes health from the barrow's foes: { "barrow_skeleton_1": 38.0, "barrow_skeleton_2": 37.8, "barrow_skeleton_3": 37.7, "barrow_giant_spider_4": 0.0, "barrow_giant_spider_5": 0.0, "barrow_goblin_tribe_6": 29.2, "barrow_goblin_tribe_7": 29.0, "barrow_goblin_tribe_8": 29.2 }, 5 of them before a wall UNHURT ["barrow_giant_spider_4", "barrow_giant_spider_5"]
  [FAIL] EF5 the cut takes health from the barrow's foes: { "barrow_skeleton_1": 19.4, "barrow_skeleton_2": 10.2, "barrow_skeleton_3": 15.1, "barrow_giant_spider_4": 0.0, "barrow_giant_spider_5": 0.0, "barrow_goblin_tribe_6": 29.3, "barrow_goblin_tribe_7": 21.6, "barrow_goblin_tribe_8": 13.9 }, 6 of them before a wall UNHURT ["barrow_giant_spider_4", "barrow_giant_spider_5"]
OLD_held_3
  [FAIL] EF1 the bolt takes health from every foe: { "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 29.0 } UNHURT ["stag_hart", "stag_buck"]
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 27.7, "stag_buck": 29.3, "stag_yearling": 36.0 }
  [FAIL] EF4 the bolt takes health from the barrow's foes: { "barrow_skeleton_1": 37.7, "barrow_skeleton_2": 37.8, "barrow_skeleton_3": 38.0, "barrow_giant_spider_4": 0.0, "barrow_giant_spider_5": 0.0, "barrow_goblin_tribe_6": 29.2, "barrow_goblin_tribe_7": 29.0, "barrow_goblin_tribe_8": 29.0 }, 5 of them before a wall UNHURT ["barrow_giant_spider_4", "barrow_giant_spider_5"]
  [FAIL] EF5 the cut takes health from the barrow's foes: { "barrow_skeleton_1": 19.4, "barrow_skeleton_2": 10.2, "barrow_skeleton_3": 15.1, "barrow_giant_spider_4": 0.0, "barrow_giant_spider_5": 0.0, "barrow_goblin_tribe_6": 29.3, "barrow_goblin_tribe_7": 21.6, "barrow_goblin_tribe_8": 13.9 }, 6 of them before a wall UNHURT ["barrow_giant_spider_4", "barrow_giant_spider_5"]
```
