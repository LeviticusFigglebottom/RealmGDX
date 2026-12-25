# Result 1225_071452_weapons-slopesD2_gt10 (complete, by GT10)
- branch: claude/prod-living-waters @ 4507ce3b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 07:16 UTC: test_old_jetty.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_old_jetty [--fixed-fps 60] | 4507ce3b | **FAIL** rc=1 | 389 | 4.1 | 0 |

**test_old_jetty [--fixed-fps 60]** @ 4507ce3b (rc=1, 389 s)
```
  [FAIL] J2 :: 45 kg, under the boards at (-62.5, 30.2), pressed home at (-61.84, -2.19, 30.4): 1.6 m back in three seconds, at (-63.2, 29.7) after 8.0, ashore by the open corner 68.0 s later at (-63.2, -2.5, 30.8)
  [FAIL] J2 :: 45 kg, under the boards at (-61.9, 29.6), pressed home at (-61.92, -2.5, 29.66): 0.0 m back in three seconds, at (-62.0, 29.7) after 8.0, ashore by the open corner 68.0 s later at (-63.8, -3.0, 29.7)
SUMMARY test_old_jetty: 2 failed
```
