# Result 1225_041217_weapons-slopesR7_gt10 (complete, by GT10)
- branch: claude/prod-living-waters @ 95cba247; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 04:13 UTC: test_river_fall, test_old_jetty.** What is not named here is free.

**test_river_fall is green, 15 of 15, for the first time:** no low face in the river (13 on R1 to R3), and the height a swimmer is told is the drawn one everywhere (58 places off on dea499f4).
test_region_callers was not asked for; it runs here as well (80 s), because the rapid has changed three times since its green on f1009be8.

test_region_callers is green too, 18 of 18, on this same sha: the eye, the swimmer and the queries agree.

**test_old_jetty, 6 of 9. J3 bites now: without the stoop 2 of the 5 places keep him longer than 10 s, so it is the stoop that frees him.** Left is J2, the way ashore after he has come back from under the boards:
| from | without weight | with 45 kg |
|---|---|---|
| (-62.5, 30.2) | at (-67.4, 27.9) after 7.8 s, then not ashore in 60 s | at (-63.2, 29.7) after 8.0 s, ashore after 41.9 s |
| (-61.9, 29.6) | at (-67.6, 29.0) after 6.0 s, then not ashore in 60 s (6.9 s on dea499f4) | at (-67.6, 28.9) after 3.2 s, ashore after 9.6 s |
So he does get out from under, to the same spot west of the jetty, x -67.5, z 28 to 29; from there the man of 45 kg walks ashore and the light one never does. Look there at what a light swimmer meets (he floats higher: the deck's edge, or a bank he cannot climb out at).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_river_fall | 95cba247 | pass | 82 | 3.5 | 0 |
| test_old_jetty [--fixed-fps 60] | 95cba247 | **FAIL** rc=1 | 337 | 4.1 | 0 |
| test_region_callers | 95cba247 | pass | 52 | 3.8 | 0 |

**test_old_jetty [--fixed-fps 60]** @ 95cba247 (rc=1, 337 s)
```
  [FAIL] J2 :: 0 kg, under the boards at (-62.5, 30.2), pressed home at (-61.84, -2.19, 30.4): 2.1 m back in three seconds, at (-67.4, 27.9) after 7.8, ashore 60.0 s later
  [FAIL] J2 :: 0 kg, under the boards at (-61.9, 29.6), pressed home at (-61.58, -2.19, 29.82): 2.8 m back in three seconds, at (-67.6, 29.0) after 6.0, ashore 60.0 s later
  [FAIL] J2 :: 45 kg, under the boards at (-62.5, 30.2), pressed home at (-61.84, -2.19, 30.4): 1.6 m back in three seconds, at (-63.2, 29.7) after 8.0, ashore 41.9 s later
SUMMARY test_old_jetty: 3 failed
```
