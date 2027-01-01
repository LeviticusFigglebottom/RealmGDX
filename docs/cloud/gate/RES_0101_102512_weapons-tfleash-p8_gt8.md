# Result 0101_102512_weapons-tfleash-p8_gt8 (FINAL, 10:38 UTC, by GT8)
- branch: claude/prod-weapons-tfleash@d7b48bf3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_tall_foe_in_hall | **FAIL** | 2 | 43 | 0 | 0 |

**test_tall_foe_in_hall** (rc=2, 43 s)
```
  [FAIL] TFS a host without one :: tick 268 to 275; his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles,his crest; he at (2.5, 0.0, 3.6), the foe 1.5 m off, arm 0.45, tight true, fade 0.00
  [FAIL] LEASH tick 737 piv 3.03 -> 1.44 h_cur 3.02 | off (0.0, 0.0, 0.0) frac 0.1855/0.1914 meets 0  | off (0.001, 0.0, 0.0) frac 0.1855/0.1914 meets 0  | off (0.0, 0.0, 0.001) frac 0.1738/0.1797 meets 0  | off (0.0, 0.01, 0.0) frac 0.1855/0.1914 meets 0  | off (0.03, 0.0, 0.03) frac 0.0625/0.0684 meets 1 @StaticBody3D@5(0.0, 0.0, 0.0) | at the start 0 ; profile locked, head_hid true
  [FAIL] TFS a host without one :: tick 737 to 746; head,his crest,he is not in it soles,his crest,he is not in it soles,his crest,he is not in it his crest,he is not in it his crest,he is not in it soles,he is not in it soles,he is not in it he is not in it soles,he is not in it soles,he is not in it; he at (-2.2, 0.0, -5.0), the foe 2.8 m off, arm 0.02, tight true, fade 0.40
  [FAIL] LEASH tick 775 piv 3.06 -> 1.00 h_cur 3.04 | off (0.0, 0.0, 0.0) frac 0.0244/0.0273 meets 1 @StaticBody3D@5(0.0, 0.0, 0.0) | off (0.001, 0.0, 0.0) frac 0.0273/0.0303 meets 1 @StaticBody3D@5(0.0, 0.0, 0.0) | off (0.0, 0.0, 0.001) frac 0.0244/0.0273 meets 1 @StaticBody3D@5(0.0, 0.0, 0.0) | off (0.0, 0.01, 0.0) frac 0.0244/0.0273 meets 1 @StaticBody3D@5(0.0, 0.0, 0.0) | off (0.03, 0.0, 0.03) frac 0.0596/0.0625 meets 1 @StaticBody3D@5(0.0, 0.0, 0.0) | at the start 0 ; profile locked, head_hid false
  [FAIL] TFS a host without one :: tick 775 to 779; head,his crest head,his crest his crest his crest his crest; he at (-1.7, 0.0, -5.0), the foe 2.9 m off, arm 0.30, tight true, fade 0.00
  [FAIL] TFS a host without one :: tick 1024 to 1030; soles soles soles soles soles soles soles; he at (2.4, 0.0, -1.5), the foe 2.2 m off, arm 0.56, tight true, fade 0.00
  [FAIL] TF2 :: a host without one: 30 of 1238 ticks, at most 0.17 s on end ({ "soles": (0.12, -1.07), "he is not in it": (0.0, 0.55) })
  [FAIL] TFS a host with its own view :: tick 268 to 273; his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles; he at (2.5, 0.0, 3.6), the foe 1.5 m off, arm 1.00, tight true, fade 0.00
  [FAIL] LEASH tick 737 piv 2.97 -> 1.43 h_cur 2.95 | off (0.0, 0.0, 0.0) frac 0.1855/0.1914 meets 0  | off (0.001, 0.0, 0.0) frac 0.1855/0.1914 meets 0  | off (0.0, 0.0, 0.001) frac 0.1738/0.1797 meets 0  | off (0.0, 0.01, 0.0) frac 0.1855/0.1914 meets 0  | off (0.03, 0.0, 0.03) frac 0.0625/0.0684 meets 1 @StaticBody3D@5(0.0, 0.0, 0.0) | at the start 0 ; profile locked, head_hid true
  [FAIL] TFS a host with its own view :: tick 737 to 749; head,his crest,he is not in it soles,his crest,he is not in it soles,his crest,he is not in it soles,his crest,he is not in it soles,his crest,he is not in it soles,his crest,he is not in it soles,his crest,he is not in it soles,head,he is not in it soles,head; he at (-2.1, 0.0, -5.0), the foe 2.8 m off, arm 0.10, tight true, fade 0.40
  [FAIL] LEASH tick 775 piv 2.97 -> 1.00 h_cur 2.95 | off (0.0, 0.0, 0.0) frac 0.0244/0.0273 meets 1 @StaticBody3D@5(0.0, 0.0, 0.0) | off (0.001, 0.0, 0.0) frac 0.0273/0.0303 meets 1 @StaticBody3D@5(0.0, 0.0, 0.0) | off (0.0, 0.0, 0.001) frac 0.0244/0.0273 meets 1 @StaticBody3D@5(0.0, 0.0, 0.0) | off (0.0, 0.01, 0.0) frac 0.0244/0.0273 meets 1 @StaticBody3D@5(0.0, 0.0, 0.0) | off (0.03, 0.0, 0.03) frac 0.0596/0.0625 meets 1 @StaticBody3D@5(0.0, 0.0, 0.0) | at the start 0 ; profile locked, head_hid true
  [FAIL] TFS a host with its own view :: tick 775 to 784; soles,head,his crest,he is not in it soles,head,his crest,he is not in it soles,head,his crest,he is not in it soles,head,his crest,he is not in it soles,head,his crest,he is not in it soles,head,he is not in it soles,he is not in it he is not in it he is not ; he at (-1.6, 0.0, -5.0), the foe 2.9 m off, arm 0.43, tight true, fade 0.40
  [FAIL] TFS a host with its own view :: tick 957 to 962; soles soles soles soles soles soles; he at (1.6, 0.0, -2.9), the foe 1.5 m off, arm 0.36, tight true, fade 0.00
  [FAIL] TFS a host with its own view :: tick 1416 to 1423; soles soles soles soles soles soles soles soles; he at (-1.9, 0.0, 5.0), the foe 2.8 m off, arm 0.30, tight true, fade 0.00
  [FAIL] TF2 :: a host with its own view: 43 of 1238 ticks, at most 0.22 s on end ({ "he is not in it": (0.0, 0.55) })
```

**Taken by GT8, 10:36 UTC: test_tall_foe_in_hall.** What is not named here is free.

