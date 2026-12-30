# RES 1230_164035_creatures_gt7
- **FINAL**, GT7, 2026-12-30 17:46 UTC. claude/prod-creatures-measure b10cc6906. **Taken by GT7, 16:41 UTC: test_measure_fight_d.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**Measures, not reds**: the tool marks every line FAIL so that it is shown. 8 fights a line, on b10cc6906, `--fixed-fps 60`.

| foe | player | won | lost | out of time | seconds, median | health left, median | blows taken, mean |
|---|---|---|---|---|---|---|---|
| vrykolakas | new | 8 | 0 | 0 | 8.5 | 47.5 | 1.8 |
| vrykolakas | careless | 5 | 3 | 0 | 7.5 | 13 | 2.1 |
| vrykolakas | skilled | 8 | 0 | 0 | 8.5 | 99 | 0.2 |

```
FAIL MEASURE wild:vrykolakas new: { "win": 8 } | win of 1 16s hp67 hit6 took1 swings7; win of 1 13s hp45 hit6 took2 swings6; win of 1 8s hp47 hit6 took2 swings3; win of 1 8s hp45 hit6 took2 swings3; win of 1 8s hp71 hit6 took1 swings4; win of 1 10s hp43 hit6 took2 swings4; win of 1 9s hp48 hit6 took2 swings4; win of 1 8s hp48 hit5 took2 swings3
FAIL MEASURE wild:vrykolakas careless: { "win": 5, "loss": 3 } | win of 1 7s hp33 hit5 took2 swings3; loss of 1 8s hp0 hit4 took2 swings3; loss of 1 8s hp0 hit4 took2 swings3; loss of 1 8s hp0 hit4 took2 swings3; win of 1 7s hp31 hit5 took2 swings3; win of 1 7s hp32 hit5 took2 swings3; win of 1 8s hp7 hit5 took3 swings3; win of 1 7s hp19 hit5 took2 swings3
FAIL MEASURE wild:vrykolakas skilled: { "win": 8 } | win of 1 10s hp99 hit4 took0 swings3; win of 1 8s hp100 hit3 took0 swings3; win of 1 12s hp71 hit6 took1 swings5; win of 1 7s hp99 hit4 took0 swings3; win of 1 9s hp72 hit4 took1 swings3; win of 1 6s hp100 hit3 took0 swings2; win of 1 12s hp96 hit6 took0 swings5; win of 1 8s hp100 hit3 took0 swings3
```

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_measure_fight_d | b10cc6906 | pass | 271 | 4.6 | 0 |
