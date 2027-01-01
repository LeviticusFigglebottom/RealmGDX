# RES 0101_120311_weapons-tools2-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 12:19 UTC. claude/prod-weapons-waster-p4 736a9d5aa. **Taken by GT7, 12:05 UTC: test_practice_arms, test_hand_grip.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**All racks are right now: PA1 to PA4 are green, the bucklers too.** Red is only PA5, "hangs by its handle", for pail, lantern and basket: each lies with its middle in the fist instead of hanging from it. It reaches 14, 8 and 18 cm above the fist (allowed 5) and as far below (asked: more than 30). The handle itself is near enough, 9 to 12 mm.

## Red
- `test_practice_arms` rc 1, 60 s, 0 SCRIPT ERROR, peak 3669 MB, 1 beside at start
    - [FAIL] PA5 pail hangs by its handle :: the nearest 0.010 m from the fist, from -0.14 to 0.14 m
    - [FAIL] PA5 lantern hangs by its handle :: the nearest 0.009 m from the fist, from -0.08 to 0.08 m
    - [FAIL] PA5 basket hangs by its handle :: the nearest 0.012 m from the fist, from -0.18 to 0.18 m
    - test_practice_arms: FAIL (3 failed)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_hand_grip | 736a9d5aa | pass | 52 | 3.6 | 0 |
