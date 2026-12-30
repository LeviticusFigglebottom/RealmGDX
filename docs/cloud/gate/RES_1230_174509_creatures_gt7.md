# RES 1230_174509_creatures_gt7
- **FINAL**, GT7, 2026-12-30 18:01 UTC. claude/prod-creatures-measure a0117683f. **Taken by GT7, 17:46 UTC: test_measure_fight_d.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**Measures, not reds**: the tool marks every line FAIL so that it is shown. 8 fights a line, on a0117683f, `--fixed-fps 60`.

| foe | player | won | lost | out of time | seconds, median | health left, median | blows taken, mean |
|---|---|---|---|---|---|---|---|
| vrykolakas | new | 8 | 0 | 0 | 10 | 39 | 2.0 |
| vrykolakas | careless | 0 | 8 | 0 | 8 | 0 | 2.0 |
| vrykolakas | skilled | 8 | 0 | 0 | 9.5 | 98.5 | 0.2 |

```
FAIL MEASURE wild:vrykolakas new: { "win": 8 } | win of 1 18s hp62 hit7 took1 swings9; win of 1 12s hp38 hit7 took2 swings5; win of 1 12s hp39 hit7 took2 swings5; win of 1 9s hp39 hit7 took2 swings4; win of 1 10s hp40 hit7 took2 swings4; win of 1 10s hp37 hit7 took2 swings4; win of 1 9s hp42 hit7 took2 swings4; win of 1 9s hp13 hit7 took3 swings4
FAIL MEASURE wild:vrykolakas careless: { "loss": 8 } | loss of 1 8s hp0 hit4 took2 swings3; loss of 1 8s hp0 hit5 took2 swings3; loss of 1 8s hp0 hit4 took2 swings3; loss of 1 8s hp0 hit5 took2 swings3; loss of 1 7s hp0 hit5 took2 swings3; loss of 1 7s hp0 hit5 took2 swings3; loss of 1 8s hp0 hit5 took2 swings3; loss of 1 8s hp0 hit4 took2 swings3
FAIL MEASURE wild:vrykolakas skilled: { "win": 8 } | win of 1 13s hp97 hit6 took0 swings5; win of 1 10s hp99 hit4 took0 swings3; win of 1 9s hp99 hit4 took0 swings3; win of 1 13s hp70 hit5 took1 swings5; win of 1 8s hp70 hit5 took1 swings3; win of 1 10s hp99 hit5 took0 swings4; win of 1 9s hp99 hit4 took0 swings3; win of 1 9s hp98 hit4 took0 swings3
```

Against 341db013e (RES_1230_170828), where a careless one also lost 8 of 8: a fight lasts 8 s here and 6 s there, blows taken 2.0 and 1.4; a new one is left with 39 life here and 27.5 there.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_measure_fight_d | a0117683f | pass | 270 | 4.8 | 0 |
