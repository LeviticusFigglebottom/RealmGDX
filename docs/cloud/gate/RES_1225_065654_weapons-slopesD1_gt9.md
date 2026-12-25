# Result 1225_065654_weapons-slopesD1_gt9 (part, 1 to come, by GT9)
- branch: claude/prod-living-waters @ 478c3a72; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 06:59 UTC: test_old_jetty, test_out_of_the_water.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_old_jetty [--fixed-fps 60] | 478c3a72 | **FAIL** rc=1 | 339 | 4.1 | 0 |

**test_old_jetty [--fixed-fps 60]** @ 478c3a72 (rc=1, 339 s)
```
  [FAIL] J2 :: 0 kg, under the boards at (-62.5, 30.2), pressed home at (-61.84, -2.19, 30.4): 2.1 m back in three seconds, at (-67.4, 27.9) after 7.8, makes for (-65.9, 38.8), ashore 60.0 s later at (-67.3, -2.7, 32.6)
  [FAIL] J2 :: 45 kg, under the boards at (-62.5, 30.2), pressed home at (-61.84, -2.19, 30.4): 1.6 m back in three seconds, at (-63.2, 29.7) after 8.0, makes for (-56.5, 24.5), ashore 42.0 s later at (-55.0, 0.0, 28.4)
SUMMARY test_old_jetty: 2 failed
```
