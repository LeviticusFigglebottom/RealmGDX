# RES 1230_170828_creatures_gt7
- **FINAL**, GT7, 2026-12-30 19:42 UTC. claude/prod-creatures-measure 341db013e. **Taken by GT7, 17:09 UTC: test_measure_fight_d, test_measure_fight_a, test_wild_arts, test_db_bosses_unit, test_measure_roads, test_beast_warns, test_beast_hunt, test_wild_monsters.** What is not named here is not mine.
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

- **`test_wild_arts`: 32 of 32, but 603 SCRIPT ERROR lines, so not clean: `fled_s` is missing in `WildBestiary._let_go` (`wild_bestiary.gd:189`)**, new with 341db013e. Read in the code: `fled_s` and `held_s` are laid down only when the beast is not fleeing or has just been hurt (`hp < fled_hp`, and `fled_hp` falls back to its present life). A beast that is already in `flee` at its first `_let_go` gets neither, the function breaks off at line 189 every step, and that beast never lets go and never turns when cornered. Mend: `float(rec.get("fled_s", 0.0))` in 189 and `rec.get("held_s", 0.0)` in 190, or lay both down at the start. Not run with the mend. The two measures (a and d) have no such line.

`test_measure_fight_a`:

**Measures, not reds**: the tool marks every line FAIL so that it is shown. 8 fights a line, on 341db013e, `--fixed-fps 60`.

| foe | player | won | lost | out of time | seconds, median | health left, median | blows taken, mean |
|---|---|---|---|---|---|---|---|
| harpy_flock | new | 8 | 0 | 0 | 16 | 40.5 | 3.1 |
| harpy_flock | careless | 6 | 2 | 0 | 10 | 53 | 2.8 |
| harpy_flock | skilled | 7 | 1 | 0 | 15 | 57.5 | 2.4 |

```
FAIL MEASURE wild:harpy_flock new: { "win": 8 } | win of 2 22s hp99 hit5 took0 swings3; win of 3 32s hp12 hit6 took5 swings9; win of 4 35s hp11 hit11 took5 swings12; win of 2 11s hp65 hit6 took2 swings6; win of 3 10s hp49 hit8 took3 swings5; win of 4 16s hp32 hit11 took4 swings11; win of 2 7s hp84 hit6 took1 swings2; win of 3 16s hp12 hit9 took5 swings9
FAIL MEASURE wild:harpy_flock careless: { "win": 6, "loss": 2 } | win of 2 6s hp83 hit6 took1 swings2; win of 3 10s hp65 hit9 took2 swings6; loss of 4 13s hp0 hit5 took5 swings6; win of 2 8s hp65 hit6 took2 swings3; win of 3 10s hp41 hit8 took3 swings3; win of 4 12s hp31 hit11 took4 swings7; win of 2 6s hp100 hit4 took0 swings1; loss of 3 12s hp0 hit6 took5 swings7
FAIL MEASURE wild:harpy_flock skilled: { "win": 7, "loss": 1 } | win of 2 8s hp99 hit4 took0 swings2; win of 3 33s hp48 hit6 took3 swings11; loss of 4 17s hp0 hit6 took5 swings11; win of 2 19s hp67 hit5 took2 swings6; win of 3 13s hp81 hit7 took1 swings7; win of 4 19s hp47 hit8 took3 swings11; win of 2 9s hp82 hit6 took1 swings4; win of 3 12s hp32 hit9 took4 swings6
```

Against 5585f6f85 (RES_1230_162603), harpy_flock: new 7 won and 1 out of time there, 8 won here; careless 7 and 1 there, 6 and 2 here; skilled 8 and 0 there, 7 and 1 here. With 8 fights a line, one fight more or less says little.

test_beast_warns, test_beast_hunt and test_wild_monsters are given back unrun: GT6 has them on 68aff0f8e, which also mends `fled_s`.

test_measure_roads here is given up unrun: the lane asks it on the newer 80403dcbb (1230_184852).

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
