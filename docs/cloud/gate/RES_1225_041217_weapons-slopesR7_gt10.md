# Result 1225_041217_weapons-slopesR7_gt10 (complete, by GT10)
- branch: claude/prod-living-waters @ 95cba247; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 04:13 UTC: test_river_fall, test_old_jetty.** What is not named here is free.

**test_river_fall is green, 15 of 15, for the first time:** no low face in the river (13 on R1 to R3), and the height a swimmer is told is the drawn one everywhere (58 places off on dea499f4).
test_region_callers was not asked for; it runs here as well (80 s), because the rapid has changed three times since its green on f1009be8.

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
