# Result 0101_102512_weapons-tfleash-p8_gt8 (FINAL, 10:40 UTC, by GT8)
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

**The measure, whole** (rc 2, 43 s; TF2 30 and 43 of 1238 ticks, the same as GT9's trace on a9824b1a). At tick 737 the cast upward stops at 0.186 of its way though nothing is met at the place where it stops, and 1 mm aside or 1 cm higher changes nothing; 3 cm aside (x and z) it stops already at 0.06 on a body at (0, 0, 0). At tick 775 that same kind of body is met at once (0.024).
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
       middle, 1.5 m, 2.1 tall: both whole (arm 3.8, lens 2.8 up, pitch -0.30, fov 52, tight false)
       middle, 1.5 m, 2.5 tall: both whole (arm 0.8, lens 3.2 up, pitch -0.76, fov 62, tight true)
       middle, 3.0 m, 2.1 tall: both whole (arm 3.1, lens 2.9 up, pitch -0.35, fov 61, tight true)
       middle, 3.0 m, 2.5 tall: both whole (arm 0.7, lens 3.2 up, pitch -0.73, fov 68, tight true)
       across, 1.5 m, 2.1 tall: both whole (arm 1.9, lens 2.7 up, pitch -0.53, fov 61, tight true)
       across, 1.5 m, 2.5 tall: both whole (arm 0.8, lens 3.2 up, pitch -0.75, fov 62, tight true)
       across, 3.0 m, 2.1 tall: both whole (arm 1.9, lens 2.8 up, pitch -0.52, fov 61, tight true)
       across, 3.0 m, 2.5 tall: both whole (arm 0.6, lens 3.2 up, pitch -0.73, fov 68, tight true)
       along the side wall, 1.5 m, 2.1 tall: both whole (arm 5.0, lens 3.0 up, pitch -0.29, fov 52, tight false)
       along the side wall, 1.5 m, 2.5 tall: both whole (arm 0.5, lens 3.1 up, pitch -0.79, fov 63, tight true)
       along the side wall, 3.0 m, 2.1 tall: both whole (arm 3.1, lens 2.9 up, pitch -0.35, fov 61, tight true)
       along the side wall, 3.0 m, 2.5 tall: both whole (arm 0.6, lens 3.2 up, pitch -0.74, fov 68, tight true)
       back to the end wall, 1.5 m, 2.1 tall: both whole (arm 2.0, lens 2.9 up, pitch -0.54, fov 61, tight true)
       back to the end wall, 1.5 m, 2.5 tall: both whole (arm 0.6, lens 3.1 up, pitch -0.77, fov 63, tight true)
       back to the end wall, 3.0 m, 2.1 tall: both whole (arm 1.1, lens 2.7 up, pitch -0.66, fov 64, tight true)
       back to the end wall, 3.0 m, 2.5 tall: both whole (arm 0.7, lens 3.1 up, pitch -0.73, fov 68, tight true)
       back to the side wall, 1.5 m, 2.1 tall: both whole (arm 1.7, lens 2.7 up, pitch -0.58, fov 61, tight true)
       back to the side wall, 1.5 m, 2.5 tall: both whole (arm 0.4, lens 3.1 up, pitch -0.79, fov 64, tight true)
       back to the side wall, 3.0 m, 2.1 tall: both whole (arm 1.7, lens 2.7 up, pitch -0.59, fov 61, tight true)
       back to the side wall, 3.0 m, 2.5 tall: both whole (arm 0.4, lens 3.1 up, pitch -0.75, fov 69, tight true)
       corner, 1.5 m, 2.1 tall: { "soles": (-0.16, -5.33), "head": (-0.35, 1.53), "he is not in it": (1.0, 0.0) } (arm 0.1, lens 1.5 up, pitch -0.21, fov 62, tight true)
       corner, 1.5 m, 2.5 tall: { "soles": (-0.36, -12.17), "head": (-0.31, 1.08), "his soles": (-0.16, -1.11), "he is not in it": (1.0, 0.0) } (arm 0.1, lens 1.5 up, pitch -0.04, fov 62, tight true)
       corner, 3.0 m, 2.1 tall: { "soles": (-0.14, -4.36), "head": (-0.38, 1.74), "he is not in it": (1.0, 0.0) } (arm 0.1, lens 1.5 up, pitch -0.27, fov 62, tight true)
       corner, 3.0 m, 2.5 tall: { "soles": (-0.16, -5.25), "head": (-0.36, 1.55), "he is not in it": (1.0, 0.0) } (arm 0.1, lens 1.5 up, pitch -0.21, fov 62, tight true)
  [PASS] TF1 :: a host without one: 0 of 24 not whole: 
  [FAIL] TFS a host without one :: tick 268 to 275; his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles,his crest; he at (2.5, 0.0, 3.6), the foe 1.5 m off, arm 0.45, tight true, fade 0.00
  [FAIL] LEASH tick 737 piv 3.03 -> 1.44 h_cur 3.02 | off (0.0, 0.0, 0.0) frac 0.1855/0.1914 meets 0  | off (0.001, 0.0, 0.0) frac 0.1855/0.1914 meets 0  | off (0.0, 0.0, 0.001) frac 0.1738/0.1797 meets 0  | off (0.0, 0.01, 0.0) frac 0.1855/0.1914 meets 0  | off (0.03, 0.0, 0.03) frac 0.0625/0.0684 meets 1 @StaticBody3D@5(0.0, 0.0, 0.0) | at the start 0 ; profile locked, head_hid true
  [FAIL] TFS a host without one :: tick 737 to 746; head,his crest,he is not in it soles,his crest,he is not in it soles,his crest,he is not in it his crest,he is not in it his crest,he is not in it soles,he is not in it soles,he is not in it he is not in it soles,he is not in it soles,he is not in it; he at (-2.2, 0.0, -5.0), the foe 2.8 m off, arm 0.02, tight true, fade 0.40
  [FAIL] LEASH tick 775 piv 3.06 -> 1.00 h_cur 3.04 | off (0.0, 0.0, 0.0) frac 0.0244/0.0273 meets 1 @StaticBody3D@5(0.0, 0.0, 0.0) | off (0.001, 0.0, 0.0) frac 0.0273/0.0303 meets 1 @StaticBody3D@5(0.0, 0.0, 0.0) | off (0.0, 0.0, 0.001) frac 0.0244/0.0273 meets 1 @StaticBody3D@5(0.0, 0.0, 0.0) | off (0.0, 0.01, 0.0) frac 0.0244/0.0273 meets 1 @StaticBody3D@5(0.0, 0.0, 0.0) | off (0.03, 0.0, 0.03) frac 0.0596/0.0625 meets 1 @StaticBody3D@5(0.0, 0.0, 0.0) | at the start 0 ; profile locked, head_hid false
  [FAIL] TFS a host without one :: tick 775 to 779; head,his crest head,his crest his crest his crest his crest; he at (-1.7, 0.0, -5.0), the foe 2.9 m off, arm 0.30, tight true, fade 0.00
  [FAIL] TFS a host without one :: tick 1024 to 1030; soles soles soles soles soles soles soles; he at (2.4, 0.0, -1.5), the foe 2.2 m off, arm 0.56, tight true, fade 0.00
  [FAIL] TF2 :: a host without one: 30 of 1238 ticks, at most 0.17 s on end ({ "soles": (0.12, -1.07), "he is not in it": (0.0, 0.55) })
  [PASS] TF3 :: a host without one: at most 13 % ceiling (lens 0.22, 3.11 up, 6.62 from the wall before it, pitch -0.36, fov 61, he at (-2.3, 0.0, -3.1), the foe at (-2.9, 0.0, -1.7))
       middle, 1.5 m, 2.1 tall: both whole (arm 3.2, lens 2.8 up, pitch -0.34, fov 61, tight true)
       middle, 1.5 m, 2.5 tall: both whole (arm 1.2, lens 3.2 up, pitch -0.70, fov 61, tight true)
       middle, 3.0 m, 2.1 tall: both whole (arm 3.7, lens 2.9 up, pitch -0.33, fov 52, tight false)
       middle, 3.0 m, 2.5 tall: both whole (arm 0.9, lens 3.2 up, pitch -0.72, fov 65, tight true)
       across, 1.5 m, 2.1 tall: both whole (arm 2.4, lens 2.7 up, pitch -0.41, fov 61, tight true)
       across, 1.5 m, 2.5 tall: both whole (arm 1.3, lens 3.2 up, pitch -0.70, fov 61, tight true)
       across, 3.0 m, 2.1 tall: both whole (arm 2.4, lens 2.7 up, pitch -0.40, fov 61, tight true)
       across, 3.0 m, 2.5 tall: both whole (arm 0.9, lens 3.2 up, pitch -0.71, fov 65, tight true)
       along the side wall, 1.5 m, 2.1 tall: both whole (arm 4.2, lens 2.9 up, pitch -0.30, fov 52, tight false)
       along the side wall, 1.5 m, 2.5 tall: both whole (arm 1.1, lens 3.2 up, pitch -0.73, fov 61, tight true)
       along the side wall, 3.0 m, 2.1 tall: both whole (arm 4.0, lens 2.9 up, pitch -0.31, fov 52, tight false)
       along the side wall, 3.0 m, 2.5 tall: both whole (arm 0.8, lens 3.1 up, pitch -0.73, fov 66, tight true)
       back to the end wall, 1.5 m, 2.1 tall: both whole (arm 1.7, lens 2.6 up, pitch -0.53, fov 61, tight true)
       back to the end wall, 1.5 m, 2.5 tall: both whole (arm 1.0, lens 3.1 up, pitch -0.73, fov 61, tight true)
       back to the end wall, 3.0 m, 2.1 tall: both whole (arm 1.8, lens 2.8 up, pitch -0.55, fov 61, tight true)
       back to the end wall, 3.0 m, 2.5 tall: both whole (arm 1.0, lens 3.2 up, pitch -0.71, fov 65, tight true)
       back to the side wall, 1.5 m, 2.1 tall: both whole (arm 1.6, lens 2.6 up, pitch -0.58, fov 61, tight true)
       back to the side wall, 1.5 m, 2.5 tall: both whole (arm 0.8, lens 3.1 up, pitch -0.76, fov 61, tight true)
       back to the side wall, 3.0 m, 2.1 tall: both whole (arm 1.7, lens 2.6 up, pitch -0.56, fov 61, tight true)
       back to the side wall, 3.0 m, 2.5 tall: both whole (arm 0.8, lens 3.1 up, pitch -0.72, fov 66, tight true)
       corner, 1.5 m, 2.1 tall: both whole (arm 0.3, lens 2.6 up, pitch -0.82, fov 69, tight true)
       corner, 1.5 m, 2.5 tall: both whole (arm 0.3, lens 2.3 up, pitch -0.61, fov 88, tight true)
       corner, 3.0 m, 2.1 tall: both whole (arm 0.3, lens 2.8 up, pitch -0.83, fov 71, tight true)
       corner, 3.0 m, 2.5 tall: both whole (arm 0.3, lens 2.3 up, pitch -0.63, fov 85, tight true)
  [PASS] TF1 :: a host with its own view: 0 of 24 not whole: 
  [FAIL] TFS a host with its own view :: tick 268 to 273; his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles; he at (2.5, 0.0, 3.6), the foe 1.5 m off, arm 1.00, tight true, fade 0.00
  [FAIL] LEASH tick 737 piv 2.97 -> 1.43 h_cur 2.95 | off (0.0, 0.0, 0.0) frac 0.1855/0.1914 meets 0  | off (0.001, 0.0, 0.0) frac 0.1855/0.1914 meets 0  | off (0.0, 0.0, 0.001) frac 0.1738/0.1797 meets 0  | off (0.0, 0.01, 0.0) frac 0.1855/0.1914 meets 0  | off (0.03, 0.0, 0.03) frac 0.0625/0.0684 meets 1 @StaticBody3D@5(0.0, 0.0, 0.0) | at the start 0 ; profile locked, head_hid true
  [FAIL] TFS a host with its own view :: tick 737 to 749; head,his crest,he is not in it soles,his crest,he is not in it soles,his crest,he is not in it soles,his crest,he is not in it soles,his crest,he is not in it soles,his crest,he is not in it soles,his crest,he is not in it soles,head,he is not in it soles,head; he at (-2.1, 0.0, -5.0), the foe 2.8 m off, arm 0.10, tight true, fade 0.40
  [FAIL] LEASH tick 775 piv 2.97 -> 1.00 h_cur 2.95 | off (0.0, 0.0, 0.0) frac 0.0244/0.0273 meets 1 @StaticBody3D@5(0.0, 0.0, 0.0) | off (0.001, 0.0, 0.0) frac 0.0273/0.0303 meets 1 @StaticBody3D@5(0.0, 0.0, 0.0) | off (0.0, 0.0, 0.001) frac 0.0244/0.0273 meets 1 @StaticBody3D@5(0.0, 0.0, 0.0) | off (0.0, 0.01, 0.0) frac 0.0244/0.0273 meets 1 @StaticBody3D@5(0.0, 0.0, 0.0) | off (0.03, 0.0, 0.03) frac 0.0596/0.0625 meets 1 @StaticBody3D@5(0.0, 0.0, 0.0) | at the start 0 ; profile locked, head_hid true
  [FAIL] TFS a host with its own view :: tick 775 to 784; soles,head,his crest,he is not in it soles,head,his crest,he is not in it soles,head,his crest,he is not in it soles,head,his crest,he is not in it soles,head,his crest,he is not in it soles,head,he is not in it soles,he is not in it he is not in it he is not ; he at (-1.6, 0.0, -5.0), the foe 2.9 m off, arm 0.43, tight true, fade 0.40
  [FAIL] TFS a host with its own view :: tick 957 to 962; soles soles soles soles soles soles; he at (1.6, 0.0, -2.9), the foe 1.5 m off, arm 0.36, tight true, fade 0.00
  [FAIL] TFS a host with its own view :: tick 1416 to 1423; soles soles soles soles soles soles soles soles; he at (-1.9, 0.0, 5.0), the foe 2.8 m off, arm 0.30, tight true, fade 0.00
  [FAIL] TF2 :: a host with its own view: 43 of 1238 ticks, at most 0.22 s on end ({ "he is not in it": (0.0, 0.55) })
  [PASS] TF3 :: a host with its own view: at most 13 % ceiling (lens 0.69, 3.11 up, 5.26 from the wall before it, pitch -0.36, fov 61, he at (-2.4, 0.0, -3.2), the foe at (-2.9, 0.0, -1.8))
       middle, 1.5 m, 2.1 tall: both whole (arm 3.8, lens 2.8 up, pitch -0.31, fov 52, tight false)
       middle, 1.5 m, 2.5 tall: { "soles": (-0.25, -1.03) } (arm 1.3, lens 3.2 up, pitch -0.63, fov 61, tight true)
       middle, 3.0 m, 2.1 tall: both whole (arm 3.7, lens 2.9 up, pitch -0.31, fov 52, tight false)
       middle, 3.0 m, 2.5 tall: { "soles": (-0.22, -1.04) } (arm 0.9, lens 3.2 up, pitch -0.69, fov 61, tight true)
       across, 1.5 m, 2.1 tall: both whole (arm 2.4, lens 2.7 up, pitch -0.34, fov 61, tight true)
       across, 1.5 m, 2.5 tall: { "soles": (-0.24, -1.02) } (arm 1.2, lens 3.2 up, pitch -0.63, fov 61, tight true)
       across, 3.0 m, 2.1 tall: both whole (arm 2.4, lens 2.7 up, pitch -0.36, fov 61, tight true)
       across, 3.0 m, 2.5 tall: { "soles": (-0.22, -1.03) } (arm 1.0, lens 3.2 up, pitch -0.68, fov 61, tight true)
       along the side wall, 1.5 m, 2.1 tall: both whole (arm 4.2, lens 2.9 up, pitch -0.30, fov 52, tight false)
       along the side wall, 1.5 m, 2.5 tall: { "soles": (-0.23, -1.02) } (arm 1.1, lens 3.2 up, pitch -0.65, fov 61, tight true)
       along the side wall, 3.0 m, 2.1 tall: both whole (arm 4.1, lens 2.9 up, pitch -0.31, fov 52, tight false)
       along the side wall, 3.0 m, 2.5 tall: { "soles": (-0.2, -1.04) } (arm 0.8, lens 3.1 up, pitch -0.71, fov 61, tight true)
       back to the end wall, 1.5 m, 2.1 tall: { "soles": (-0.33, -1.47) } (arm 1.7, lens 2.6 up, pitch -0.30, fov 61, tight true)
       back to the end wall, 1.5 m, 2.5 tall: { "soles": (-0.24, -1.05) } (arm 1.1, lens 3.1 up, pitch -0.66, fov 61, tight true)
       back to the end wall, 3.0 m, 2.1 tall: { "soles": (-0.26, -1.09) } (arm 2.1, lens 2.9 up, pitch -0.39, fov 61, tight true)
       back to the end wall, 3.0 m, 2.5 tall: both whole (arm 1.0, lens 3.2 up, pitch -0.70, fov 61, tight true)
       back to the side wall, 1.5 m, 2.1 tall: { "soles": (0.34, -1.45) } (arm 1.7, lens 2.6 up, pitch -0.32, fov 61, tight true)
       back to the side wall, 1.5 m, 2.5 tall: { "soles": (0.23, -1.06) } (arm 0.8, lens 3.1 up, pitch -0.70, fov 61, tight true)
       back to the side wall, 3.0 m, 2.1 tall: both whole (arm 3.1, lens 2.8 up, pitch -0.34, fov 61, tight true)
       back to the side wall, 3.0 m, 2.5 tall: { "his crest": (-0.64, 1.07) } (arm 0.7, lens 3.1 up, pitch -0.76, fov 62, tight true)
       corner, 1.5 m, 2.1 tall: { "soles": (0.29, -1.84) } (arm 0.3, lens 2.6 up, pitch -0.56, fov 61, tight true)
       corner, 1.5 m, 2.5 tall: { "soles": (0.19, -1.1), "his crest": (-0.6, 1.16) } (arm 0.3, lens 2.3 up, pitch -0.62, fov 77, tight true)
       corner, 3.0 m, 2.1 tall: { "soles": (0.26, -1.77), "head": (0.48, -1.17) } (arm 0.3, lens 2.9 up, pitch -0.58, fov 64, tight true)
       corner, 3.0 m, 2.5 tall: { "soles": (0.19, -1.1), "his crest": (-0.86, 1.16) } (arm 0.3, lens 2.3 up, pitch -0.64, fov 75, tight true)
  [PASS] TF4 :: planted: 16 of 24 not whole
TALL FOE IN HALL: 7 checks, 2 failed
```

