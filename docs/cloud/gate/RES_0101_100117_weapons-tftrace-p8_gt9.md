# Result 0101_100117_weapons-tftrace-p8_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-weapons-tftrace @ a9824b1a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 10:06 UTC: test_tall_foe_in_hall.** What is not named here is free.

**The trace is whole below ("lines asked for"); the first block stops at 40 lines.** TF2 stands at 30 and 43 of 1238 ticks, the same as on 2ab072c6 and 79dc6829.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_tall_foe_in_hall | a9824b1a | **FAIL** rc=2 | 36 | 3.7 | 0 |

**test_tall_foe_in_hall** @ a9824b1a (rc=2, 36 s)
```
  [FAIL] TFS a host without one :: tick 268 to 275; his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles,his crest; he at (2.5, 0.0, 3.6), the foe 1.5 m off, arm 0.45, tight true, fade 0.00
  [FAIL] TFS a host without one :: tick 737 to 746; head,his crest,he is not in it soles,his crest,he is not in it soles,his crest,he is not in it his crest,he is not in it his crest,he is not in it soles,he is not in it soles,he is not in it he is not in it soles,he is not in it soles,he is not in it; he at (-2.2, 0.0, -5.0), the foe 2.8 m off, arm 0.02, tight true, fade 0.40
  [FAIL] TFS a host without one :: tick 775 to 779; head,his crest head,his crest his crest his crest his crest; he at (-1.7, 0.0, -5.0), the foe 2.9 m off, arm 0.30, tight true, fade 0.00
  [FAIL] TFS a host without one :: tick 1024 to 1030; soles soles soles soles soles soles soles; he at (2.4, 0.0, -1.5), the foe 2.2 m off, arm 0.56, tight true, fade 0.00
  [FAIL] TF2 :: a host without one: 30 of 1238 ticks, at most 0.17 s on end ({ "soles": (0.12, -1.07), "he is not in it": (0.0, 0.55) })
  [FAIL] TK 268 he 2.54/3.74 foe 2.90/2.39 lens 1.63/3.12/3.18 yaw 944 pitch -0.75 arm 1.15 raw 1.15 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.94 own 0.0 fade 0.0 fov 61 headat 1.03 locked his soles,his crest
  [FAIL] TK 270 he 2.52/3.71 foe 2.90/2.34 lens 2.00/3.07/2.99 yaw 952 pitch -0.79 arm 0.85 raw 0.85 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.94 own 0.0 fade 0.0 fov 61 headat 0.85 locked his soles,his crest
  [FAIL] TK 272 he 2.51/3.68 foe 2.90/2.29 lens 1.97/3.08/2.72 yaw 959 pitch -0.82 arm 0.94 raw 1.56 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.94 own 0.0 fade 0.0 fov 61 headat 0.86 locked his soles,his crest
  [FAIL] TK 274 he 2.49/3.65 foe 2.90/2.23 lens 1.91/3.09/2.58 yaw 963 pitch -0.82 arm 1.00 raw 1.39 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.95 own 0.0 fade 0.0 fov 61 headat 0.88 locked 
  [FAIL] TFS a host with its own view :: tick 268 to 273; his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles; he at (2.5, 0.0, 3.6), the foe 1.5 m off, arm 1.00, tight true, fade 0.00
  [FAIL] TK 730 he -2.34/-4.92 foe -0.04/-3.49 lens -1.74/3.07/-5.69 yaw 1285 pitch -0.79 arm 0.47 raw 0.62 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.97 own 0.0 fade 0.0 fov 67 headat 0.41 locked 
  [FAIL] TK 732 he -2.32/-4.92 foe 0.02/-3.54 lens -1.70/3.05/-5.63 yaw 1286 pitch -0.79 arm 0.36 raw 0.43 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.97 own 0.0 fade 0.0 fov 68 headat 0.35 locked 
  [FAIL] TK 734 he -2.30/-4.93 foe 0.08/-3.58 lens -1.71/3.05/-5.66 yaw 1288 pitch -0.79 arm 0.38 raw 0.53 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.97 own 0.0 fade 0.0 fov 68 headat 0.35 locked 
  [FAIL] TK 736 he -2.28/-4.94 foe 0.15/-3.63 lens -1.71/3.06/-5.70 yaw 1288 pitch -0.79 arm 0.40 raw 0.56 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.97 own 0.0 fade 0.0 fov 68 headat 0.36 locked 
  [FAIL] TK 738 he -2.26/-4.95 foe 0.21/-3.68 lens -1.89/1.67/-5.38 yaw 1290 pitch -0.64 arm 0.20 raw 0.30 goal 3.20 sh -0.90 sf 0.67 ls -1 ltd 3.20 piv 1.64 own 0.2 fade 0.3 fov 73 headat 0.20 locked soles,his crest,he is not in it
  [FAIL] TK 740 he -2.24/-4.95 foe 0.26/-3.73 lens -2.39/1.93/-5.12 yaw 1291 pitch -0.53 arm 0.25 raw 0.93 goal 3.20 sh -0.90 sf 0.00 ls -1 ltd 3.20 piv 1.99 own 0.3 fade 1.0 fov 76 headat 0.20 locked soles,his crest,he is not in it
  [FAIL] TK 742 he -2.22/-4.96 foe 0.32/-3.78 lens -2.39/1.96/-5.10 yaw 1292 pitch -0.43 arm 0.29 raw 0.30 goal 3.20 sh -0.90 sf 0.00 ls -1 ltd 3.20 piv 2.24 own 0.5 fade 1.0 fov 75 headat 0.21 locked soles,his crest,he is not in it
  [FAIL] TK 744 he -2.20/-4.97 foe 0.38/-3.83 lens -2.31/1.87/-5.05 yaw 1293 pitch -0.35 arm 0.20 raw 0.30 goal 3.20 sh -0.90 sf 0.17 ls -1 ltd 3.20 piv 2.32 own 0.6 fade 1.0 fov 70 headat 0.20 locked soles,head,he is not in it
  [FAIL] TK 746 he -2.18/-4.97 foe 0.44/-3.89 lens -2.26/1.68/-5.02 yaw 1294 pitch -0.24 arm 0.02 raw 0.30 goal 3.20 sh -0.90 sf 0.50 ls -1 ltd 3.20 piv 2.49 own 0.8 fade 1.0 fov 66 headat 0.01 locked soles,he is not in it
  [FAIL] TK 748 he -2.15/-4.98 foe 0.49/-3.94 lens -1.60/2.77/-5.45 yaw 1296 pitch -0.73 arm 0.05 raw 0.30 goal 3.20 sh -0.90 sf 0.83 ls -1 ltd 3.20 piv 2.62 own 0.0 fade 0.7 fov 84 headat 0.02 locked he is not in it
  [FAIL] TK 750 he -2.13/-4.98 foe 0.54/-3.99 lens -1.49/2.85/-5.59 yaw 1296 pitch -0.74 arm 0.10 raw 0.56 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.71 own 0.0 fade 0.4 fov 81 headat 0.03 locked 
  [FAIL] TFS a host with its own view :: tick 737 to 749; head,his crest,he is not in it soles,his crest,he is not in it soles,his crest,he is not in it soles,his crest,he is not in it soles,his crest,he is not in it soles,his crest,he is not in it soles,his crest,he is not in it soles,head,he is not in it soles,head; he at (-2.1, 0.0, -5.0), the foe 2.8 m off, arm 0.10, tight true, fade 0.40
  [FAIL] TK 752 he -2.10/-4.98 foe 0.59/-4.05 lens -1.50/2.91/-5.63 yaw 1298 pitch -0.75 arm 0.13 raw 0.30 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.78 own 0.0 fade 0.1 fov 77 headat 0.04 locked 
  [FAIL] TK 754 he -2.08/-4.99 foe 0.65/-4.10 lens -1.53/2.95/-5.68 yaw 1301 pitch -0.76 arm 0.15 raw 0.30 goal 3.20 sh -0.90 sf 1.00 ls 1 ltd 3.20 piv 2.83 own 0.0 fade 0.0 fov 75 headat 0.05 locked 
  [FAIL] TK 756 he -2.06/-4.99 foe 0.69/-4.16 lens -1.67/2.99/-5.65 yaw 1305 pitch -0.78 arm 0.18 raw 0.32 goal 3.20 sh -0.77 sf 1.00 ls 1 ltd 3.20 piv 2.86 own 0.0 fade 0.0 fov 73 headat 0.07 locked 
  [FAIL] TK 758 he -2.03/-4.99 foe 0.74/-4.21 lens -1.80/3.01/-5.60 yaw 1310 pitch -0.80 arm 0.20 raw 0.36 goal 3.20 sh -0.63 sf 1.00 ls 1 ltd 3.20 piv 2.89 own 0.0 fade 0.0 fov 73 headat 0.09 locked 
  [FAIL] TK 760 he -2.00/-5.00 foe 0.79/-4.27 lens -1.92/3.02/-5.52 yaw 1314 pitch -0.81 arm 0.21 raw 0.30 goal 3.20 sh -0.50 sf 1.00 ls 1 ltd 3.20 piv 2.91 own 0.0 fade 0.0 fov 73 headat 0.11 locked 
  [FAIL] TK 762 he -1.98/-5.00 foe 0.83/-4.33 lens -2.02/3.03/-5.42 yaw 1319 pitch -0.82 arm 0.23 raw 0.41 goal 3.20 sh -0.37 sf 1.00 ls 1 ltd 3.20 piv 2.93 own 0.0 fade 0.0 fov 74 headat 0.12 locked 
  [FAIL] TK 764 he -1.95/-5.00 foe 0.88/-4.38 lens -2.12/3.05/-5.32 yaw 1324 pitch -0.82 arm 0.27 raw 0.56 goal 3.20 sh -0.23 sf 1.00 ls 1 ltd 3.20 piv 2.94 own 0.0 fade 0.0 fov 76 headat 0.14 locked 
  [FAIL] TK 766 he -1.92/-5.00 foe 0.92/-4.44 lens -2.21/3.06/-5.21 yaw 1328 pitch -0.82 arm 0.31 raw 0.68 goal 3.20 sh -0.10 sf 1.00 ls 1 ltd 3.20 piv 2.95 own 0.0 fade 0.0 fov 77 headat 0.17 locked 
  [FAIL] TK 768 he -1.90/-5.00 foe 0.96/-4.50 lens -2.29/3.07/-5.07 yaw 1333 pitch -0.82 arm 0.37 raw 0.76 goal 3.20 sh 0.03 sf 1.00 ls 1 ltd 3.20 piv 2.95 own 0.0 fade 0.0 fov 77 headat 0.19 locked 
  [FAIL] TK 770 he -1.87/-5.00 foe 1.00/-4.56 lens -2.35/3.08/-4.93 yaw 1337 pitch -0.82 arm 0.42 raw 0.82 goal 3.20 sh 0.17 sf 1.00 ls 1 ltd 3.20 piv 2.96 own 0.0 fade 0.0 fov 78 headat 0.22 locked 
  [FAIL] TK 772 he -1.84/-5.00 foe 1.03/-4.61 lens -2.39/3.09/-4.78 yaw 1340 pitch -0.82 arm 0.48 raw 0.86 goal 3.20 sh 0.30 sf 1.00 ls 1 ltd 3.20 piv 2.96 own 0.0 fade 0.0 fov 77 headat 0.26 locked 
  [FAIL] TK 774 he -1.81/-5.00 foe 1.07/-4.67 lens -2.41/3.10/-4.62 yaw 1344 pitch -0.82 arm 0.53 raw 0.90 goal 3.20 sh 0.43 sf 1.00 ls 1 ltd 3.20 piv 2.97 own 0.0 fade 0.0 fov 76 headat 0.29 locked 
  [FAIL] TK 776 he -1.78/-5.00 foe 1.10/-4.72 lens -1.82/1.31/-5.00 yaw 1346 pitch -0.66 arm 0.02 raw 0.30 goal 3.20 sh 0.57 sf 0.00 ls 1 ltd 3.20 piv 1.27 own 0.2 fade 1.0 fov 79 headat 0.00 locked soles,head,his crest,he is not in it
  [FAIL] TK 778 he -1.75/-4.99 foe 1.13/-4.78 lens -1.86/1.70/-4.75 yaw 1348 pitch -0.54 arm 0.05 raw 0.30 goal 3.20 sh 0.68 sf 0.45 ls 1 ltd 3.20 piv 1.71 own 0.3 fade 1.0 fov 79 headat 0.01 locked soles,head,his crest,he is not in it
  [FAIL] TK 780 he -1.73/-4.99 foe 1.16/-4.84 lens -1.90/1.84/-4.61 yaw 1350 pitch -0.44 arm 0.16 raw 1.49 goal 3.20 sh 0.75 sf 0.86 ls 1 ltd 3.20 piv 2.04 own 0.5 fade 1.0 fov 76 headat 0.03 locked soles,head,he is not in it
  [FAIL] TK 782 he -1.70/-4.99 foe 1.19/-4.89 lens -1.99/2.36/-4.19 yaw 1351 pitch -0.69 arm 0.28 raw 1.09 goal 3.20 sh 0.80 sf 1.00 ls 1 ltd 3.20 piv 2.28 own 0.0 fade 0.8 fov 89 headat 0.06 locked he is not in it
  [FAIL] TK 784 he -1.67/-4.99 foe 1.22/-4.94 lens -2.04/2.56/-4.14 yaw 1353 pitch -0.67 arm 0.38 raw 1.06 goal 3.20 sh 0.83 sf 1.00 ls 1 ltd 3.20 piv 2.46 own 0.0 fade 0.5 fov 86 headat 0.10 locked he is not in it
  [FAIL] TFS a host with its own view :: tick 775 to 784; soles,head,his crest,he is not in it soles,head,his crest,he is not in it soles,head,his crest,he is not in it soles,head,his crest,he is not in it soles,head,his crest,he is not in it soles,head,he is not in it soles,he is not in it he is not in it he is not ; he at (-1.6, 0.0, -5.0), the foe 2.9 m off, arm 0.43, tight true, fade 0.40
```

test_tall_foe_in_hall @ a9824b1a, lines asked for:
```
  [FAIL] TFS a host without one :: tick 268 to 275; his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles,his crest; he at (2.5, 0.0, 3.6), the foe 1.5 m off, arm 0.45, tight true, fade 0.00
  [FAIL] TFS a host without one :: tick 737 to 746; head,his crest,he is not in it soles,his crest,he is not in it soles,his crest,he is not in it his crest,he is not in it his crest,he is not in it soles,he is not in it soles,he is not in it he is not in it soles,he is not in it soles,he is not in it; he at (-2.2, 0.0, -5.0), the foe 2.8 m off, arm 0.02, tight true, fade 0.40
  [FAIL] TFS a host without one :: tick 775 to 779; head,his crest head,his crest his crest his crest his crest; he at (-1.7, 0.0, -5.0), the foe 2.9 m off, arm 0.30, tight true, fade 0.00
  [FAIL] TFS a host without one :: tick 1024 to 1030; soles soles soles soles soles soles soles; he at (2.4, 0.0, -1.5), the foe 2.2 m off, arm 0.56, tight true, fade 0.00
  [FAIL] TK 268 he 2.54/3.74 foe 2.90/2.39 lens 1.63/3.12/3.18 yaw 944 pitch -0.75 arm 1.15 raw 1.15 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.94 own 0.0 fade 0.0 fov 61 headat 1.03 locked his soles,his crest
  [FAIL] TK 270 he 2.52/3.71 foe 2.90/2.34 lens 2.00/3.07/2.99 yaw 952 pitch -0.79 arm 0.85 raw 0.85 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.94 own 0.0 fade 0.0 fov 61 headat 0.85 locked his soles,his crest
  [FAIL] TK 272 he 2.51/3.68 foe 2.90/2.29 lens 1.97/3.08/2.72 yaw 959 pitch -0.82 arm 0.94 raw 1.56 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.94 own 0.0 fade 0.0 fov 61 headat 0.86 locked his soles,his crest
  [FAIL] TK 274 he 2.49/3.65 foe 2.90/2.23 lens 1.91/3.09/2.58 yaw 963 pitch -0.82 arm 1.00 raw 1.39 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.95 own 0.0 fade 0.0 fov 61 headat 0.88 locked 
  [FAIL] TFS a host with its own view :: tick 268 to 273; his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles; he at (2.5, 0.0, 3.6), the foe 1.5 m off, arm 1.00, tight true, fade 0.00
  [FAIL] TK 730 he -2.34/-4.92 foe -0.04/-3.49 lens -1.74/3.07/-5.69 yaw 1285 pitch -0.79 arm 0.47 raw 0.62 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.97 own 0.0 fade 0.0 fov 67 headat 0.41 locked 
  [FAIL] TK 732 he -2.32/-4.92 foe 0.02/-3.54 lens -1.70/3.05/-5.63 yaw 1286 pitch -0.79 arm 0.36 raw 0.43 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.97 own 0.0 fade 0.0 fov 68 headat 0.35 locked 
  [FAIL] TK 734 he -2.30/-4.93 foe 0.08/-3.58 lens -1.71/3.05/-5.66 yaw 1288 pitch -0.79 arm 0.38 raw 0.53 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.97 own 0.0 fade 0.0 fov 68 headat 0.35 locked 
  [FAIL] TK 736 he -2.28/-4.94 foe 0.15/-3.63 lens -1.71/3.06/-5.70 yaw 1288 pitch -0.79 arm 0.40 raw 0.56 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.97 own 0.0 fade 0.0 fov 68 headat 0.36 locked 
  [FAIL] TK 738 he -2.26/-4.95 foe 0.21/-3.68 lens -1.89/1.67/-5.38 yaw 1290 pitch -0.64 arm 0.20 raw 0.30 goal 3.20 sh -0.90 sf 0.67 ls -1 ltd 3.20 piv 1.64 own 0.2 fade 0.3 fov 73 headat 0.20 locked soles,his crest,he is not in it
  [FAIL] TK 740 he -2.24/-4.95 foe 0.26/-3.73 lens -2.39/1.93/-5.12 yaw 1291 pitch -0.53 arm 0.25 raw 0.93 goal 3.20 sh -0.90 sf 0.00 ls -1 ltd 3.20 piv 1.99 own 0.3 fade 1.0 fov 76 headat 0.20 locked soles,his crest,he is not in it
  [FAIL] TK 742 he -2.22/-4.96 foe 0.32/-3.78 lens -2.39/1.96/-5.10 yaw 1292 pitch -0.43 arm 0.29 raw 0.30 goal 3.20 sh -0.90 sf 0.00 ls -1 ltd 3.20 piv 2.24 own 0.5 fade 1.0 fov 75 headat 0.21 locked soles,his crest,he is not in it
  [FAIL] TK 744 he -2.20/-4.97 foe 0.38/-3.83 lens -2.31/1.87/-5.05 yaw 1293 pitch -0.35 arm 0.20 raw 0.30 goal 3.20 sh -0.90 sf 0.17 ls -1 ltd 3.20 piv 2.32 own 0.6 fade 1.0 fov 70 headat 0.20 locked soles,head,he is not in it
  [FAIL] TK 746 he -2.18/-4.97 foe 0.44/-3.89 lens -2.26/1.68/-5.02 yaw 1294 pitch -0.24 arm 0.02 raw 0.30 goal 3.20 sh -0.90 sf 0.50 ls -1 ltd 3.20 piv 2.49 own 0.8 fade 1.0 fov 66 headat 0.01 locked soles,he is not in it
  [FAIL] TK 748 he -2.15/-4.98 foe 0.49/-3.94 lens -1.60/2.77/-5.45 yaw 1296 pitch -0.73 arm 0.05 raw 0.30 goal 3.20 sh -0.90 sf 0.83 ls -1 ltd 3.20 piv 2.62 own 0.0 fade 0.7 fov 84 headat 0.02 locked he is not in it
  [FAIL] TK 750 he -2.13/-4.98 foe 0.54/-3.99 lens -1.49/2.85/-5.59 yaw 1296 pitch -0.74 arm 0.10 raw 0.56 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.71 own 0.0 fade 0.4 fov 81 headat 0.03 locked 
  [FAIL] TFS a host with its own view :: tick 737 to 749; head,his crest,he is not in it soles,his crest,he is not in it soles,his crest,he is not in it soles,his crest,he is not in it soles,his crest,he is not in it soles,his crest,he is not in it soles,his crest,he is not in it soles,head,he is not in it soles,head; he at (-2.1, 0.0, -5.0), the foe 2.8 m off, arm 0.10, tight true, fade 0.40
  [FAIL] TK 752 he -2.10/-4.98 foe 0.59/-4.05 lens -1.50/2.91/-5.63 yaw 1298 pitch -0.75 arm 0.13 raw 0.30 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.78 own 0.0 fade 0.1 fov 77 headat 0.04 locked 
  [FAIL] TK 754 he -2.08/-4.99 foe 0.65/-4.10 lens -1.53/2.95/-5.68 yaw 1301 pitch -0.76 arm 0.15 raw 0.30 goal 3.20 sh -0.90 sf 1.00 ls 1 ltd 3.20 piv 2.83 own 0.0 fade 0.0 fov 75 headat 0.05 locked 
  [FAIL] TK 756 he -2.06/-4.99 foe 0.69/-4.16 lens -1.67/2.99/-5.65 yaw 1305 pitch -0.78 arm 0.18 raw 0.32 goal 3.20 sh -0.77 sf 1.00 ls 1 ltd 3.20 piv 2.86 own 0.0 fade 0.0 fov 73 headat 0.07 locked 
  [FAIL] TK 758 he -2.03/-4.99 foe 0.74/-4.21 lens -1.80/3.01/-5.60 yaw 1310 pitch -0.80 arm 0.20 raw 0.36 goal 3.20 sh -0.63 sf 1.00 ls 1 ltd 3.20 piv 2.89 own 0.0 fade 0.0 fov 73 headat 0.09 locked 
  [FAIL] TK 760 he -2.00/-5.00 foe 0.79/-4.27 lens -1.92/3.02/-5.52 yaw 1314 pitch -0.81 arm 0.21 raw 0.30 goal 3.20 sh -0.50 sf 1.00 ls 1 ltd 3.20 piv 2.91 own 0.0 fade 0.0 fov 73 headat 0.11 locked 
  [FAIL] TK 762 he -1.98/-5.00 foe 0.83/-4.33 lens -2.02/3.03/-5.42 yaw 1319 pitch -0.82 arm 0.23 raw 0.41 goal 3.20 sh -0.37 sf 1.00 ls 1 ltd 3.20 piv 2.93 own 0.0 fade 0.0 fov 74 headat 0.12 locked 
  [FAIL] TK 764 he -1.95/-5.00 foe 0.88/-4.38 lens -2.12/3.05/-5.32 yaw 1324 pitch -0.82 arm 0.27 raw 0.56 goal 3.20 sh -0.23 sf 1.00 ls 1 ltd 3.20 piv 2.94 own 0.0 fade 0.0 fov 76 headat 0.14 locked 
  [FAIL] TK 766 he -1.92/-5.00 foe 0.92/-4.44 lens -2.21/3.06/-5.21 yaw 1328 pitch -0.82 arm 0.31 raw 0.68 goal 3.20 sh -0.10 sf 1.00 ls 1 ltd 3.20 piv 2.95 own 0.0 fade 0.0 fov 77 headat 0.17 locked 
  [FAIL] TK 768 he -1.90/-5.00 foe 0.96/-4.50 lens -2.29/3.07/-5.07 yaw 1333 pitch -0.82 arm 0.37 raw 0.76 goal 3.20 sh 0.03 sf 1.00 ls 1 ltd 3.20 piv 2.95 own 0.0 fade 0.0 fov 77 headat 0.19 locked 
  [FAIL] TK 770 he -1.87/-5.00 foe 1.00/-4.56 lens -2.35/3.08/-4.93 yaw 1337 pitch -0.82 arm 0.42 raw 0.82 goal 3.20 sh 0.17 sf 1.00 ls 1 ltd 3.20 piv 2.96 own 0.0 fade 0.0 fov 78 headat 0.22 locked 
  [FAIL] TK 772 he -1.84/-5.00 foe 1.03/-4.61 lens -2.39/3.09/-4.78 yaw 1340 pitch -0.82 arm 0.48 raw 0.86 goal 3.20 sh 0.30 sf 1.00 ls 1 ltd 3.20 piv 2.96 own 0.0 fade 0.0 fov 77 headat 0.26 locked 
  [FAIL] TK 774 he -1.81/-5.00 foe 1.07/-4.67 lens -2.41/3.10/-4.62 yaw 1344 pitch -0.82 arm 0.53 raw 0.90 goal 3.20 sh 0.43 sf 1.00 ls 1 ltd 3.20 piv 2.97 own 0.0 fade 0.0 fov 76 headat 0.29 locked 
  [FAIL] TK 776 he -1.78/-5.00 foe 1.10/-4.72 lens -1.82/1.31/-5.00 yaw 1346 pitch -0.66 arm 0.02 raw 0.30 goal 3.20 sh 0.57 sf 0.00 ls 1 ltd 3.20 piv 1.27 own 0.2 fade 1.0 fov 79 headat 0.00 locked soles,head,his crest,he is not in it
  [FAIL] TK 778 he -1.75/-4.99 foe 1.13/-4.78 lens -1.86/1.70/-4.75 yaw 1348 pitch -0.54 arm 0.05 raw 0.30 goal 3.20 sh 0.68 sf 0.45 ls 1 ltd 3.20 piv 1.71 own 0.3 fade 1.0 fov 79 headat 0.01 locked soles,head,his crest,he is not in it
  [FAIL] TK 780 he -1.73/-4.99 foe 1.16/-4.84 lens -1.90/1.84/-4.61 yaw 1350 pitch -0.44 arm 0.16 raw 1.49 goal 3.20 sh 0.75 sf 0.86 ls 1 ltd 3.20 piv 2.04 own 0.5 fade 1.0 fov 76 headat 0.03 locked soles,head,he is not in it
  [FAIL] TK 782 he -1.70/-4.99 foe 1.19/-4.89 lens -1.99/2.36/-4.19 yaw 1351 pitch -0.69 arm 0.28 raw 1.09 goal 3.20 sh 0.80 sf 1.00 ls 1 ltd 3.20 piv 2.28 own 0.0 fade 0.8 fov 89 headat 0.06 locked he is not in it
  [FAIL] TK 784 he -1.67/-4.99 foe 1.22/-4.94 lens -2.04/2.56/-4.14 yaw 1353 pitch -0.67 arm 0.38 raw 1.06 goal 3.20 sh 0.83 sf 1.00 ls 1 ltd 3.20 piv 2.46 own 0.0 fade 0.5 fov 86 headat 0.10 locked he is not in it
  [FAIL] TFS a host with its own view :: tick 775 to 784; soles,head,his crest,he is not in it soles,head,his crest,he is not in it soles,head,his crest,he is not in it soles,head,his crest,he is not in it soles,head,his crest,he is not in it soles,head,he is not in it soles,he is not in it he is not in it he is not ; he at (-1.6, 0.0, -5.0), the foe 2.9 m off, arm 0.43, tight true, fade 0.40
  [FAIL] TK 786 he -1.63/-4.98 foe 1.24/-5.00 lens -2.08/2.71/-4.10 yaw 1354 pitch -0.69 arm 0.47 raw 1.05 goal 3.20 sh 0.85 sf 1.00 ls 1 ltd 3.20 piv 2.59 own 0.0 fade 0.2 fov 82 headat 0.15 locked 
  [FAIL] TK 788 he -1.60/-4.98 foe 1.26/-5.05 lens -2.09/2.82/-4.07 yaw 1355 pitch -0.70 arm 0.54 raw 1.04 goal 3.20 sh 0.87 sf 1.00 ls 1 ltd 3.20 piv 2.69 own 0.0 fade 0.0 fov 79 headat 0.20 locked 
  [FAIL] TFS a host with its own view :: tick 957 to 962; soles soles soles soles soles soles; he at (1.6, 0.0, -2.9), the foe 1.5 m off, arm 0.36, tight true, fade 0.00
  [FAIL] TK 1414 he -1.76/5.00 foe 0.94/4.99 lens -2.41/3.00/3.47 yaw 1677 pitch -0.63 arm 1.45 raw 1.45 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.70 own 0.0 fade 0.0 fov 61 headat 1.38 locked 
  [FAIL] TK 1416 he -1.79/5.00 foe 0.93/4.94 lens -2.24/2.96/3.63 yaw 1678 pitch -0.65 arm 1.16 raw 1.16 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.72 own 0.0 fade 0.0 fov 62 headat 1.10 locked soles
  [FAIL] TK 1418 he -1.82/5.00 foe 0.91/4.88 lens -2.04/2.92/3.80 yaw 1680 pitch -0.68 arm 0.86 raw 0.86 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.74 own 0.0 fade 0.0 fov 65 headat 0.81 locked soles
  [FAIL] TK 1420 he -1.84/5.00 foe 0.90/4.83 lens -1.84/2.89/3.95 yaw 1680 pitch -0.71 arm 0.56 raw 0.56 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.77 own 0.0 fade 0.0 fov 69 headat 0.51 locked soles
  [FAIL] TK 1422 he -1.87/5.00 foe 0.88/4.77 lens -1.65/2.87/4.07 yaw 1681 pitch -0.74 arm 0.30 raw 0.30 goal 3.20 sh -0.90 sf 1.00 ls -1 ltd 3.20 piv 2.80 own 0.0 fade 0.0 fov 72 headat 0.26 locked soles
  [FAIL] TFS a host with its own view :: tick 1416 to 1423; soles soles soles soles soles soles soles soles; he at (-1.9, 0.0, 5.0), the foe 2.8 m off, arm 0.30, tight true, fade 0.00
```
