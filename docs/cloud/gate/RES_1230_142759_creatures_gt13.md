# Result 1230_142759_creatures_gt13 (finished, 14:30 UTC, by GT13)
- branch: claude/prod-creatures-b13 @ 47e77067ec; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 14:28 UTC: test_wild_arts.** What is not named here is free.
- **0 pass, 1 not, 0 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 0


- **test_wild_arts WA2, two rows, one cause: he DOES come round behind him now, the test's circle is a few centimetres too small.** It counts only who is within 6.0 m of the hero. By the trail it prints, the third outlaw goes round at 6.26, 6.22, 6.17, 6.12, 6.14 m and stands at the end 6.06 m off, 2.23 rad from the hero's facing, and more than 2.0 is asked for. So nobody is ever counted and it says 0.00. The second goes round the other side and ends 8.3 m off, at 2.22 rad. The planted row fails only because it is compared with that 0.00.
  Either let the test count up to 7 m, or let them come in closer, if behind him they are meant to be in reach of a blow: that is yours to say. In the last seconds both stand still there, 'idle'.

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_wild_arts | 47e77067ec | **red** | 43 | 3.1 | 1 | 0 |

### test_wild_arts
```
FAIL WA2 one of them comes round behind him (0.00 rad off his facing; from him: idle 5.4 -8.4, idle 2.9 -7.9, idle -2.6 -5.7 | idle 5.4 -8.4, idle 4.9 -6.9, idle -4.4 -4.4 | idle 5.4 -8.4, idle 4.9 -6.9, idle -4.4 -4.4 | idle 5.4 -8.4, idle 6.5 -5.4, idle -5.6 -2.6 | idle 5.4 -8.4, idle 6.5 -5.4, idle -5.6 -2.6 | idle 5.4 -8.4, idle 7.6 -3.5, idle -6.1 -0.5 | idle 5.4 -8.4, idle 7.6 -3.5, idle -6.
FAIL WA2 planted: without their art nobody is hidden, nobody comes round so far (2.48)
WILD ARTS: FAILED (27 passed, 2 failed)
```
