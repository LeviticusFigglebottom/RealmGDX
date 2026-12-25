# Result 1225_033908_weapons-slopesR6_gt10 (complete, by GT10)
- branch: claude/prod-living-waters @ dea499f4; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 03:40 UTC: test_river_fall, test_old_jetty.** What is not named here is free.

**test_river_fall, 13 of 15 (89d9a222: 12 of 14, GT4).** Green: no low face (F, as on 89d9a222). The edges over lower ground are still 30; that row is green now because it is judged against the channel as it was, which had 29. **Left is one thing, told twice: at 58 of the 3017 places in Belorgard's upper channel the swimmer is told another height than is drawn, 8.5 cm at the worst;** everywhere else in the river (98542 places) the two are one.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_river_fall | dea499f4 | **FAIL** rc=1 | 112 | 3.5 | 0 |
| test_old_jetty [--fixed-fps 60] | dea499f4 | **FAIL** rc=1 | 291 | 4.0 | 0 |

**test_river_fall** @ dea499f4 (rc=1, 112 s)
```
FAIL O in Belorgard's upper channel 3017 places, 58 of them told another height
FAIL O 101559 places in the river: the pager's height is the sheet's at all but 58 (worst 0.0853 m)
SUMMARY test_river_fall: 15 checks, 2 failed
```

**test_old_jetty [--fixed-fps 60]** @ dea499f4 (rc=1, 291 s)
```
  [FAIL] J2 :: 0 kg, under the boards at (-62.5, 30.2), pressed home at (-61.84, -2.19, 30.4): 2.1 m back in three seconds, ashore 60.0 s later
  [FAIL] J2 :: 45 kg, under the boards at (-62.5, 30.2), pressed home at (-61.84, -2.19, 30.4): 1.6 m back in three seconds, ashore 41.8 s later
  [FAIL] J3 :: (fault) without the stoop he comes 2.10 m at most, whichever way he goes
SUMMARY test_old_jetty: 3 failed
```
