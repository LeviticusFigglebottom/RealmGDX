# Result 1225_012531_switch-mesh_gt3 (final, 01:35 UTC, by GT3)
- branch: claude/pc-country-on @ f3bd0f7e9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**1 and 2: not rounding; another surface, but only along Belorgard's outer edge.** The 28 tiles at the rim of the 8 x 8 differ, the 36 inside are the same to the byte. No point further in than 4.0 m from the outer line (x or z = +-256 m) differs.

How much, counted by a small script of mine (every point that is in one file only, against the nearest point of the other file; the "63.75" in two of the TM lines is only another order of the points, no height): 2,079 points in all; 1,098 are off by less than 2 cm, 469 by less than 7 cm, 164 by less than 15 cm. **348 lie further, up to 1.5 m, all but a few in the five tiles whose number of points is another:** (2, 0) at (-80, 18, -256), (7, 3) at (256, 7, -19), (0, 4) at (-256, 21, 57), (0, 7) at (-256, 18, 234), (1, 7) at (-156, -1, 256). There the country's form has faces the shipped one has not: a step or side at the border is drawn in one and missing in the other.

**So a journey of the country with the shipped file has an edge that does not quite meet the neighbour's ground: a hair's line for most of the border, a small open or doubled face at those five places.** By the numbers only, not looked at in a picture, and the drawn mesh only, not what he walks on.

The shipped file is that of the country switched off, to the byte (1225_011609, A3).

3: GT6 has it, 0 of 64 tiles differ, and its bake has the hash of mine (03ac8a3057a47750), made on another box; so I stopped mine half way. The row below says pass for 1 and 2.

Shipped (a) against bakeA (b), word for word:
```
TM read a=true b=true
TM tile 0 (0, 0): vertex 21 of 14868 numbers differ, most 0.010417938 at vertex (-256.0, 37.65799, -250.0); normal 344 of 14868 numbers differ, most 0.010396019 at vertex (-256.0, 37.65799, -250.0); index differs (7434/7434); RIM points 131/131, in one file only 22
TM tile 1 (1, 0): relief 15.750000/15.777778; vertex 11807 of 16440 numbers differ, most 63.750000000 at vertex (-192.0, 30.75, -256.0); normal 16346 of 16440 numbers differ, most 0.335963652 at vertex (-151.5, 24.37088, -247.75); color 8064 of 21920 numbers differ, most 0.179334037 at vertex (-154.75, 23.51899, -242.75); uv 2736 of 10960 numbers differ, most 60.000000000 at vertex (-160.5, 24.72081, -242.25); index differs (8220/8220); RIM points 136/136, in one file only 34
TM tile 2 (2, 0): relief 15.692709/15.684029; vertex COUNT 62112/62688; normal COUNT 62112/62688; color COUNT 82816/83584; uv COUNT 41408/41792; index differs (31056/31344); RIM points 180/234, in one file only 102
TM tile 3 (3, 0): relief 10.331489/10.434028; vertex 10216 of 15036 numbers differ, most 63.750000000 at vertex (-20.0, 20.5, -256.0); normal 14503 of 15036 numbers differ, most 0.553351030 at vertex (-34.25, 15.27604, -192.0); color 6240 of 20048 numbers differ, most 0.186948370 at vertex (-14.0, 17.57924, -192.25); uv 2104 of 10024 numbers differ, most 37.000000000 at vertex (-15.0, 17.05704, -192.5); index differs (7518/7518); RIM points 149/149, in one file only 22
TM tile 4 (4, 0): vertex 35 of 43044 numbers differ, most 0.022569656 at vertex (36.0, 23.17535, -256.0); normal 390 of 43044 numbers differ, most 0.017307725 at vertex (46.0, 23.93576, -256.0); RIM points 169/169, in one file only 26
TM tile 5 (5, 0): vertex 43 of 15084 numbers differ, most 0.015625000 at vertex (116.0, 26.21354, -256.0); normal 589 of 15084 numbers differ, most 0.025569707 at vertex (116.0, 26.21354, -256.0); RIM points 135/135, in one file only 40
TM tile 6 (6, 0): relief 10.090279/10.086805; vertex 27 of 15540 numbers differ, most 0.046875000 at vertex (154.0, 26.02431, -256.0); normal 328 of 15540 numbers differ, most 0.021215104 at vertex (168.0, 26.11111, -256.0); RIM points 143/143, in one file only 22
TM tile 7 (7, 0): relief 9.291668/9.270834; vertex 47 of 13884 numbers differ, most 0.125000000 at vertex (256.0, 26.5, -222.0); normal 673 of 13884 numbers differ, most 0.062298647 at vertex (256.0, 26.5, -220.0); RIM points 136/136, in one file only 48
TM tile 8 (0, 1): vertex 13 of 15528 numbers differ, most 0.020832062 at vertex (-256.0, 22.61458, -136.0); normal 234 of 15528 numbers differ, most 0.005997900 at vertex (-256.0, 30.35069, -170.0); RIM points 132/132, in one file only 10
TM tile 15 (7, 1): relief 16.711805/16.725695; vertex 12 of 14004 numbers differ, most 0.017362595 at vertex (256.0, 25.96528, -188.0); normal 282 of 14004 numbers differ, most 0.018450014 at vertex (256.0, 25.65625, -186.0); RIM points 136/136, in one file only 14
TM tile 16 (0, 2): relief 13.899305/13.909723; vertex 48 of 13692 numbers differ, most 0.125000000 at vertex (-256.0, 17.5, -66.0); normal 456 of 13692 numbers differ, most 0.062127829 at vertex (-256.0, 17.5, -64.0); RIM points 133/133, in one file only 44
TM tile 23 (7, 2): relief 9.666667/9.663195; vertex 73 of 21156 numbers differ, most 0.020833015 at vertex (256.0, 13.625, -112.0); normal 698 of 21156 numbers differ, most 0.023817634 at vertex (256.0, 13.46701, -72.0); RIM points 148/148, in one file only 42
TM tile 24 (0, 3): vertex 49 of 16392 numbers differ, most 0.125000000 at vertex (-256.0, 17.5, -64.0); normal 528 of 16392 numbers differ, most 0.062127829 at vertex (-256.0, 17.5, -64.0); index differs (8196/8196); RIM points 137/137, in one file only 44
TM tile 31 (7, 3): vertex COUNT 65808/66456; normal COUNT 65808/66456; color COUNT 87744/88608; uv COUNT 43872/44304; index differs (32904/33228); RIM points 169/200, in one file only 77
TM tile 32 (0, 4): vertex COUNT 139728/140904; normal COUNT 139728/140904; color COUNT 186304/187872; uv COUNT 93152/93936; index differs (69864/70452); RIM points 195/226, in one file only 101
TM tile 39 (7, 4): vertex 17 of 17652 numbers differ, most 0.013889313 at vertex (256.0, 15.06597, 34.0); normal 225 of 17652 numbers differ, most 0.017766882 at vertex (256.0, 15.22396, 36.0); index differs (8826/8826); RIM points 132/132, in one file only 18
TM tile 40 (0, 5): relief 14.392361/14.299913; vertex 44 of 14280 numbers differ, most 0.128471375 at vertex (-256.0, 21.0, 64.0); normal 468 of 14280 numbers differ, most 0.110174544 at vertex (-256.0, 21.0, 64.0); index differs (7140/7140); RIM points 141/141, in one file only 46
TM tile 47 (7, 5): vertex 18 of 18660 numbers differ, most 0.006944656 at vertex (256.0, 16.3559, 106.0); normal 250 of 18660 numbers differ, most 0.016450544 at vertex (256.0, 15.37153, 70.0); RIM points 137/137, in one file only 18
TM tile 48 (0, 6): vertex 37 of 16188 numbers differ, most 0.020833969 at vertex (-256.0, 18.9375, 178.0); normal 467 of 16188 numbers differ, most 0.016904803 at vertex (-256.0, 17.23785, 164.0); RIM points 137/137, in one file only 34
TM tile 55 (7, 6): vertex 36 of 14076 numbers differ, most 0.062500000 at vertex (256.0, 17.93229, 138.0); normal 375 of 14076 numbers differ, most 0.034823745 at vertex (256.0, 17.93229, 138.0); RIM points 137/137, in one file only 30
TM tile 56 (0, 7): vertex COUNT 15504/15516; normal COUNT 15504/15516; color COUNT 20672/20688; uv COUNT 10336/10344; index differs (7752/7758); RIM points 142/143, in one file only 87
TM tile 57 (1, 7): vertex COUNT 50916/51024; normal COUNT 50916/51024; color COUNT 67888/68032; uv COUNT 33944/34016; index differs (25458/25512); RIM points 220/233, in one file only 53
TM tile 58 (2, 7): vertex 26 of 31572 numbers differ, most 0.029513359 at vertex (-84.0, 8.899305, 256.0); normal 307 of 31572 numbers differ, most 0.045410508 at vertex (-84.0, 8.899305, 256.0); index differs (15786/15786); RIM points 279/279, in one file only 16
TM tile 59 (3, 7): vertex 25 of 37980 numbers differ, most 0.024306297 at vertex (-22.0, 8.154514, 256.0); normal 396 of 37980 numbers differ, most 0.033344637 at vertex (-32.0, 8.21007, 256.0); RIM points 167/167, in one file only 26
TM tile 60 (4, 7): vertex 87 of 20124 numbers differ, most 0.006944656 at vertex (8.0, 9.965278, 256.0); normal 599 of 20124 numbers differ, most 0.013869932 at vertex (8.0, 9.965278, 256.0); RIM points 154/154, in one file only 48
TM tile 61 (5, 7): relief 11.074653/11.053820; vertex 64 of 18312 numbers differ, most 0.053818703 at vertex (108.0, 11.95833, 256.0); normal 719 of 18312 numbers differ, most 0.031414088 at vertex (108.0, 11.95833, 256.0); RIM points 143/143, in one file only 50
TM tile 62 (6, 7): vertex 26 of 15528 numbers differ, most 0.006944656 at vertex (152.0, 14.32812, 256.0); normal 322 of 15528 numbers differ, most 0.025993410 at vertex (154.0, 14.49479, 256.0); RIM points 147/147, in one file only 26
TM tile 63 (7, 7): relief 11.100694/11.092013; vertex 80 of 15660 numbers differ, most 0.057292938 at vertex (256.0, 19.46528, 242.0); normal 767 of 15660 numbers differ, most 0.033494003 at vertex (256.0, 19.46528, 242.0); index differs (7830/7830); RIM points 133/133, in one file only 54
TM 28 of 64 tiles differ
```

1 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| mesh_1_2_3.f3bd0f7e | PASS | 378 | 3.8 | 3 |
