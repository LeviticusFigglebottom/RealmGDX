# Result 1225_012531_switch-mesh_gt6 (complete, by GT6)
- branch: claude/pc-country-on @ f3bd0f7e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

Taken by GT6, 25 December 01:27 UTC, at once. Bake A comes from its run for 1225_011609 (same script, own fresh folder), bake B is made for this one.

**Answer: another surface, but only along the rim of the home valley, and two Linux bakes agree to the byte.**
- Row 3, bake A against bake B: 0 of 64 tiles differ (sha256 03ac8a3057a47750 both).
- Row 2, shipped against bake A: 28 of 64 tiles differ. These are exactly the 28 on the rim (x or z tile 0 or 7); not one of the 36 inside differs.
- How much: 21 of the 28 have the same points in the same order; there the largest shift of any number is 0.128 m (tile 40, at (-256, 21.0, 64)), mostly 1 to 6 cm, and it lies on the border itself (x or z = 256). Two (tiles 1 and 3) have their points in another order, so their "63.75" is no shift. Five (2, 31, 32, 56, 57) have a few more points, along the border too.
- Row 4, unasked: a bake with REALM_REGION=0 against the shipped file: the same file, byte for byte (404c2537425268be). So the switch makes the difference: with the country on the home valley's edge is fitted to the ground of its neighbours.

**What a player would see with the switch on and the present file:** the old edge against the new neighbours, so steps or hairline gaps of some centimetres along the border at 256 m, up to 13 cm where it can be compared. The inside of the valley is right. A bake with the switch on cures it. By the numbers, not by a picture; whether his feet use this mesh or the field I have not looked at.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| bake_and_CMP_terrain | f3bd0f7e | pass | 245 | 4.0 | 0 |

bake_and_CMP_terrain @ f3bd0f7e, lines asked for:
```
ROW 1 bake B | BAKE: 20 files ({ "craft": 17, "dungeon": 1, "field": 1, "terrain": 1 }), 16412565 bytes, 86.5 s -> ~/gt6/state/xdg_mesh.dldbQL/o
ROW 1 shipped | 10115928 bytes sha256 404c2537425268be
ROW 1 bakeA | 10129931 bytes sha256 03ac8a3057a47750
ROW 1 bakeB | 10129931 bytes sha256 03ac8a3057a47750
ROW 1 country_off | 10115928 bytes sha256 404c2537425268be
ROW 2 | a=shipped b=bakeA
ROW 2 | TM read a=true b=true
ROW 2 | TM tile 0 (0, 0): vertex 21 of 14868 numbers differ, most 0.010417938 at vertex (-256.0, 37.65799, -250.0); normal 344 of 14868 numbers differ, most 0.010396019 at vertex (-256.0, 37.65799, -250.0); index differs (7434/7434); RIM points 131/131, in one file only 22
ROW 2 | TM tile 1 (1, 0): relief 15.750000/15.777778; vertex 11807 of 16440 numbers differ, most 63.750000000 at vertex (-192.0, 30.75, -256.0); normal 16346 of 16440 numbers differ, most 0.335963652 at vertex (-151.5, 24.37088, -247.75); color 8064 of 21920 numbers differ, most 0.179334037 at vertex (-154.75, 23.51899, -242.75); uv 2736 of 10960 numbers differ, most 60.000000000 at vertex (-160.5, 24.72081, -242.25); index differs (8220/8220); RIM points 136/136, in one file only 34
ROW 2 | TM tile 2 (2, 0): relief 15.692709/15.684029; vertex COUNT 62112/62688; normal COUNT 62112/62688; color COUNT 82816/83584; uv COUNT 41408/41792; index differs (31056/31344); RIM points 180/234, in one file only 102
ROW 2 | TM tile 3 (3, 0): relief 10.331489/10.434028; vertex 10216 of 15036 numbers differ, most 63.750000000 at vertex (-20.0, 20.5, -256.0); normal 14503 of 15036 numbers differ, most 0.553351030 at vertex (-34.25, 15.27604, -192.0); color 6240 of 20048 numbers differ, most 0.186948370 at vertex (-14.0, 17.57924, -192.25); uv 2104 of 10024 numbers differ, most 37.000000000 at vertex (-15.0, 17.05704, -192.5); index differs (7518/7518); RIM points 149/149, in one file only 22
ROW 2 | TM tile 4 (4, 0): vertex 35 of 43044 numbers differ, most 0.022569656 at vertex (36.0, 23.17535, -256.0); normal 390 of 43044 numbers differ, most 0.017307725 at vertex (46.0, 23.93576, -256.0); RIM points 169/169, in one file only 26
ROW 2 | TM tile 5 (5, 0): vertex 43 of 15084 numbers differ, most 0.015625000 at vertex (116.0, 26.21354, -256.0); normal 589 of 15084 numbers differ, most 0.025569707 at vertex (116.0, 26.21354, -256.0); RIM points 135/135, in one file only 40
ROW 2 | TM tile 6 (6, 0): relief 10.090279/10.086805; vertex 27 of 15540 numbers differ, most 0.046875000 at vertex (154.0, 26.02431, -256.0); normal 328 of 15540 numbers differ, most 0.021215104 at vertex (168.0, 26.11111, -256.0); RIM points 143/143, in one file only 22
ROW 2 | TM tile 7 (7, 0): relief 9.291668/9.270834; vertex 47 of 13884 numbers differ, most 0.125000000 at vertex (256.0, 26.5, -222.0); normal 673 of 13884 numbers differ, most 0.062298647 at vertex (256.0, 26.5, -220.0); RIM points 136/136, in one file only 48
ROW 2 | TM tile 8 (0, 1): vertex 13 of 15528 numbers differ, most 0.020832062 at vertex (-256.0, 22.61458, -136.0); normal 234 of 15528 numbers differ, most 0.005997900 at vertex (-256.0, 30.35069, -170.0); RIM points 132/132, in one file only 10
ROW 2 | TM tile 15 (7, 1): relief 16.711805/16.725695; vertex 12 of 14004 numbers differ, most 0.017362595 at vertex (256.0, 25.96528, -188.0); normal 282 of 14004 numbers differ, most 0.018450014 at vertex (256.0, 25.65625, -186.0); RIM points 136/136, in one file only 14
ROW 2 | TM tile 16 (0, 2): relief 13.899305/13.909723; vertex 48 of 13692 numbers differ, most 0.125000000 at vertex (-256.0, 17.5, -66.0); normal 456 of 13692 numbers differ, most 0.062127829 at vertex (-256.0, 17.5, -64.0); RIM points 133/133, in one file only 44
ROW 2 | TM tile 23 (7, 2): relief 9.666667/9.663195; vertex 73 of 21156 numbers differ, most 0.020833015 at vertex (256.0, 13.625, -112.0); normal 698 of 21156 numbers differ, most 0.023817634 at vertex (256.0, 13.46701, -72.0); RIM points 148/148, in one file only 42
ROW 2 | TM tile 24 (0, 3): vertex 49 of 16392 numbers differ, most 0.125000000 at vertex (-256.0, 17.5, -64.0); normal 528 of 16392 numbers differ, most 0.062127829 at vertex (-256.0, 17.5, -64.0); index differs (8196/8196); RIM points 137/137, in one file only 44
ROW 2 | TM tile 31 (7, 3): vertex COUNT 65808/66456; normal COUNT 65808/66456; color COUNT 87744/88608; uv COUNT 43872/44304; index differs (32904/33228); RIM points 169/200, in one file only 77
ROW 2 | TM tile 32 (0, 4): vertex COUNT 139728/140904; normal COUNT 139728/140904; color COUNT 186304/187872; uv COUNT 93152/93936; index differs (69864/70452); RIM points 195/226, in one file only 101
ROW 2 | TM tile 39 (7, 4): vertex 17 of 17652 numbers differ, most 0.013889313 at vertex (256.0, 15.06597, 34.0); normal 225 of 17652 numbers differ, most 0.017766882 at vertex (256.0, 15.22396, 36.0); index differs (8826/8826); RIM points 132/132, in one file only 18
ROW 2 | TM tile 40 (0, 5): relief 14.392361/14.299913; vertex 44 of 14280 numbers differ, most 0.128471375 at vertex (-256.0, 21.0, 64.0); normal 468 of 14280 numbers differ, most 0.110174544 at vertex (-256.0, 21.0, 64.0); index differs (7140/7140); RIM points 141/141, in one file only 46
ROW 2 | TM tile 47 (7, 5): vertex 18 of 18660 numbers differ, most 0.006944656 at vertex (256.0, 16.3559, 106.0); normal 250 of 18660 numbers differ, most 0.016450544 at vertex (256.0, 15.37153, 70.0); RIM points 137/137, in one file only 18
ROW 2 | TM tile 48 (0, 6): vertex 37 of 16188 numbers differ, most 0.020833969 at vertex (-256.0, 18.9375, 178.0); normal 467 of 16188 numbers differ, most 0.016904803 at vertex (-256.0, 17.23785, 164.0); RIM points 137/137, in one file only 34
ROW 2 | TM tile 55 (7, 6): vertex 36 of 14076 numbers differ, most 0.062500000 at vertex (256.0, 17.93229, 138.0); normal 375 of 14076 numbers differ, most 0.034823745 at vertex (256.0, 17.93229, 138.0); RIM points 137/137, in one file only 30
ROW 2 | TM tile 56 (0, 7): vertex COUNT 15504/15516; normal COUNT 15504/15516; color COUNT 20672/20688; uv COUNT 10336/10344; index differs (7752/7758); RIM points 142/143, in one file only 87
ROW 2 | TM tile 57 (1, 7): vertex COUNT 50916/51024; normal COUNT 50916/51024; color COUNT 67888/68032; uv COUNT 33944/34016; index differs (25458/25512); RIM points 220/233, in one file only 53
ROW 2 | TM tile 58 (2, 7): vertex 26 of 31572 numbers differ, most 0.029513359 at vertex (-84.0, 8.899305, 256.0); normal 307 of 31572 numbers differ, most 0.045410508 at vertex (-84.0, 8.899305, 256.0); index differs (15786/15786); RIM points 279/279, in one file only 16
ROW 2 | TM tile 59 (3, 7): vertex 25 of 37980 numbers differ, most 0.024306297 at vertex (-22.0, 8.154514, 256.0); normal 396 of 37980 numbers differ, most 0.033344637 at vertex (-32.0, 8.21007, 256.0); RIM points 167/167, in one file only 26
ROW 2 | TM tile 60 (4, 7): vertex 87 of 20124 numbers differ, most 0.006944656 at vertex (8.0, 9.965278, 256.0); normal 599 of 20124 numbers differ, most 0.013869932 at vertex (8.0, 9.965278, 256.0); RIM points 154/154, in one file only 48
ROW 2 | TM tile 61 (5, 7): relief 11.074653/11.053820; vertex 64 of 18312 numbers differ, most 0.053818703 at vertex (108.0, 11.95833, 256.0); normal 719 of 18312 numbers differ, most 0.031414088 at vertex (108.0, 11.95833, 256.0); RIM points 143/143, in one file only 50
ROW 2 | TM tile 62 (6, 7): vertex 26 of 15528 numbers differ, most 0.006944656 at vertex (152.0, 14.32812, 256.0); normal 322 of 15528 numbers differ, most 0.025993410 at vertex (154.0, 14.49479, 256.0); RIM points 147/147, in one file only 26
ROW 2 | TM tile 63 (7, 7): relief 11.100694/11.092013; vertex 80 of 15660 numbers differ, most 0.057292938 at vertex (256.0, 19.46528, 242.0); normal 767 of 15660 numbers differ, most 0.033494003 at vertex (256.0, 19.46528, 242.0); index differs (7830/7830); RIM points 133/133, in one file only 54
ROW 2 | TM 28 of 64 tiles differ
ROW 3 | a=bakeA b=bakeB
ROW 3 | TM read a=true b=true
ROW 3 | TM 0 of 64 tiles differ
ROW 4 (unasked) | a=bakeA b=a bake with REALM_REGION=0
ROW 4 (unasked) | TM read a=true b=true
ROW 4 (unasked) | TM tile 0 (0, 0): vertex 21 of 14868 numbers differ, most 0.010417938 at vertex (-256.0, 37.64757, -250.0); normal 344 of 14868 numbers differ, most 0.010396019 at vertex (-256.0, 37.64757, -250.0); index differs (7434/7434); RIM points 131/131, in one file only 22
ROW 4 (unasked) | TM tile 1 (1, 0): relief 15.777778/15.750000; vertex 11807 of 16440 numbers differ, most 63.750000000 at vertex (-157.5, 17.99425, -192.25); normal 16346 of 16440 numbers differ, most 0.335963652 at vertex (-130.0, 22.63194, -248.0); color 8064 of 21920 numbers differ, most 0.179334037 at vertex (-156.0, 23.81467, -242.75); uv 2736 of 10960 numbers differ, most 60.000000000 at vertex (-160.75, 24.77565, -242.25); index differs (8220/8220); RIM points 136/136, in one file only 34
ROW 4 (unasked) | TM tile 2 (2, 0): relief 15.684029/15.692709; vertex COUNT 62688/62112; normal COUNT 62688/62112; color COUNT 83584/82816; uv COUNT 41792/41408; index differs (31344/31056); RIM points 234/180, in one file only 102
ROW 4 (unasked) | TM tile 3 (3, 0): relief 10.434028/10.331489; vertex 10216 of 15036 numbers differ, most 63.750000000 at vertex (-13.75, 17.68097, -192.25); normal 14503 of 15036 numbers differ, most 0.553351030 at vertex (-14.25, 17.43674, -192.5); color 6240 of 20048 numbers differ, most 0.186948370 at vertex (-15.5, 16.79823, -192.25); uv 2104 of 10024 numbers differ, most 37.000000000 at vertex (-23.75, 14.41851, -192.5); index differs (7518/7518); RIM points 149/149, in one file only 22
ROW 4 (unasked) | TM tile 4 (4, 0): vertex 35 of 43044 numbers differ, most 0.022569656 at vertex (36.0, 23.19792, -256.0); normal 390 of 43044 numbers differ, most 0.017307725 at vertex (46.0, 23.92188, -256.0); RIM points 169/169, in one file only 26
ROW 4 (unasked) | TM tile 5 (5, 0): vertex 43 of 15084 numbers differ, most 0.015625000 at vertex (116.0, 26.19792, -256.0); normal 589 of 15084 numbers differ, most 0.025569707 at vertex (116.0, 26.19792, -256.0); RIM points 135/135, in one file only 40
ROW 4 (unasked) | TM tile 6 (6, 0): relief 10.086805/10.090279; vertex 27 of 15540 numbers differ, most 0.046875000 at vertex (154.0, 26.07118, -256.0); normal 328 of 15540 numbers differ, most 0.021215104 at vertex (168.0, 26.1059, -256.0); RIM points 143/143, in one file only 22
ROW 4 (unasked) | TM tile 7 (7, 0): relief 9.270834/9.291668; vertex 47 of 13884 numbers differ, most 0.125000000 at vertex (256.0, 26.625, -222.0); normal 673 of 13884 numbers differ, most 0.062298647 at vertex (256.0, 26.625, -220.0); RIM points 136/136, in one file only 48
ROW 4 (unasked) | TM tile 8 (0, 1): vertex 13 of 15528 numbers differ, most 0.020832062 at vertex (-256.0, 22.63542, -136.0); normal 234 of 15528 numbers differ, most 0.005997900 at vertex (-256.0, 30.35069, -170.0); RIM points 132/132, in one file only 10
ROW 4 (unasked) | TM tile 15 (7, 1): relief 16.725695/16.711805; vertex 12 of 14004 numbers differ, most 0.017362595 at vertex (256.0, 25.94792, -188.0); normal 282 of 14004 numbers differ, most 0.018450014 at vertex (256.0, 25.64931, -186.0); RIM points 136/136, in one file only 14
ROW 4 (unasked) | TM tile 16 (0, 2): relief 13.909723/13.899305; vertex 48 of 13692 numbers differ, most 0.125000000 at vertex (-256.0, 17.625, -66.0); normal 456 of 13692 numbers differ, most 0.062127829 at vertex (-256.0, 17.625, -64.0); RIM points 133/133, in one file only 44
ROW 4 (unasked) | TM tile 23 (7, 2): relief 9.663195/9.666667; vertex 73 of 21156 numbers differ, most 0.020833015 at vertex (256.0, 13.64583, -112.0); normal 698 of 21156 numbers differ, most 0.023817634 at vertex (256.0, 13.46354, -72.0); RIM points 148/148, in one file only 42
ROW 4 (unasked) | TM tile 24 (0, 3): vertex 49 of 16392 numbers differ, most 0.125000000 at vertex (-256.0, 17.625, -64.0); normal 528 of 16392 numbers differ, most 0.062127829 at vertex (-256.0, 17.625, -64.0); index differs (8196/8196); RIM points 137/137, in one file only 44
ROW 4 (unasked) | TM tile 31 (7, 3): vertex COUNT 66456/65808; normal COUNT 66456/65808; color COUNT 88608/87744; uv COUNT 44304/43872; index differs (33228/32904); RIM points 200/169, in one file only 77
ROW 4 (unasked) | TM tile 32 (0, 4): vertex COUNT 140904/139728; normal COUNT 140904/139728; color COUNT 187872/186304; uv COUNT 93936/93152; index differs (70452/69864); RIM points 226/195, in one file only 101
ROW 4 (unasked) | TM tile 39 (7, 4): vertex 17 of 17652 numbers differ, most 0.013889313 at vertex (256.0, 15.05208, 34.0); normal 225 of 17652 numbers differ, most 0.017766882 at vertex (256.0, 15.21007, 36.0); index differs (8826/8826); RIM points 132/132, in one file only 18
ROW 4 (unasked) | TM tile 40 (0, 5): relief 14.299913/14.392361; vertex 44 of 14280 numbers differ, most 0.128471375 at vertex (-256.0, 20.87153, 64.0); normal 468 of 14280 numbers differ, most 0.110174544 at vertex (-256.0, 20.87153, 64.0); index differs (7140/7140); RIM points 141/141, in one file only 46
ROW 4 (unasked) | TM tile 47 (7, 5): vertex 18 of 18660 numbers differ, most 0.006944656 at vertex (256.0, 16.34896, 106.0); normal 250 of 18660 numbers differ, most 0.016450544 at vertex (256.0, 15.37326, 70.0); RIM points 137/137, in one file only 18
ROW 4 (unasked) | TM tile 48 (0, 6): vertex 37 of 16188 numbers differ, most 0.020833969 at vertex (-256.0, 18.91667, 178.0); normal 467 of 16188 numbers differ, most 0.016904803 at vertex (-256.0, 17.22049, 164.0); RIM points 137/137, in one file only 34
ROW 4 (unasked) | TM tile 55 (7, 6): vertex 36 of 14076 numbers differ, most 0.062500000 at vertex (256.0, 17.86979, 138.0); normal 375 of 14076 numbers differ, most 0.034823745 at vertex (256.0, 17.86979, 138.0); RIM points 137/137, in one file only 30
ROW 4 (unasked) | TM tile 56 (0, 7): vertex COUNT 15516/15504; normal COUNT 15516/15504; color COUNT 20688/20672; uv COUNT 10344/10336; index differs (7758/7752); RIM points 143/142, in one file only 87
ROW 4 (unasked) | TM tile 57 (1, 7): vertex COUNT 51024/50916; normal COUNT 51024/50916; color COUNT 68032/67888; uv COUNT 34016/33944; index differs (25512/25458); RIM points 233/220, in one file only 53
ROW 4 (unasked) | TM tile 58 (2, 7): vertex 26 of 31572 numbers differ, most 0.029513359 at vertex (-84.0, 8.869792, 256.0); normal 307 of 31572 numbers differ, most 0.045410508 at vertex (-84.0, 8.869792, 256.0); index differs (15786/15786); RIM points 279/279, in one file only 16
ROW 4 (unasked) | TM tile 59 (3, 7): vertex 25 of 37980 numbers differ, most 0.024306297 at vertex (-22.0, 8.130208, 256.0); normal 396 of 37980 numbers differ, most 0.033344637 at vertex (-32.0, 8.197917, 256.0); RIM points 167/167, in one file only 26
ROW 4 (unasked) | TM tile 60 (4, 7): vertex 87 of 20124 numbers differ, most 0.006944656 at vertex (8.0, 9.958333, 256.0); normal 599 of 20124 numbers differ, most 0.013869932 at vertex (8.0, 9.958333, 256.0); RIM points 154/154, in one file only 48
ROW 4 (unasked) | TM tile 61 (5, 7): relief 11.053820/11.074653; vertex 64 of 18312 numbers differ, most 0.053818703 at vertex (108.0, 11.90451, 256.0); normal 719 of 18312 numbers differ, most 0.031414088 at vertex (108.0, 11.90451, 256.0); RIM points 143/143, in one file only 50
ROW 4 (unasked) | TM tile 62 (6, 7): vertex 26 of 15528 numbers differ, most 0.006944656 at vertex (152.0, 14.32118, 256.0); normal 322 of 15528 numbers differ, most 0.025993410 at vertex (154.0, 14.48785, 256.0); RIM points 147/147, in one file only 26
ROW 4 (unasked) | TM tile 63 (7, 7): relief 11.092013/11.100694; vertex 80 of 15660 numbers differ, most 0.057292938 at vertex (256.0, 19.40799, 242.0); normal 767 of 15660 numbers differ, most 0.033494003 at vertex (256.0, 19.40799, 242.0); index differs (7830/7830); RIM points 133/133, in one file only 54
ROW 4 (unasked) | TM 28 of 64 tiles differ
```
