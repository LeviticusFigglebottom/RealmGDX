# Result 1231_213109_interface-pointer4-p4_gt4 (part, 21:42 UTC, 1 to come)
- branch: claude/prod-pointer; run on 07ce3e49; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**test_roll_key: two rows red with two other games beside it on a slow box (270 s here, 116 to 143 s elsewhere).** It taps keys in real time, so this is no verdict yet: it runs again alone.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_controls_remap_page | - | PASS | 161 | 3.2 | 0 | - | 07ce3e49 |
| test_roll_key | - | RED (exit 2) | 270 | 4.4 | 0 | - | 07ce3e49 |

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

To come: test_roll_key, again, alone on the box
