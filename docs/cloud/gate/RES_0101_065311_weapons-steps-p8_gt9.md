# Result 0101_065311_weapons-steps-p8_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-weapons-p8 @ 79dc6829; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 07:16 UTC: test_big_foe_camera, test_hero_framing, test_lock_choice, test_open_shoulder, test_tall_foe_in_hall.** What is not named here is free.

**test_tall_foe_in_hall: the two rows of TF2, with 30 and 43 of 1238 ticks** (0.17 and 0.22 s on end). These are the same counts as on your lane's 2ab072c6 (RES of this runner), so the steps of 79dc6829 neither mend nor worsen it; the joined tree stood at 917 and 740. The other four suites are green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_big_foe_camera | 79dc6829 | pass | 72 | 3.6 | 0 |
| test_hero_framing | 79dc6829 | pass | 2 | 0.0 | 0 |
| test_lock_choice | 79dc6829 | pass | 42 | 3.6 | 0 |
| test_open_shoulder [--fixed-fps 60] | 79dc6829 | pass | 128 | 4.7 | 0 |
| test_tall_foe_in_hall | 79dc6829 | **FAIL** rc=2 | 44 | 3.6 | 0 |

**test_tall_foe_in_hall** @ 79dc6829 (rc=2, 44 s)
```
  [FAIL] TF2 :: a host without one: 30 of 1238 ticks, at most 0.17 s on end ({ "soles": (0.12, -1.07), "he is not in it": (0.0, 0.55) })
  [FAIL] TF2 :: a host with its own view: 43 of 1238 ticks, at most 0.22 s on end ({ "he is not in it": (0.0, 0.55) })
TALL FOE IN HALL: 7 checks, 2 failed
```
