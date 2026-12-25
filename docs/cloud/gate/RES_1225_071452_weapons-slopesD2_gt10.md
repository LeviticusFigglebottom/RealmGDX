# Result 1225_071452_weapons-slopesD2_gt10 (complete, by GT10)
- branch: claude/prod-living-waters @ 4507ce3b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 07:16 UTC: test_old_jetty.** What is not named here is free.

**test_old_jetty on 4507ce3b: the light swimmer is out, the one with 45 kg is not.**

| from under the boards | 478c3a72 (GT9) | 4507ce3b |
|---|---|---|
| 0 kg, (-62.5, 30.2) | not in 60 s, ends at (-67.3, -2.7, 32.6) | **ashore by the open corner in 6.6 s** |
| 0 kg, (-61.9, 29.6) | 19.8 s | **6.2 s** |
| 45 kg, (-62.5, 30.2) | 42.0 s | **not in 68 s**, ends at (-63.2, -2.5, 30.8) |
| 45 kg, (-61.9, 29.6) | 9.5 s | **not in 68 s**, ends at (-63.8, -3.0, 29.7) |

The test asks him another way out now (the open corner), so the two columns are not the same swim. With 45 kg he gets almost nowhere in 68 s: he ends 1.1 and 1.8 m from where he set out, and deeper. J0, J1 (2.5 s at the longest) and J3's plant are green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_old_jetty [--fixed-fps 60] | 4507ce3b | **FAIL** rc=1 | 389 | 4.1 | 0 |

**test_old_jetty [--fixed-fps 60]** @ 4507ce3b (rc=1, 389 s)
```
  [FAIL] J2 :: 45 kg, under the boards at (-62.5, 30.2), pressed home at (-61.84, -2.19, 30.4): 1.6 m back in three seconds, at (-63.2, 29.7) after 8.0, ashore by the open corner 68.0 s later at (-63.2, -2.5, 30.8)
  [FAIL] J2 :: 45 kg, under the boards at (-61.9, 29.6), pressed home at (-61.92, -2.5, 29.66): 0.0 m back in three seconds, at (-62.0, 29.7) after 8.0, ashore by the open corner 68.0 s later at (-63.8, -3.0, 29.7)
SUMMARY test_old_jetty: 2 failed
```
