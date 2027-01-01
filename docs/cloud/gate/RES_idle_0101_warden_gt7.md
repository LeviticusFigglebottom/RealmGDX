# RES idle_0101_warden_gt7
- **in work, 1 to go**, GT7, 2027-01-01 18:32 UTC. claude/cloud-z-p4-2b c8fdc7b2d. GT7's own question while the queue is empty: in test_life_regard he becomes a Warden in one run and not in the next (RG4, RG5, RG6; RES_idle_0101_regard-RG7_gt7). Which step at the hall fails?
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**The step that fails is the first: the hall's card does not open.** In run 1 he stood at (10.77, -27.34), 1.0 m from the hall's door, pressed E, and no card came; he was not raised to rank 1, and that is why RG3 ("joined") is red too. At the next visit, at (10.52, -27.30), the card opened at once and he was raised to Warden, step by step. So RG3, and RG4 to RG6, each hang on one press of E at that door. Run 2 prints what the key finds there.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_life_regard -- how he becomes a Warden, run 1 | c8fdc7b2d | pass | 186 | 4.9 | 0 |
