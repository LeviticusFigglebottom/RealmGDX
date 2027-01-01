# Result 0101_054401_motion-cloak13-p4_gt8 (FINAL, 06:14 UTC, by GT8)
- branch: claude/prod-motion-board-p4@7d94d2f1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_cloak_falls | **FAIL** | 1 | 56 | 0 | 0 |
| test_cloak_statures | PASS | 0 | 84 | 0 | 0 |
| test_cloak_under_board | **FAIL** | 1 | 219 | 0 | 0 |
| test_every_script_loads | PASS | 0 | 141 | 0 | 0 |

**test_cloak_falls** (rc=1, 56 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] CF0 cloak: his near body is there, and the cloak on it
  [PASS] CF1 cloak, walk: the hem goes 29 mm in a frame at most (255 frames after he sets off), a foot 71; it is 0.96 m long, pushed 0.93 m down, 0.31 out (0.32 rad), slant 0.04, links [0.30015754699707, 0.33144378662109, 0.33144381642342]
  [PASS] CF2 cloak, walk: it turns back by more than 100 mm 0 times in 4.0 s; it hangs between 105 and 226 mm out
  [PASS] CF1 cloak, walk, phase 2: 29 mm in a frame, 0 times back; from 190 mm out it begins to fall after 0.07 s, hangs after 0.55 s, 24 mm out, and swings out again by 19.3 mm; it is 0.96 m long, pushed 0.94 m down, 0.26 out (0.27 rad), slant 0.04, links [0.29573068022728, 0.28216660022736, 0.28216663002968]
  [PASS] CF1 cloak, walk, phase 3: 30 mm in a frame, 0 times back; from 126 mm out it begins to fall after 0.08 s, hangs after 0.22 s, 13 mm out, and swings out again by 9.9 mm; it is 0.96 m long, pushed 0.96 m down, 0.23 out (0.24 rad), slant 0.08, links [0.20521880686283, 0.25744768977165, 0.25744771957397]
  [PASS] CF1 cloak, walk, phase 4: 29 mm in a frame, 0 times back; from 166 mm out it begins to fall after 0.05 s, hangs after 0.20 s, 25 mm out, and swings out again by 14.7 mm; it is 0.96 m long, pushed 0.94 m down, 0.30 out (0.31 rad), slant 0.04, links [0.288489818573, 0.31977340579033, 0.31977343559265]
  [PASS] CF11 cloak, walk: a boot is outside the cloak for 0.02 s at most, by up to 26 mm
  [FAIL] CF7 cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
  [PASS] CF8 cloak, from a walk: from 102 mm out it begins to fall after 0.05 s, hangs after 0.15 s, 7 mm out, and swings out again by 5.4 mm
  [PASS] CF9 cloak, walk, planted: 18 degrees, -0 more; from 159 mm out it begins to fall after 0.12 s, hangs after 0.53 s, 59 mm out, and swings out again by 0.0 mm
  [PASS] CF3 cloak, walk: short of what is under it by 0.0 mm near by, by 45 mm at 12 m
  [PASS] CF4 cloak, walk planted: 56 mm in a frame, and 19 times back
  [PASS] CF1 cloak, trot: the hem goes 44 mm in a frame at most (25 frames after he sets off), a foot 123; it is 0.96 m long, pushed 0.78 m down, 0.42 out (0.49 rad), slant 0.31, links [0.41118666529655, 0.57118660211563, 0.57118654251099]
  [PASS] CF2 cloak, trot: it turns back by more than 100 mm 0 times in 4.0 s; it hangs between 234 and 334 mm out
  [PASS] CF1 cloak, trot, phase 2: 38 mm in a frame, 0 times back; from 295 mm out it begins to fall after 0.08 s, hangs after 0.78 s, 8 mm out, and swings out again by 32.2 mm; it is 0.96 m long, pushed 0.81 m down, 0.47 out (0.53 rad), slant 0.28, links [0.45134398341179, 0.60334897041321, 0.60334891080856]
  [PASS] CF1 cloak, trot, phase 3: 39 mm in a frame, 0 times back; from 274 mm out it begins to fall after 0.08 s, hangs after 0.63 s, 30 mm out, and swings out again by 35.8 mm; it is 0.96 m long, pushed 0.85 m down, 0.26 out (0.29 rad), slant 0.38, links [0.30282610654831, 0.36022958159447, 0.36022961139679]
  [PASS] CF1 cloak, trot, phase 4: 38 mm in a frame, 0 times back; from 296 mm out it begins to fall after 0.08 s, hangs after 0.65 s, 12 mm out, and swings out again by 26.6 mm; it is 0.96 m long, pushed 0.81 m down, 0.47 out (0.52 rad), slant 0.28, links [0.44205757975578, 0.59406268596649, 0.59406274557114]
  [PASS] CF11 cloak, trot: a boot is outside the cloak for 0.12 s at most, by up to 259 mm
  [PASS] CF7 cloak, trot: it slants 30.0 degrees, its last link 10.3 more than its first; the hem swings 101 mm
  [PASS] CF8 cloak, from a trot: from 256 mm out it begins to fall after 0.08 s, hangs after 0.67 s, 28 mm out, and swings out again by 24.4 mm
  [PASS] CF9 cloak, trot, planted: 29 degrees, -0 more; from 324 mm out it begins to fall after 0.25 s, hangs after 1.03 s, 87 mm out, and swings out again by 0.0 mm
  [PASS] CF3 cloak, trot: short of what is under it by 0.0 mm near by, by 0 mm at 12 m
  [PASS] CF4 cloak, trot planted: 89 mm in a frame, and 22 times back
  [PASS] CF1 cloak, run: the hem goes 31 mm in a frame at most (12 frames after he sets off), a foot 178; it is 0.96 m long, pushed 0.16 m down, 0.05 out (0.28 rad), slant 0.38, links [0.30284601449966, 0.34284600615501, 0.34284600615501]
  [PASS] CF2 cloak, run: it turns back by more than 100 mm 0 times in 4.0 s; it hangs between 202 and 308 mm out
  [PASS] CF1 cloak, run, phase 2: 30 mm in a frame, 0 times back; from 376 mm out it begins to fall after 0.10 s, hangs after 0.72 s, 29 mm out, and swings out again by 34.6 mm; it is 0.96 m long, pushed 0.78 m down, 0.12 out (0.16 rad), slant 0.34, links [0.26117935776711, 0.30117934942245, 0.30117934942245]
  [PASS] CF1 cloak, run, phase 3: 31 mm in a frame, 0 times back; from 409 mm out it begins to fall after 0.10 s, hangs after 0.75 s, 14 mm out, and swings out again by 45.0 mm; it is 0.96 m long, pushed 0.16 m down, 0.03 out (0.21 rad), slant 0.30, links [0.21951268613338, 0.2595126926899, 0.2595126926899]
  [PASS] CF1 cloak, run, phase 4: 32 mm in a frame, 0 times back; from 386 mm out it begins to fall after 0.10 s, hangs after 0.73 s, 34 mm out, and swings out again by 38.8 mm; it is 0.96 m long, pushed 0.77 m down, 0.14 out (0.19 rad), slant 0.38, links [0.30284601449966, 0.34284600615501, 0.34284600615501]
  [PASS] CF11 cloak, run: a boot is outside the cloak for 0.12 s at most, by up to 317 mm
  [PASS] CF7 cloak, run: it slants 38.4 degrees, its last link 13.9 more than its first; the hem swings 107 mm
  [PASS] CF8 cloak, from a run: from 396 mm out it begins to fall after 0.08 s, hangs after 0.73 s, 22 mm out, and swings out again by 45.7 mm
  [PASS] CF9 cloak, run, planted: 35 degrees, -0 more; from 357 mm out it begins to fall after 0.18 s, hangs after 0.87 s, 149 mm out, and swings out again by 0.0 mm
  [PASS] CF3 cloak, run: short of what is under it by 0.0 mm near by, by 0 mm at 12 m
  [PASS] CF4 cloak, run planted: 109 mm in a frame, and 28 times back
  [PASS] CF10 cloak, planted, a boot takes it along at once: 130 mm in a frame
  [PASS] CF7 cloak: from shoulder to hem it slants 17 degrees at a walk, 30 at a trot, 38 at a run
  [PASS] CF5 cloak, a leap: its hem is lifted 0 mm going up, 195 falling, bent the most 4 ticks after that; 0 a second after he landed; 21 in a frame at most
  [PASS] CF6 cloak, planted, no air under it: 0 mm
  [PASS] CF0 mail+cloak: his near body is there, and the cloak on it
  [PASS] CF1 mail+cloak, walk: the hem goes 29 mm in a frame at most (255 frames after he sets off), a foot 71; it is 0.96 m long, pushed 0.93 m down, 0.31 out (0.32 rad), slant 0.04, links [0.30015754699707, 0.33144378662109, 0.33144381642342]
  [PASS] CF2 mail+cloak, walk: it turns back by more than 100 mm 0 times in 4.0 s; it hangs between 105 and 226 mm out
  [PASS] CF1 mail+cloak, walk, phase 2: 29 mm in a frame, 0 times back; from 190 mm out it begins to fall after 0.07 s, hangs after 0.55 s, 24 mm out, and swings out again by 19.3 mm; it is 0.96 m long, pushed 0.94 m down, 0.26 out (0.27 rad), slant 0.04, links [0.29573068022728, 0.28216660022736, 0.28216663002968]
  [PASS] CF1 mail+cloak, walk, phase 3: 30 mm in a frame, 0 times back; from 126 mm out it begins to fall after 0.08 s, hangs after 0.22 s, 13 mm out, and swings out again by 9.9 mm; it is 0.96 m long, pushed 0.96 m down, 0.23 out (0.24 rad), slant 0.08, links [0.20521880686283, 0.25744768977165, 0.25744771957397]
  [PASS] CF1 mail+cloak, walk, phase 4: 29 mm in a frame, 0 times back; from 166 mm out it begins to fall after 0.05 s, hangs after 0.20 s, 25 mm out, and swings out again by 14.7 mm; it is 0.96 m long, pushed 0.94 m down, 0.30 out (0.31 rad), slant 0.04, links [0.288489818573, 0.31977340579033, 0.31977343559265]
  [PASS] CF11 mail+cloak, walk: a boot is outside the cloak for 0.02 s at most, by up to 26 mm
  [FAIL] CF7 mail+cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
  [PASS] CF8 mail+cloak, from a walk: from 102 mm out it begins to fall after 0.05 s, hangs after 0.15 s, 7 mm out, and swings out again by 5.4 mm
  [PASS] CF9 mail+cloak, walk, planted: 18 degrees, -0 more; from 159 mm out it begins to fall after 0.12 s, hangs after 0.53 s, 59 mm out, and swings out again by 0.0 mm
  [PASS] CF3 mail+cloak, walk: short of what is under it by 0.0 mm near by, by 45 mm at 12 m
  [PASS] CF4 mail+cloak, walk planted: 56 mm in a frame, and 19 times back
  [PASS] CF1 mail+cloak, trot: the hem goes 44 mm in a frame at most (25 frames after he sets off), a foot 123; it is 0.96 m long, pushed 0.78 m down, 0.42 out (0.49 rad), slant 0.31, links [0.41118666529655, 0.57118660211563, 0.57118654251099]
  [PASS] CF2 mail+cloak, trot: it turns back by more than 100 mm 0 times in 4.0 s; it hangs between 234 and 334 mm out
  [PASS] CF1 mail+cloak, trot, phase 2: 38 mm in a frame, 0 times back; from 295 mm out it begins to fall after 0.08 s, hangs after 0.78 s, 8 mm out, and swings out again by 32.2 mm; it is 0.96 m long, pushed 0.81 m down, 0.47 out (0.53 rad), slant 0.28, links [0.45134398341179, 0.60334897041321, 0.60334891080856]
  [PASS] CF1 mail+cloak, trot, phase 3: 39 mm in a frame, 0 times back; from 274 mm out it begins to fall after 0.08 s, hangs after 0.63 s, 30 mm out, and swings out again by 35.8 mm; it is 0.96 m long, pushed 0.85 m down, 0.26 out (0.29 rad), slant 0.38, links [0.30282610654831, 0.36022958159447, 0.36022961139679]
  [PASS] CF1 mail+cloak, trot, phase 4: 38 mm in a frame, 0 times back; from 296 mm out it begins to fall after 0.08 s, hangs after 0.65 s, 13 mm out, and swings out again by 29.1 mm; it is 0.96 m long, pushed 0.81 m down, 0.47 out (0.52 rad), slant 0.28, links [0.44205757975578, 0.59406268596649, 0.59406274557114]
  [PASS] CF11 mail+cloak, trot: a boot is outside the cloak for 0.12 s at most, by up to 259 mm
  [PASS] CF7 mail+cloak, trot: it slants 30.0 degrees, its last link 10.4 more than its first; the hem swings 101 mm
  [PASS] CF8 mail+cloak, from a trot: from 256 mm out it begins to fall after 0.08 s, hangs after 0.67 s, 28 mm out, and swings out again by 24.4 mm
  [PASS] CF9 mail+cloak, trot, planted: 29 degrees, -0 more; from 324 mm out it begins to fall after 0.25 s, hangs after 1.03 s, 87 mm out, and swings out again by 0.0 mm
  [PASS] CF3 mail+cloak, trot: short of what is under it by 0.0 mm near by, by 0 mm at 12 m
  [PASS] CF4 mail+cloak, trot planted: 89 mm in a frame, and 22 times back
  [PASS] CF1 mail+cloak, run: the hem goes 31 mm in a frame at most (12 frames after he sets off), a foot 178; it is 0.96 m long, pushed 0.16 m down, 0.05 out (0.28 rad), slant 0.38, links [0.30284601449966, 0.34284600615501, 0.34284600615501]
  [PASS] CF2 mail+cloak, run: it turns back by more than 100 mm 0 times in 4.0 s; it hangs between 202 and 308 mm out
  [PASS] CF1 mail+cloak, run, phase 2: 30 mm in a frame, 0 times back; from 376 mm out it begins to fall after 0.10 s, hangs after 0.72 s, 29 mm out, and swings out again by 34.6 mm; it is 0.96 m long, pushed 0.78 m down, 0.12 out (0.16 rad), slant 0.34, links [0.26117935776711, 0.30117934942245, 0.30117934942245]
  [PASS] CF1 mail+cloak, run, phase 3: 31 mm in a frame, 0 times back; from 409 mm out it begins to fall after 0.10 s, hangs after 0.75 s, 14 mm out, and swings out again by 44.9 mm; it is 0.96 m long, pushed 0.16 m down, 0.03 out (0.21 rad), slant 0.30, links [0.21951268613338, 0.2595126926899, 0.2595126926899]
  [PASS] CF1 mail+cloak, run, phase 4: 32 mm in a frame, 0 times back; from 386 mm out it begins to fall after 0.10 s, hangs after 0.73 s, 34 mm out, and swings out again by 38.8 mm; it is 0.96 m long, pushed 0.77 m down, 0.14 out (0.19 rad), slant 0.38, links [0.30284601449966, 0.34284600615501, 0.34284600615501]
  [PASS] CF11 mail+cloak, run: a boot is outside the cloak for 0.12 s at most, by up to 317 mm
  [PASS] CF7 mail+cloak, run: it slants 38.4 degrees, its last link 13.9 more than its first; the hem swings 107 mm
  [PASS] CF8 mail+cloak, from a run: from 396 mm out it begins to fall after 0.08 s, hangs after 0.73 s, 22 mm out, and swings out again by 45.6 mm
  [PASS] CF9 mail+cloak, run, planted: 35 degrees, -0 more; from 357 mm out it begins to fall after 0.18 s, hangs after 0.87 s, 149 mm out, and swings out again by 0.0 mm
  [PASS] CF3 mail+cloak, run: short of what is under it by 0.0 mm near by, by 0 mm at 12 m
  [PASS] CF4 mail+cloak, run planted: 109 mm in a frame, and 28 times back
  [PASS] CF10 mail+cloak, planted, a boot takes it along at once: 130 mm in a frame
  [PASS] CF7 mail+cloak: from shoulder to hem it slants 17 degrees at a walk, 30 at a trot, 38 at a run
  [PASS] CF5 mail+cloak, a leap: its hem is lifted 0 mm going up, 195 falling, bent the most 4 ticks after that; 0 a second after he landed; 21 in a frame at most
  [PASS] CF6 mail+cloak, planted, no air under it: 0 mm
CLOAK FALLS: 74 of 76
```

**test_cloak_statures** (rc=0, 84 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] CS0 grown: a near body, and a cloak on it (28 voxels tall)
  [PASS] CS5 grown, walking, planted: 2.87 voxels
  [PASS] CS4 grown, standing: 1.6 degrees between two links at most, hanging at 6 5 5; planted 21.4
  [PASS] CS4 grown, walking: 4.0 degrees between two links at most, hanging at 8 12 14; planted 40.1
  [PASS] CS4 grown, running: 14.0 degrees between two links at most, hanging at 28 37 51; planted 54.4
  [PASS] CS4 grown, sitting: 12.5 degrees between two links at most, hanging at 10 10 2; planted 12.5
  [PASS] CS4 grown, walking, planted: 40.1
  [PASS] CS0 woman: a near body, and a cloak on it (26 voxels tall)
  [PASS] CS5 woman, walking, planted: 2.03 voxels
  [PASS] CS4 woman, standing: 2.9 degrees between two links at most, hanging at 6 5 8; planted 24.2
  [PASS] CS4 woman, walking: 3.5 degrees between two links at most, hanging at 8 12 11; planted 36.6
  [PASS] CS4 woman, running: 13.0 degrees between two links at most, hanging at 26 39 49; planted 56.1
  [PASS] CS4 woman, sitting: 13.2 degrees between two links at most, hanging at 11 11 2; planted 12.8
  [PASS] CS4 woman, walking, planted: 36.6
  [PASS] CS0 boy: a near body, and a cloak on it (22 voxels tall)
  [PASS] CS5 boy, walking, planted: 3.02 voxels
  [PASS] CS4 boy, standing: 8.9 degrees between two links at most, hanging at 8 8 2; planted 15.4
  [PASS] CS4 boy, walking: 10.5 degrees between two links at most, hanging at 10 10 2; planted 43.0
  [PASS] CS4 boy, running: 12.3 degrees between two links at most, hanging at 29 41 51; planted 55.8
  [PASS] CS4 boy, sitting: 11.7 degrees between two links at most, hanging at 11 11 0; planted 13.1
  [PASS] CS4 boy, walking, planted: 43.0
  [PASS] CS0 girl: a near body, and a cloak on it (22 voxels tall)
  [PASS] CS5 girl, walking, planted: 3.00 voxels
  [PASS] CS4 girl, standing: 8.9 degrees between two links at most, hanging at 8 8 2; planted 15.4
  [PASS] CS4 girl, walking: 10.5 degrees between two links at most, hanging at 10 10 2; planted 42.9
  [PASS] CS4 girl, running: 12.3 degrees between two links at most, hanging at 29 41 51; planted 55.9
  [PASS] CS4 girl, sitting: 11.7 degrees between two links at most, hanging at 11 11 0; planted 13.1
  [PASS] CS4 girl, walking, planted: 42.9
  [PASS] CS0 girl2: a near body, and a cloak on it (20 voxels tall)
  [PASS] CS5 girl2, walking, planted: 2.34 voxels
  [PASS] CS4 girl2, standing: 13.7 degrees between two links at most, hanging at 12 12 3; planted 15.7
  [PASS] CS4 girl2, walking: 11.8 degrees between two links at most, hanging at 9 10 3; planted 41.7
  [PASS] CS4 girl2, running: 13.2 degrees between two links at most, hanging at 10 11 3; planted 54.9
  [PASS] CS4 girl2, sitting: 12.4 degrees between two links at most, hanging at 12 12 1; planted 14.9
  [PASS] CS4 girl2, walking, planted: 41.7
  [PASS] CS0 dress: a near body, and a cloak on it (28 voxels tall)
  [PASS] CS5 dress, walking, planted: 2.28 voxels
  [PASS] CS4 dress, standing: 3.0 degrees between two links at most, hanging at 6 5 8; planted 23.6
  [PASS] CS4 dress, walking: 3.6 degrees between two links at most, hanging at 8 12 11; planted 37.0
  [PASS] CS4 dress, running: 14.0 degrees between two links at most, hanging at 29 37 51; planted 55.1
  [PASS] CS4 dress, sitting: 13.1 degrees between two links at most, hanging at 11 11 2; planted 12.6
  [PASS] CS4 dress, walking, planted: 37.0
  [PASS] CS0 robe: a near body, and a cloak on it (28 voxels tall)
  [PASS] CS5 robe, walking, planted: 2.28 voxels
  [PASS] CS4 robe, standing: 3.0 degrees between two links at most, hanging at 6 5 8; planted 23.6
  [PASS] CS4 robe, walking: 3.6 degrees between two links at most, hanging at 8 12 11; planted 37.0
  [PASS] CS4 robe, running: 14.0 degrees between two links at most, hanging at 28 37 51; planted 55.1
  [PASS] CS4 robe, sitting: 13.1 degrees between two links at most, hanging at 11 11 2; planted 12.6
  [PASS] CS4 robe, walking, planted: 37.0
  [PASS] CS0 old: a near body, and a cloak on it (25 voxels tall)
  [PASS] CS5 old, walking, planted: 2.59 voxels
  [PASS] CS4 old, standing: 2.7 degrees between two links at most, hanging at 7 5 8; planted 22.7
  [PASS] CS4 old, walking: 2.5 degrees between two links at most, hanging at 9 11 12; planted 40.6
  [PASS] CS4 old, running: 12.8 degrees between two links at most, hanging at 26 39 49; planted 55.0
  [PASS] CS4 old, sitting: 13.1 degrees between two links at most, hanging at 11 11 2; planted 12.2
  [PASS] CS4 old, walking, planted: 40.6
  [PASS] CS1 grown, standing: out 0.002 at the hips, 0.004 at the hem, of his height (the grown man 0.002, 0.004); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.8/-144.0, 0.4: 0.7/-144.0, 0.5: 0.5/0.4, 0.6: 0.8/0.4, 0.7: 0.9/-144.0, 0.8: 0.5/1.1, 0.9: 0.8/-1.0, 1.0: 0.7/1.1, 1.1: 0.9/2.3, 1.2: 1.0/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.8/-144.0, 0.4: 0.7/-144.0, 0.5: 0.5/0.4, 0.6: 0.8/0.4, 0.7: 0.9/-144.0, 0.8: 0.5/1.1, 0.9: 0.8/-1.0, 1.0: 0.7/1.1, 1.1: 0.9/2.3, 1.2: 1.0/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 grown, standing: the drawn legs and clothes come through the cloak by -0.61 voxels
  [PASS] CS2 grown, standing: short of a leg by -202.2 mm
  [PASS] CS1 grown, walking: out 0.064 at the hips, 0.105 at the hem, of his height (the grown man 0.064, 0.105); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.9/-144.0, 0.4: 0.7/-144.0, 0.5: 1.3/1.2, 0.6: 2.0/1.8, 0.7: 2.9/2.7, 0.8: 4.1/2.9, 0.9: 4.9/3.8, 1.0: 6.4/4.6, 1.1: 6.9/2.3, 1.2: 5.2/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.9/-144.0, 0.4: 0.7/-144.0, 0.5: 1.3/1.2, 0.6: 2.0/1.8, 0.7: 2.9/2.7, 0.8: 4.1/2.9, 0.9: 4.9/3.8, 1.0: 6.4/4.6, 1.1: 6.9/2.3, 1.2: 5.2/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 grown, walking: the drawn legs and clothes come through the cloak by -0.28 voxels
  [PASS] CS2 grown, walking: short of a leg by -114.6 mm
  [PASS] CS1 woman, standing: out 0.002 at the hips, 0.003 at the hem, of his height (the grown man 0.002, 0.004); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.6/-144.0, 0.4: 0.6/0.3, 0.5: 0.3/0.3, 0.6: 0.5/-144.0, 0.7: -0.8/1.1, 0.8: 0.6/-1.0, 0.9: -0.2/-0.6, 1.0: 0.6/2.3, 1.1: 0.7/2.1, 1.2: 0.8/-144.0, 1.3: 0.9/-144.0, 1.4: 1.1/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.8/-144.0, 0.4: 0.7/-144.0, 0.5: 0.5/0.4, 0.6: 0.8/0.4, 0.7: 0.9/-144.0, 0.8: 0.5/1.1, 0.9: 0.8/-1.0, 1.0: 0.7/1.1, 1.1: 0.9/2.3, 1.2: 1.0/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 woman (long skirt), standing: the drawn legs and clothes come through the cloak by -0.78 voxels
  [PASS] CS2 woman, standing: short of a leg by -196.1 mm
  [PASS] CS1 woman, walking: out 0.051 at the hips, 0.084 at the hem, of his height (the grown man 0.064, 0.105); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.6/-144.0, 0.4: 0.8/1.0, 0.5: 1.5/0.9, 0.6: 2.3/1.7, 0.7: 3.5/2.8, 0.8: 4.3/3.6, 0.9: 5.5/2.3, 1.0: 6.4/2.3, 1.1: 5.3/2.1, 1.2: 0.8/-144.0, 1.3: 0.9/-144.0, 1.4: 1.1/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.9/-144.0, 0.4: 0.7/-144.0, 0.5: 1.3/1.2, 0.6: 2.0/1.8, 0.7: 2.9/2.7, 0.8: 4.1/2.9, 0.9: 4.9/3.8, 1.0: 6.4/4.6, 1.1: 6.9/2.3, 1.2: 5.2/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 woman (long skirt), walking: the drawn legs and clothes come through the cloak by -0.14 voxels
  [PASS] CS2 woman, walking: short of a leg by -88.1 mm
  [PASS] CS1 boy, standing: out 0.002 at the hips, 0.003 at the hem, of his height (the grown man 0.002, 0.004); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.8/0.2, 0.4: 0.4/0.3, 0.5: -0.3/-144.0, 0.6: 0.8/1.0, 0.7: 0.8/-0.3, 0.8: 0.8/0.4, 0.9: 1.1/-144.0, 1.0: 1.2/-144.0, 1.1: 1.3/-144.0, 1.2: 1.4/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.8/-144.0, 0.4: 0.7/-144.0, 0.5: 0.5/0.4, 0.6: 0.8/0.4, 0.7: 0.9/-144.0, 0.8: 0.5/1.1, 0.9: 0.8/-1.0, 1.0: 0.7/1.1, 1.1: 0.9/2.3, 1.2: 1.0/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 boy, standing: the drawn legs and clothes come through the cloak by -0.54 voxels
  [PASS] CS2 boy, standing: short of a leg by -171.6 mm
  [PASS] CS1 boy, walking: out 0.075 at the hips, 0.124 at the hem, of his height (the grown man 0.064, 0.105); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.8/-144.0, 0.4: 1.0/1.1, 0.5: 2.0/1.7, 0.6: 3.2/2.6, 0.7: 4.8/4.2, 0.8: 5.2/3.1, 0.9: 3.2/-144.0, 1.0: 1.2/-144.0, 1.1: 1.3/-144.0, 1.2: 1.4/-144.0, 1.3: 1.3/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.9/-144.0, 0.4: 0.7/-144.0, 0.5: 1.3/1.2, 0.6: 2.0/1.8, 0.7: 2.9/2.7, 0.8: 4.1/2.9, 0.9: 4.9/3.8, 1.0: 6.4/4.6, 1.1: 6.9/2.3, 1.2: 5.2/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 boy, walking: the drawn legs and clothes come through the cloak by -0.35 voxels
  [PASS] CS2 boy, walking: short of a leg by -27.4 mm
  [PASS] CS1 girl, standing: out 0.002 at the hips, 0.003 at the hem, of his height (the grown man 0.002, 0.004); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.3/0.2, 0.4: 0.3/0.3, 0.5: 0.3/-144.0, 0.6: 0.7/1.0, 0.7: 0.3/-0.3, 0.8: 0.7/0.4, 0.9: 0.9/-144.0, 1.0: 1.1/-144.0, 1.1: 1.3/-144.0, 1.2: 1.5/-144.0, 1.3: 1.6/-144.0, 1.4: 1.8/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.8/-144.0, 0.4: 0.7/-144.0, 0.5: 0.5/0.4, 0.6: 0.8/0.4, 0.7: 0.9/-144.0, 0.8: 0.5/1.1, 0.9: 0.8/-1.0, 1.0: 0.7/1.1, 1.1: 0.9/2.3, 1.2: 1.0/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 girl (long skirt), standing: the drawn legs and clothes come through the cloak by -0.70 voxels
  [PASS] CS2 girl, standing: short of a leg by -171.4 mm
  [PASS] CS1 girl, walking: out 0.075 at the hips, 0.124 at the hem, of his height (the grown man 0.064, 0.105); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.5/-144.0, 0.4: 0.9/1.1, 0.5: 2.0/1.6, 0.6: 3.2/2.6, 0.7: 4.8/4.2, 0.8: 5.2/2.7, 0.9: 3.2/-144.0, 1.0: 1.1/-144.0, 1.1: 1.3/-144.0, 1.2: 1.5/-144.0, 1.3: 1.6/-144.0, 1.4: 1.8/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.9/-144.0, 0.4: 0.7/-144.0, 0.5: 1.3/1.2, 0.6: 2.0/1.8, 0.7: 2.9/2.7, 0.8: 4.1/2.9, 0.9: 4.9/3.8, 1.0: 6.4/4.6, 1.1: 6.9/2.3, 1.2: 5.2/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 girl (long skirt), walking: the drawn legs and clothes come through the cloak by -0.39 voxels
  [PASS] CS2 girl, walking: short of a leg by -27.3 mm
  [PASS] CS1 girl2, standing: out 0.006 at the hips, 0.000 at the hem, of his height (the grown man 0.002, 0.004); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.6/0.3, 0.4: -0.0/-144.0, 0.5: 0.5/1.0, 0.6: 0.7/-0.3, 0.7: 0.7/0.1, 0.8: 1.1/-144.0, 0.9: 1.3/-144.0, 1.0: 1.4/-144.0, 1.1: 1.4/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.8/-144.0, 0.4: 0.7/-144.0, 0.5: 0.5/0.4, 0.6: 0.8/0.4, 0.7: 0.9/-144.0, 0.8: 0.5/1.1, 0.9: 0.8/-1.0, 1.0: 0.7/1.1, 1.1: 0.9/2.3, 1.2: 1.0/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 girl2, standing: the drawn legs and clothes come through the cloak by -0.69 voxels
  [PASS] CS2 girl2, standing: short of a leg by -87.2 mm
  [PASS] CS1 girl2, walking: out 0.078 at the hips, 0.129 at the hem, of his height (the grown man 0.064, 0.105); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.9/0.8, 0.4: 1.9/1.5, 0.5: 2.9/2.2, 0.6: 4.4/3.7, 0.7: 4.4/2.1, 0.8: 1.1/-144.0, 0.9: 1.3/-144.0, 1.0: 1.4/-144.0, 1.1: 1.4/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.9/-144.0, 0.4: 0.7/-144.0, 0.5: 1.3/1.2, 0.6: 2.0/1.8, 0.7: 2.9/2.7, 0.8: 4.1/2.9, 0.9: 4.9/3.8, 1.0: 6.4/4.6, 1.1: 6.9/2.3, 1.2: 5.2/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 girl2, walking: the drawn legs and clothes come through the cloak by -0.01 voxels
  [PASS] CS2 girl2, walking: short of a leg by -22.2 mm
  [PASS] CS1 dress, standing: out 0.002 at the hips, 0.003 at the hem, of his height (the grown man 0.002, 0.004); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.6/-144.0, 0.4: 0.6/-144.0, 0.5: 0.6/0.3, 0.6: 0.0/-144.0, 0.7: 0.2/1.1, 0.8: 0.6/1.0, 0.9: 0.7/-0.5, 1.0: -0.0/2.2, 1.1: 0.7/2.4, 1.2: 0.7/-144.0, 1.3: 0.9/-144.0, 1.4: 1.0/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.8/-144.0, 0.4: 0.7/-144.0, 0.5: 0.5/0.4, 0.6: 0.8/0.4, 0.7: 0.9/-144.0, 0.8: 0.5/1.1, 0.9: 0.8/-1.0, 1.0: 0.7/1.1, 1.1: 0.9/2.3, 1.2: 1.0/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 dress (long skirt), standing: the drawn legs and clothes come through the cloak by -0.78 voxels
  [PASS] CS2 dress, standing: short of a leg by -206.5 mm
  [PASS] CS1 dress, walking: out 0.053 at the hips, 0.088 at the hem, of his height (the grown man 0.064, 0.105); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.6/-144.0, 0.4: 0.6/-144.0, 0.5: 1.3/1.1, 0.6: 2.0/1.8, 0.7: 3.1/2.7, 0.8: 4.1/3.1, 0.9: 4.9/4.0, 1.0: 6.6/2.2, 1.1: 6.9/2.4, 1.2: 5.1/-144.0, 1.3: 0.9/-144.0, 1.4: 1.0/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.9/-144.0, 0.4: 0.7/-144.0, 0.5: 1.3/1.2, 0.6: 2.0/1.8, 0.7: 2.9/2.7, 0.8: 4.1/2.9, 0.9: 4.9/3.8, 1.0: 6.4/4.6, 1.1: 6.9/2.3, 1.2: 5.2/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 dress (long skirt), walking: the drawn legs and clothes come through the cloak by -0.12 voxels
  [PASS] CS2 dress, walking: short of a leg by -96.2 mm
  [PASS] CS1 robe, standing: out 0.002 at the hips, 0.003 at the hem, of his height (the grown man 0.002, 0.004); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.6/-144.0, 0.4: 0.6/-144.0, 0.5: 0.6/0.3, 0.6: 0.0/-144.0, 0.7: 0.4/1.1, 0.8: 0.7/1.0, 0.9: 0.7/-0.5, 1.0: 0.2/2.2, 1.1: 0.7/2.4, 1.2: 0.7/-144.0, 1.3: 0.9/-144.0, 1.4: 1.0/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.8/-144.0, 0.4: 0.7/-144.0, 0.5: 0.5/0.4, 0.6: 0.8/0.4, 0.7: 0.9/-144.0, 0.8: 0.5/1.1, 0.9: 0.8/-1.0, 1.0: 0.7/1.1, 1.1: 0.9/2.3, 1.2: 1.0/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 robe (long skirt), standing: the drawn legs and clothes come through the cloak by -0.78 voxels
  [PASS] CS2 robe, standing: short of a leg by -206.5 mm
  [PASS] CS1 robe, walking: out 0.053 at the hips, 0.088 at the hem, of his height (the grown man 0.064, 0.105); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.6/-144.0, 0.4: 0.6/-144.0, 0.5: 1.3/1.1, 0.6: 2.0/1.8, 0.7: 3.1/2.7, 0.8: 4.1/3.1, 0.9: 4.9/4.0, 1.0: 6.6/2.2, 1.1: 6.9/2.4, 1.2: 5.1/-144.0, 1.3: 0.9/-144.0, 1.4: 1.0/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.9/-144.0, 0.4: 0.7/-144.0, 0.5: 1.3/1.2, 0.6: 2.0/1.8, 0.7: 2.9/2.7, 0.8: 4.1/2.9, 0.9: 4.9/3.8, 1.0: 6.4/4.6, 1.1: 6.9/2.3, 1.2: 5.2/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 robe (long skirt), walking: the drawn legs and clothes come through the cloak by -0.12 voxels
  [PASS] CS2 robe, walking: short of a leg by -96.2 mm
  [PASS] CS1 old, standing: out 0.002 at the hips, 0.004 at the hem, of his height (the grown man 0.002, 0.004); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.6/-144.0, 0.4: 0.7/0.3, 0.5: 0.7/-144.0, 0.6: 0.5/1.0, 0.7: 0.7/0.9, 0.8: 0.7/-0.6, 0.9: 0.8/0.9, 1.0: 0.8/2.2, 1.1: 1.0/-144.0, 1.2: 1.2/-144.0, 1.3: 1.3/-144.0, 1.4: 1.3/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.8/-144.0, 0.4: 0.7/-144.0, 0.5: 0.5/0.4, 0.6: 0.8/0.4, 0.7: 0.9/-144.0, 0.8: 0.5/1.1, 0.9: 0.8/-1.0, 1.0: 0.7/1.1, 1.1: 0.9/2.3, 1.2: 1.0/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 old, standing: the drawn legs and clothes come through the cloak by -0.60 voxels
  [PASS] CS2 old, standing: short of a leg by -190.9 mm
  [PASS] CS1 old, walking: out 0.060 at the hips, 0.100 at the hem, of his height (the grown man 0.064, 0.105); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.6/-144.0, 0.4: 1.2/1.0, 0.5: 1.7/1.5, 0.6: 2.6/2.2, 0.7: 3.7/2.5, 0.8: 4.6/4.0, 0.9: 6.1/3.8, 1.0: 6.0/2.1, 1.1: 3.4/-144.0, 1.2: 1.2/-144.0, 1.3: 1.3/-144.0, 1.4: 1.3/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.9/-144.0, 0.4: 0.7/-144.0, 0.5: 1.3/1.2, 0.6: 2.0/1.8, 0.7: 2.9/2.7, 0.8: 4.1/2.9, 0.9: 4.9/3.8, 1.0: 6.4/4.6, 1.1: 6.9/2.3, 1.2: 5.2/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 old, walking: the drawn legs and clothes come through the cloak by -0.18 voxels
  [PASS] CS2 old, walking: short of a leg by -95.8 mm
  [PASS] CS6 a shield and a bow on his back: legs and clothes come through by -0.57 voxels standing, -0.10 walking
  [PASS] CS6 a shield and a bow on his back, planted: legs and clothes come through by -0.59 voxels standing, 0.13 walking
  [PASS] CS3 boy planted: [(0.126515, 0.149349, -0.37159), (0.164336, 0.236062, -0.279619)]
  [PASS] CS3 girl planted: [(0.126719, 0.149709, -0.371592), (0.164495, 0.236149, -0.279603)]
  [PASS] CS3 girl2 planted: [(0.158559, 0.2025, -0.385117), (0.193261, 0.261645, -0.291597)]
CLOAK STATURES: 109 of 109
```

**test_cloak_under_board** (rc=1, 219 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] CB0 heater: a near body, a cloak, the shield at 'shield_back'
  [PASS] CB1 heater, guard: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -25.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 4 cells, 0.8 cm, calf -28.1 cm
  [PASS] CB2 heater, guard: a calf -25.4 cm through the cloth, as it was -28.1
  [PASS] CB1 heater, ease: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -19.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 0 cells, 0.0 cm, calf -20.2 cm
  [PASS] CB2 heater, ease: a calf -19.4 cm through the cloth, as it was -20.2
  [PASS] CB1 heater, walk: at most 2 cells of cloth before the shield, 5.7 cm (tick 4); a calf -2.8 cm through the cloth below it; the board gave 0.00 to 0.12 rad; as it was 5 cells, 1.6 cm, calf -2.5 cm
  [PASS] CB2 heater, walk: a calf -2.8 cm through the cloth, as it was -2.5
  [PASS] CB1 heater, run: at most 2 cells of cloth before the shield, 5.8 cm (tick 4); a calf -1.6 cm through the cloth below it; the board gave 0.00 to 0.09 rad; as it was 3 cells, 1.7 cm, calf -5.6 cm
  [PASS] CB2 heater, run: a calf -1.6 cm through the cloth, as it was -5.6
  [PASS] CB1 heater, back: at most 1 cells of cloth before the shield, 3.8 cm (tick 31); a calf 0.9 cm through the cloth below it; the board gave 0.00 to 0.04 rad; as it was 5 cells, 1.7 cm, calf -5.9 cm
  [PASS] CB2 heater, back: a calf 0.9 cm through the cloth, as it was -5.9
  [PASS] CB1 heater, crouch: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -inf cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 0 cells, 0.0 cm, calf -inf cm
  [PASS] CB2 heater, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB1 heater, sag: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -24.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 5 cells, 1.7 cm, calf -20.7 cm
  [PASS] CB2 heater, sag: a calf -24.4 cm through the cloth, as it was -20.7
  [FAIL] CB1 heater, roll_ahead: at most 205 cells of cloth before the shield, 16.6 cm (tick 16); a calf -8.7 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 8 cells, 9.7 cm, calf 3.0 cm
  [PASS] CB2 heater, roll_ahead: a calf -8.7 cm through the cloth, as it was 3.0
  [FAIL] CB1 heater, roll_back: at most 42 cells of cloth before the shield, 11.2 cm (tick 31); a calf 14.8 cm through the cloth below it; the board gave 0.00 to 0.02 rad; as it was 39 cells, 14.7 cm, calf 18.2 cm
  [PASS] CB2 heater, roll_back: a calf 14.8 cm through the cloth, as it was 18.2
  [FAIL] CB1 heater, roll_left: at most 23 cells of cloth before the shield, 7.7 cm (tick 17); a calf 0.8 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 22 cells, 7.3 cm, calf 13.0 cm
  [PASS] CB2 heater, roll_left: a calf 0.8 cm through the cloth, as it was 13.0
  [PASS] PLANT as it was: 5 cells before the shield in the sag, 8 in the roll
  [PASS] CB0 kite, mail: a near body, a cloak, the shield at 'shield_back'
  [PASS] CB1 kite, mail, guard: at most 1 cells of cloth before the shield, 4.9 cm (tick 0); a calf -13.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 12 cells, 8.6 cm, calf -28.1 cm
  [PASS] CB2 kite, mail, guard: a calf -13.4 cm through the cloth, as it was -28.1
  [PASS] CB1 kite, mail, ease: at most 1 cells of cloth before the shield, 4.3 cm (tick 0); a calf -19.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 1 cells, 4.4 cm, calf -20.2 cm
  [PASS] CB2 kite, mail, ease: a calf -19.4 cm through the cloth, as it was -20.2
  [PASS] CB1 kite, mail, walk: at most 2 cells of cloth before the shield, 5.7 cm (tick 1); a calf -1.6 cm through the cloth below it; the board gave 0.01 to 0.16 rad; as it was 17 cells, 8.9 cm, calf -2.5 cm
  [PASS] CB2 kite, mail, walk: a calf -1.6 cm through the cloth, as it was -2.5
  [PASS] CB1 kite, mail, run: at most 1 cells of cloth before the shield, 6.7 cm (tick 6); a calf 0.8 cm through the cloth below it; the board gave 0.06 to 0.16 rad; as it was 62 cells, 9.2 cm, calf -5.5 cm
  [PASS] CB2 kite, mail, run: a calf 0.8 cm through the cloth, as it was -5.5
  [PASS] CB1 kite, mail, back: at most 1 cells of cloth before the shield, 5.4 cm (tick 1); a calf -2.2 cm through the cloth below it; the board gave 0.00 to 0.14 rad; as it was 22 cells, 8.6 cm, calf -5.9 cm
  [PASS] CB2 kite, mail, back: a calf -2.2 cm through the cloth, as it was -5.9
  [PASS] CB1 kite, mail, crouch: at most 1 cells of cloth before the shield, 4.3 cm (tick 0); a calf -inf cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 1 cells, 4.2 cm, calf -inf cm
  [PASS] CB2 kite, mail, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB1 kite, mail, sag: at most 1 cells of cloth before the shield, 5.7 cm (tick 0); a calf -12.3 cm through the cloth below it; the board gave 0.00 to 0.06 rad; as it was 12 cells, 9.0 cm, calf -25.1 cm
  [PASS] CB2 kite, mail, sag: a calf -12.3 cm through the cloth, as it was -25.1
  [FAIL] CB1 kite, mail, roll_ahead: at most 144 cells of cloth before the shield, 14.8 cm (tick 17); a calf -5.7 cm through the cloth below it; the board gave 0.00 to 0.06 rad; as it was 161 cells, 12.8 cm, calf -7.7 cm
  [PASS] CB2 kite, mail, roll_ahead: a calf -5.7 cm through the cloth, as it was -7.7
  [FAIL] CB1 kite, mail, roll_back: at most 127 cells of cloth before the shield, 18.4 cm (tick 14); a calf 16.1 cm through the cloth below it; the board gave 0.00 to 0.08 rad; as it was 158 cells, 19.1 cm, calf 8.1 cm
  [FAIL] CB2 kite, mail, roll_back: a calf 16.1 cm through the cloth, as it was 8.1
  [FAIL] CB1 kite, mail, roll_left: at most 151 cells of cloth before the shield, 14.6 cm (tick 18); a calf 3.1 cm through the cloth below it; the board gave 0.00 to 0.04 rad; as it was 140 cells, 13.8 cm, calf 3.6 cm
  [PASS] CB2 kite, mail, roll_left: a calf 3.1 cm through the cloth, as it was 3.6
  [PASS] CB0 round, short woman: a near body, a cloak, the shield at 'shield_back'
  [PASS] CB1 round, short woman, guard: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -18.3 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 1 cells, 0.5 cm, calf -21.1 cm
  [PASS] CB2 round, short woman, guard: a calf -18.3 cm through the cloth, as it was -21.1
  [PASS] CB1 round, short woman, ease: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -15.7 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 0 cells, 0.0 cm, calf -16.6 cm
  [PASS] CB2 round, short woman, ease: a calf -15.7 cm through the cloth, as it was -16.6
  [PASS] CB1 round, short woman, walk: at most 1 cells of cloth before the shield, 5.1 cm (tick 10); a calf -9.2 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 3 cells, 1.2 cm, calf 4.5 cm
  [PASS] CB2 round, short woman, walk: a calf -9.2 cm through the cloth, as it was 4.5
  [PASS] CB1 round, short woman, run: at most 1 cells of cloth before the shield, 6.3 cm (tick 2); a calf 0.2 cm through the cloth below it; the board gave 0.05 to 0.16 rad; as it was 2 cells, 0.8 cm, calf -3.9 cm
  [PASS] CB2 round, short woman, run: a calf 0.2 cm through the cloth, as it was -3.9
  [PASS] CB1 round, short woman, back: at most 1 cells of cloth before the shield, 3.3 cm (tick 8); a calf 7.5 cm through the cloth below it; the board gave 0.00 to 0.10 rad; as it was 4 cells, 1.5 cm, calf 2.4 cm
  [FAIL] CB2 round, short woman, back: a calf 7.5 cm through the cloth, as it was 2.4
  [PASS] CB1 round, short woman, crouch: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -inf cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 1 cells, 5.2 cm, calf -inf cm
  [PASS] CB2 round, short woman, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB1 round, short woman, sag: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -18.6 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 4 cells, 1.3 cm, calf -21.4 cm
  [PASS] CB2 round, short woman, sag: a calf -18.6 cm through the cloth, as it was -21.4
  [FAIL] CB1 round, short woman, roll_ahead: at most 238 cells of cloth before the shield, 21.5 cm (tick 17); a calf 11.2 cm through the cloth below it; the board gave 0.00 to 0.09 rad; as it was 229 cells, 18.5 cm, calf -6.8 cm
  [FAIL] CB2 round, short woman, roll_ahead: a calf 11.2 cm through the cloth, as it was -6.8
  [FAIL] CB1 round, short woman, roll_back: at most 262 cells of cloth before the shield, 28.1 cm (tick 15); a calf 6.6 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 217 cells, 22.1 cm, calf 10.0 cm
  [PASS] CB2 round, short woman, roll_back: a calf 6.6 cm through the cloth, as it was 10.0
  [FAIL] CB1 round, short woman, roll_left: at most 7 cells of cloth before the shield, 11.1 cm (tick 18); a calf 27.5 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 5 cells, 1.9 cm, calf 8.4 cm
  [FAIL] CB2 round, short woman, roll_left: a calf 27.5 cm through the cloth, as it was 8.4
CLOAK_UNDER_BOARD_SUMMARY: passed=51 failed=13
```

**test_every_script_loads** (rc=0, 141 s)
```
```

**Taken by GT8, 05:52 UTC: test_cloak_under_board, test_cloak_falls, test_cloak_statures, test_every_script_loads.** What is not named here is free.

**test_cloak_falls: only CF7 is red, the walk, in both dresses, and it is the old one of this branch:** 16.9 degrees, last link 1.8 more than the first, hem 121 mm. The same two rows stood at 17 degrees with 105 to 123 mm on cloak, cloak3, cloak5 and cloak9 of 31 December; batch 11 (968a66c2) was green.

**test_cloak_under_board: CB1 and CB2 red in the rolls** (every line above): cloth before the shield in all nine rolls (7 to 262 cells, 7.7 to 28.1 cm), and in four rows a calf goes deeper through the cloth than it did (kite and mail, roll_back 16.1 cm against 8.1; round, short woman, back 7.5 against 2.4 , roll_ahead 11.2 against -6.8 and roll_left 27.5 against 8.4). test_cloak_statures is green.

