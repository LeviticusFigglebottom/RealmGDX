# Result 1225_044526_weapons-slopesP2_gt3 (final, 05:57 UTC, by GT3)
- branch: claude/prod-living-waters @ 9992f37c6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**9992f37c6 compiles; five of six are green:** test_every_script_loads, test_post_rail (7 of 7), test_river_fall, test_settlement_dress, test_yard_animals.

**test_old_jetty: the same three rows of J2 as on 857a8862b, and now it says where he goes.** In cloth, once in the open river at about (-67, 28), he makes for a bank to the south, (-65.9, 38.8) and (-64.3, 36.8), and is brought up on the way: after 60 s he is at (-67.3, -2.7, 32.6) and (-66.0, -2.7, 32.7), under water beside the jetty (which stands at (-64.4, 31.9)). So the nearest bank he picks lies BEHIND the jetty, and the jetty holds him a second time. In plate he picks (-56.5, 24.5) and is ashore after 41.9 s at (-55.0, 28.4), and from the other place in 9.6 s. The way ashore wants the jetty counted as something in the way, or the bank on this side of it taken first.

5 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_old_jetty, test_yard_animals

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 173 | 2.7 | 2 |
| test_old_jetty | **red** | 480 | 3.9 | 1 |
| test_post_rail | PASS | 53 | 3.3 | 2 |
| test_river_fall | PASS | 77 | 3.4 | 2 |
| test_settlement_dress | PASS | 104 | 2.5 | 1 |
| test_yard_animals | PASS | 83 | 3.9 | 2 |

test_old_jetty:
```
  [FAIL] J2 :: 0 kg, under the boards at (-62.5, 30.2), pressed home at (-61.84, -2.19, 30.4): 2.1 m back in three seconds, at (-67.4, 27.9) after 7.8, makes for (-65.9, 38.8), ashore 60.0 s later at (-67.3, -2.7, 32.6)
  [FAIL] J2 :: 0 kg, under the boards at (-61.9, 29.6), pressed home at (-61.58, -2.19, 29.82): 2.8 m back in three seconds, at (-67.6, 29.0) after 6.0, makes for (-64.3, 36.8), ashore 60.0 s later at (-66.0, -2.7, 32.7)
  [FAIL] J2 :: 45 kg, under the boards at (-62.5, 30.2), pressed home at (-61.84, -2.19, 30.4): 1.6 m back in three seconds, at (-63.2, 29.7) after 8.0, makes for (-56.5, 24.5), ashore 41.9 s later at (-55.0, 0.0, 28.4)
```
