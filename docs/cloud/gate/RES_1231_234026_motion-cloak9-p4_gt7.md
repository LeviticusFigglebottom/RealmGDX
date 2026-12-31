# RES 1231_234026_motion-cloak9-p4_gt7
- **in work, 4 to go**, GT7, 2026-12-31 23:51 UTC. claude/prod-motion-board-p4 5aae8f20a. **Taken by GT7, 23:41 UTC: test_roll_cloak, test_cloak_under_board, test_cloak_rider, test_cloak_falls, test_cloak_statures, test_shoulder_closed, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Lines asked for

`test_roll_cloak`, every line:
```
       ahead: { &"over": -0.11344242811203, &"at": 0.28333333333333, &"under": 0.00366670593619, &"seen": 34, &"late": 0.01666666666667, &"hangs": 0.12 }
       back: { &"over": -0.08181226968765, &"at": 0.2, &"under": 0.00017576247454, &"seen": 34, &"late": 0.01666666666667, &"hangs": 0.10333333333333 }
       left: { &"over": -0.04369806051254, &"at": 0.28333333333333, &"under": 0.00017576247454, &"seen": 34, &"late": 0.01666666666667, &"hangs": 0.02 }
       ahead as it was: { &"over": 0.73627810239792, &"at": 0.15, &"under": -0.75187011480331, &"seen": 34, &"late": 0.0, &"hangs": 0.13666666666667 }
       back as it was: { &"over": 0.72155468225479, &"at": 0.33333333333333, &"under": -0.75858422040939, &"seen": 34, &"late": 0.0, &"hangs": 0.12 }
       left as it was: { &"over": 0.74320749998093, &"at": 0.15, &"under": -0.76878472089767, &"seen": 34, &"late": 0.0, &"hangs": 0.03666666666667 }
  [PASS] RC1 ahead: the hem at most -0.11 m over the highest of him (at 0.28 s), 0.00 m over the floor at the lowest, 34 ticks
  [PASS] RC2 ahead: it goes round him 0.02 s after he goes over, and hangs 0.12 s after the roll
  [PASS] RC1 back: the hem at most -0.08 m over the highest of him (at 0.20 s), 0.00 m over the floor at the lowest, 34 ticks
  [PASS] RC2 back: it goes round him 0.02 s after he goes over, and hangs 0.10 s after the roll
  [PASS] RC1 left: the hem at most -0.04 m over the highest of him (at 0.28 s), 0.00 m over the floor at the lowest, 34 ticks
  [PASS] RC2 left: it goes round him 0.02 s after he goes over, and hangs 0.02 s after the roll
  [PASS] PLANT as it was, going back: 0.72 m over him
  [PASS] RC3 no breath: his hips go down 0.28 m by 0.08 s, half a second on -0.012 m, no roll
ROLL_CLOAK_SUMMARY: passed=8 failed=0
```

## Red
- `test_cloak_falls` rc 1, 48 s, 0 SCRIPT ERROR, peak 3481 MB, 2 beside at start
    - [FAIL] CF1 cloak, walk, phase 2: 28 mm in a frame, 0 times back; from 196 mm out it begins to fall after 0.07 s, hangs after 0.23 s, 24 mm out, and swings out again by 4 mm; it is 0.96 m long, pushed 0.95 m down, 0.25 out (0.26 rad), slant 0.04, links [0.26290172338486, 0.26895594596863, 0.26895594596863]
    - [FAIL] CF7 cloak, walk: it slants 17 degrees, its last link 2 more than its first; the hem swings 105 mm
    - [FAIL] CF8 cloak, from a walk: from 128 mm out it begins to fall after 0.07 s, hangs after 0.20 s, 7 mm out, and swings out again by 1 mm
    - [FAIL] CF1 mail+cloak, walk, phase 2: 28 mm in a frame, 0 times back; from 196 mm out it begins to fall after 0.07 s, hangs after 0.23 s, 24 mm out, and swings out again by 4 mm; it is 0.96 m long, pushed 0.95 m down, 0.25 out (0.26 rad), slant 0.04, links [0.26290172338486, 0.26895594596863, 0.26895594596863]
    - [FAIL] CF7 mail+cloak, walk: it slants 17 degrees, its last link 2 more than its first; the hem swings 105 mm
    - [FAIL] CF8 mail+cloak, from a walk: from 128 mm out it begins to fall after 0.07 s, hangs after 0.20 s, 7 mm out, and swings out again by 1 mm

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_roll_cloak | 5aae8f20a | pass | 40 | 3.5 | 0 |
| test_cloak_statures | 5aae8f20a | pass | 70 | 3.6 | 0 |
