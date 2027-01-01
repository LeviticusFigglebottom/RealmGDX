# RES 1231_200538_motion-cloak5-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 11:10 UTC. claude/prod-motion-cloak-p4 37ec3b042. **Taken by GT7, 20:07 UTC: test_cloak_falls, test_cloak_statures.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
- `test_cloak_falls` rc 1, 52 s, 0 SCRIPT ERROR, peak 3480 MB, 1 beside at start
    - [FAIL] CF1 cloak, walk, phase 2: 31 mm in a frame, 5 times back; ; it is 0.96 m long, pushed 0.94 m down, 0.26 out (0.27 rad), slant 0.07, links [0.29574090242386, 0.28289747238159, 0.28289750218391]
    - [FAIL] CF7 cloak, walk: it slants 17 degrees, its last link 2 more than its first; the hem swings 123 mm
    - [FAIL] CF8 cloak, from a walk: from 98 mm out it begins to fall after 0.05 s, hangs after 0.15 s, 7 mm out, and swings out again by 3 mm
    - [FAIL] CF1 mail+cloak, walk, phase 2: 31 mm in a frame, 5 times back; ; it is 0.96 m long, pushed 0.94 m down, 0.26 out (0.27 rad), slant 0.07, links [0.29574090242386, 0.28289747238159, 0.28289750218391]
    - [FAIL] CF7 mail+cloak, walk: it slants 17 degrees, its last link 2 more than its first; the hem swings 123 mm
    - [FAIL] CF8 mail+cloak, from a walk: from 98 mm out it begins to fall after 0.05 s, hangs after 0.15 s, 7 mm out, and swings out again by 3 mm

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_cloak_statures | 37ec3b042 | pass | 78 | 3.6 | 0 |
