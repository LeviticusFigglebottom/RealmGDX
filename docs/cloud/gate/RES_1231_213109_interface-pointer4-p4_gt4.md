# Result 1231_213109_interface-pointer4-p4_gt4 (FINAL)
- branch: claude/prod-pointer; run on 07ce3e49; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 0

**test_roll_key: GREEN, 13 of 13, alone on the box (199 s).** The RED in the table below is its first run, with two other games beside it: both RL3 rows failed there by the frame rate of a loaded box, not by the roll.
Read from the code: the two reds are RL3, the new "three frames, the hitch, three frames". Each drawn frame now counts for at most 0.067 s towards ROLL_TAP_S = 0.2, so six frames stay a tap only where a frame takes less than about 33 ms on the mean (the hitch's own counted at 0.067, less still). A box that draws slower than that fails RL3 by the test's own clock, whatever the roll does. Drawing at a fixed 60 for RL3, as RL2 does, would take the box out of it.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_controls_remap_page | - | PASS | 161 | 3.2 | 0 | - | 07ce3e49 |
| test_roll_key | - | RED (exit 2) | 270 | 4.4 | 0 | - | 07ce3e49 |
| test_roll_key, again, alone on the box | - | PASS | 199 | 4.5 | 0 | - | 07ce3e49 |

test_roll_key, the failing lines:
```
  FAIL: RL3 standing: a tap over a hitch of 250 ms rolls (6 frames)
  FAIL: RL3 walking: a tap over a hitch of 250 ms rolls (6 frames)
ROLL_KEY_SUMMARY: passed=11 failed=2 cut=0
```

test_roll_key, the lines asked for:
```
  PASS: the game took text size 1.75 (HUD orchestrator, HUD, hub: [1.75, 1.75, 1.75])
  PASS: RL2 as fast as it draws, standing: Shift tapped, he rolls (2 frames)
  PASS: RL2 as fast as it draws, walking: Shift tapped, he rolls (5 frames)
  PASS: RL2 as fast as it draws: Shift held, he runs and lets go without a roll (true, false, 9 frames)
  PASS: RL2 at 60 frames a second, standing: Shift tapped, he rolls (4 frames)
  PASS: RL2 at 60 frames a second, walking: Shift tapped, he rolls (2 frames)
  PASS: RL2 at 60 frames a second: Shift held, he runs and lets go without a roll (true, false, 3 frames)
  PASS: RL2 at 15 frames a second, standing: Shift tapped, he rolls (2 frames)
  PASS: RL2 at 15 frames a second, walking: Shift tapped, he rolls (2 frames)
  PASS: RL2 at 15 frames a second: Shift held, he runs and lets go without a roll (true, false, 9 frames)
  FAIL: RL3 standing: a tap over a hitch of 250 ms rolls (6 frames)
  FAIL: RL3 walking: a tap over a hitch of 250 ms rolls (6 frames)
  PASS: RL1 where the run is a switch, Alt rolls and Shift does not
```

test_roll_key, again, alone on the box, the lines asked for:
```
  PASS: the game took text size 1.75 (HUD orchestrator, HUD, hub: [1.75, 1.75, 1.75])
  PASS: RL2 as fast as it draws, standing: Shift tapped, he rolls (4 frames)
  PASS: RL2 as fast as it draws, walking: Shift tapped, he rolls (4 frames)
  PASS: RL2 as fast as it draws: Shift held, he runs and lets go without a roll (true, false, 21 frames)
  PASS: RL2 at 60 frames a second, standing: Shift tapped, he rolls (2 frames)
  PASS: RL2 at 60 frames a second, walking: Shift tapped, he rolls (5 frames)
  PASS: RL2 at 60 frames a second: Shift held, he runs and lets go without a roll (true, false, 5 frames)
  PASS: RL2 at 15 frames a second, standing: Shift tapped, he rolls (3 frames)
  PASS: RL2 at 15 frames a second, walking: Shift tapped, he rolls (2 frames)
  PASS: RL2 at 15 frames a second: Shift held, he runs and lets go without a roll (true, false, 9 frames)
  PASS: RL3 standing: a tap over a hitch of 250 ms rolls (6 frames)
  PASS: RL3 walking: a tap over a hitch of 250 ms rolls (6 frames)
  PASS: RL1 where the run is a switch, Alt rolls and Shift does not
```
