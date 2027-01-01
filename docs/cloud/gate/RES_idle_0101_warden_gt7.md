# RES idle_0101_warden_gt7
- **in work, 2 to go**, GT7, 2027-01-01 18:54 UTC. claude/cloud-z-p4-2b c8fdc7b2d. GT7's own question while the queue is empty: in test_life_regard he becomes a Warden in one run and not in the next (RG4, RG5, RG6; RES_idle_0101_regard-RG7_gt7). Which step at the hall fails?
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **4 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**The step that fails is the first, the hall's card, and it is no chance of the moment.** At some visits he stands 1.0 m from the hall's door and there is no prompt and no card: E does nothing, nor 60 frames later, nor a second time. At (10.77, -27.34) so in run 1 (first visit) and in run 2 (both visits); at (10.52, -27.30), run 1's second visit, the card opened at once and he was raised to Warden step by step. So RG3 (joined), and RG4 to RG6 (Warden), each hang on whether the door answers.
By the key's own rule (InteractPick) a fixed thing 1 m off is his from any side, so something keeps the door from being offered or picked. Runs 3 and 4 print the candidates, the pick and the gate of a fight.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_life_regard -- how he becomes a Warden, run 1 | c8fdc7b2d | pass | 186 | 4.9 | 0 |
| test_life_regard -- how he becomes a Warden, run 2 | c8fdc7b2d | pass | 200 | 5.1 | 0 |
| test_life_regard -- what the key finds at the hall, run 3 | c8fdc7b2d | pass | 131 | 4.8 | 0 |
| test_life_regard -- what the key finds at the hall, run 4 | c8fdc7b2d | pass | 129 | 4.8 | 0 |
