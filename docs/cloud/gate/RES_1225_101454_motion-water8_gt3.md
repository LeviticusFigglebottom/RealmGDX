# Result 1225_101454_motion-water8_gt3 (final, 10:27 UTC, by GT3)
- branch: claude/prod-motion-water @ c2766f794; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_n_water_e2e

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_n_water_e2e | **red** | 512 | 4.7 | 1 |

test_n_water_e2e:
```
  [FAIL] SWIM :: held under, the swimmer is warned, chokes while his head is down, and coughs when it is up -- gasps=0 toasts=["There\'s your skiff, tied at the jetty head. Bring her back to the jetty and you\'ll have your deposit again.", "Your lungs burn. Swim up!", "You are going under! Get to the bank!"]
  [FAIL] SWIM :: up in time he has lost health and is on his way -- hp 100.0 -> 0.0
```
