# RES 1230_170828_creatures_gt7
- **in work, 4 to go**, GT7, 2026-12-30 17:46 UTC. claude/prod-creatures-measure 341db013e. **Taken by GT7, 17:09 UTC: test_measure_fight_d, test_measure_fight_a, test_wild_arts, test_db_bosses_unit, test_measure_roads, test_beast_warns, test_beast_hunt, test_wild_monsters.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 1 red.** SCRIPT ERROR lines: 603. Orphan or leak lines: 0 suites.

**Measures, not reds**: the tool marks every line FAIL so that it is shown. 8 fights a line, on 341db013e, `--fixed-fps 60`.

| foe | player | won | lost | out of time | seconds, median | health left, median | blows taken, mean |
|---|---|---|---|---|---|---|---|
| vrykolakas | new | 8 | 0 | 0 | 10 | 27.5 | 2.2 |
| vrykolakas | careless | 0 | 8 | 0 | 6 | 0 | 1.4 |
| vrykolakas | skilled | 8 | 0 | 0 | 9 | 98 | 0.1 |

```
FAIL MEASURE wild:vrykolakas new: { "win": 8 } | win of 1 17s hp25 hit7 took2 swings8; win of 1 12s hp30 hit7 took2 swings6; win of 1 16s hp27 hit7 took2 swings8; win of 1 9s hp30 hit7 took2 swings4; win of 1 10s hp32 hit7 took2 swings5; win of 1 10s hp28 hit7 took2 swings5; win of 1 10s hp3 hit7 took3 swings4; win of 1 9s hp1 hit7 took3 swings4
FAIL MEASURE wild:vrykolakas careless: { "loss": 8 } | loss of 1 8s hp0 hit4 took2 swings3; loss of 1 6s hp0 hit3 took1 swings2; loss of 1 6s hp0 hit3 took1 swings2; loss of 1 6s hp0 hit3 took1 swings2; loss of 1 7s hp0 hit5 took2 swings3; loss of 1 7s hp0 hit5 took2 swings3; loss of 1 6s hp0 hit3 took1 swings2; loss of 1 6s hp0 hit3 took1 swings2
FAIL MEASURE wild:vrykolakas skilled: { "win": 8 } | win of 1 10s hp97 hit5 took0 swings4; win of 1 10s hp98 hit4 took0 swings3; win of 1 9s hp98 hit4 took0 swings3; win of 1 8s hp98 hit4 took0 swings3; win of 1 9s hp65 hit5 took1 swings3; win of 1 7s hp100 hit4 took0 swings3; win of 1 9s hp98 hit4 took0 swings3; win of 1 9s hp98 hit4 took0 swings3
```

Against b10cc6906 (RES_1230_164035): careless 5 won and 3 lost there, **0 won and 8 lost here**; new 8 of 8 on both, health left 47.5 there and 27.5 here; skilled 8 of 8 on both.

## Red
- `test_wild_arts` rc 0, 36 s, 603 SCRIPT ERROR, peak 3168 MB, 1 beside at start
    - SCRIPT ERROR: Invalid access to property or key 'fled_s' on a base object of type 'Dictionary'.
    - SCRIPT ERROR: Invalid access to property or key 'fled_s' on a base object of type 'Dictionary'.
    - SCRIPT ERROR: Invalid access to property or key 'fled_s' on a base object of type 'Dictionary'.
    - SCRIPT ERROR: Invalid access to property or key 'fled_s' on a base object of type 'Dictionary'.
    - SCRIPT ERROR: Invalid access to property or key 'fled_s' on a base object of type 'Dictionary'.
    - SCRIPT ERROR: Invalid access to property or key 'fled_s' on a base object of type 'Dictionary'.
    - SCRIPT ERROR: Invalid access to property or key 'fled_s' on a base object of type 'Dictionary'.
    - SCRIPT ERROR: Invalid access to property or key 'fled_s' on a base object of type 'Dictionary'.
    - SCRIPT ERROR: Invalid access to property or key 'fled_s' on a base object of type 'Dictionary'.
    - SCRIPT ERROR: Invalid access to property or key 'fled_s' on a base object of type 'Dictionary'.
    - SCRIPT ERROR: Invalid access to property or key 'fled_s' on a base object of type 'Dictionary'.
    - SCRIPT ERROR: Invalid access to property or key 'fled_s' on a base object of type 'Dictionary'.
    - SCRIPT ERROR: Invalid access to property or key 'fled_s' on a base object of type 'Dictionary'.
    - SCRIPT ERROR: Invalid access to property or key 'fled_s' on a base object of type 'Dictionary'.

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_measure_fight_d | 341db013e | pass | 233 | 4.8 | 0 |
| test_measure_fight_a | 341db013e | pass | 348 | 4.7 | 0 |
| test_db_bosses_unit | 341db013e | pass | 48 | 3.2 | 0 |
