# RES 1230_162603_creatures_gt7
- **FINAL**, GT7, 2026-12-30 17:29 UTC. claude/prod-creatures-measure 5585f6f85. **Taken by GT7, 16:26 UTC: test_measure_fight_a, test_measure_fight_c.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**Measures, not reds**: the tool marks every line FAIL so that it is shown. 8 fights a line, on 5585f6f85, `--fixed-fps 60`.

| foe | player | won | lost | out of time | seconds, median | health left, median | blows taken, mean |
|---|---|---|---|---|---|---|---|
| harpy_flock | new | 7 | 0 | 1 | 23 | 77.5 | 2.5 |
| harpy_flock | careless | 7 | 1 | 0 | 10.5 | 50 | 3.2 |
| harpy_flock | skilled | 8 | 0 | 0 | 17 | 71 | 2.1 |
| dust_devil | new | 8 | 0 | 0 | 16.5 | 42 | 2.6 |
| dust_devil | careless | 2 | 6 | 0 | 13 | 0 | 3.9 |
| dust_devil | skilled | 8 | 0 | 0 | 14.5 | 81 | 0.8 |
| bone_coyote | new | 6 | 2 | 0 | 9.5 | 46 | 3.0 |
| bone_coyote | careless | 2 | 6 | 0 | 10 | 0 | 3.8 |
| bone_coyote | skilled | 8 | 0 | 0 | 11.5 | 63.5 | 1.8 |

```
FAIL MEASURE wild:harpy_flock new: { "win": 7, "timeout": 1 } | win of 2 8s hp85 hit6 took1 swings4; win of 3 34s hp29 hit7 took5 swings11; timeout of 4 100s hp15 hit9 took6 swings13; win of 2 11s hp71 hit6 took2 swings6; win of 3 25s hp84 hit7 took1 swings6; win of 4 19s hp28 hit12 took5 swings14; win of 2 22s hp100 hit4 took0 swings2; win of 3 24s hp99 hit7 took0 swings8
FAIL MEASURE wild:harpy_flock careless: { "win": 7, "loss": 1 } | win of 2 6s hp86 hit6 took1 swings2; win of 3 29s hp21 hit8 took5 swings9; win of 4 14s hp29 hit11 took5 swings7; win of 2 7s hp85 hit6 took1 swings4; win of 3 9s hp64 hit7 took2 swings2; loss of 4 15s hp0 hit4 took7 swings8; win of 2 8s hp77 hit6 took1 swings3; win of 3 12s hp36 hit9 took4 swings8
FAIL MEASURE wild:harpy_flock skilled: { "win": 8 } | win of 2 8s hp99 hit4 took0 swings2; win of 3 34s hp14 hit6 took6 swings10; win of 4 41s hp41 hit10 took4 swings16; win of 2 22s hp99 hit4 took0 swings4; win of 3 10s hp99 hit6 took0 swings5; win of 4 28s hp57 hit9 took3 swings9; win of 2 9s hp85 hit6 took1 swings4; win of 3 12s hp57 hit9 took3 swings7
FAIL MEASURE wild:dust_devil new: { "win": 8 } | win of 1 16s hp42 hit12 took3 swings8; win of 1 17s hp41 hit12 took3 swings8; win of 1 18s hp56 hit12 took2 swings9; win of 1 16s hp42 hit11 took3 swings8; win of 1 16s hp40 hit12 took3 swings8; win of 1 18s hp57 hit12 took2 swings9; win of 1 16s hp42 hit12 took3 swings8; win of 1 20s hp57 hit12 took2 swings9
FAIL MEASURE wild:dust_devil careless: { "loss": 6, "win": 2 } | loss of 1 11s hp0 hit8 took3 swings5; win of 1 13s hp24 hit11 took4 swings5; loss of 1 13s hp0 hit9 took4 swings6; win of 1 13s hp13 hit11 took4 swings5; loss of 1 14s hp0 hit10 took4 swings7; loss of 1 12s hp0 hit7 took4 swings5; loss of 1 14s hp0 hit7 took4 swings6; loss of 1 14s hp0 hit9 took4 swings7
FAIL MEASURE wild:dust_devil skilled: { "win": 8 } | win of 1 15s hp81 hit8 took1 swings6; win of 1 14s hp81 hit8 took1 swings5; win of 1 13s hp99 hit8 took0 swings5; win of 1 20s hp79 hit9 took1 swings10; win of 1 13s hp100 hit8 took0 swings5; win of 1 13s hp99 hit8 took0 swings5; win of 1 19s hp60 hit12 took2 swings9; win of 1 15s hp80 hit9 took1 swings6
FAIL MEASURE wild:bone_coyote new: { "win": 6, "loss": 2 } | win of 1 8s hp83 hit5 took1 swings3; win of 2 15s hp10 hit11 took5 swings6; win of 1 8s hp47 hit6 took3 swings3; win of 2 15s hp81 hit10 took1 swings5; win of 1 8s hp45 hit6 took3 swings4; loss of 2 12s hp0 hit11 took5 swings6; win of 1 8s hp83 hit5 took1 swings2; loss of 2 11s hp0 hit9 took5 swings6
FAIL MEASURE wild:bone_coyote careless: { "win": 2, "loss": 6 } | win of 1 9s hp23 hit5 took3 swings4; loss of 2 11s hp0 hit3 took4 swings6; loss of 1 12s hp0 hit5 took5 swings6; loss of 2 10s hp0 hit2 took5 swings6; loss of 1 10s hp0 hit5 took4 swings5; loss of 2 11s hp0 hit6 took3 swings6; win of 1 7s hp53 hit5 took2 swings3; loss of 2 9s hp0 hit5 took4 swings5
FAIL MEASURE wild:bone_coyote skilled: { "win": 8 } | win of 1 9s hp100 hit4 took0 swings2; win of 2 22s hp27 hit10 took4 swings12; win of 1 8s hp47 hit6 took3 swings3; win of 2 15s hp64 hit9 took2 swings6; win of 1 7s hp63 hit5 took2 swings3; win of 2 16s hp100 hit8 took0 swings4; win of 1 9s hp100 hit4 took0 swings2; win of 2 14s hp47 hit10 took3 swings6
```

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_measure_fight_a | 5585f6f85 | pass | 702 | 4.8 | 0 |
| test_measure_fight_c | 5585f6f85 | pass | 331 | 4.7 | 0 |
