# Result 0101_054401_motion-cloak13-p4_gt8 (part, 3 to come, 05:58 UTC, by GT8)
- branch: claude/prod-motion-board-p4@7d94d2f1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_cloak_falls | **FAIL** | 1 | 56 | 0 | 0 |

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

**Taken by GT8, 05:52 UTC: test_cloak_under_board, test_cloak_falls, test_cloak_statures, test_every_script_loads.** What is not named here is free.

