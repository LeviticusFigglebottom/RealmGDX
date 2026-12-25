# Result 1225_104409_motion-water9_gt9 (complete, by GT9)
- branch: claude/prod-motion-water @ f2af7c01; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 11:05 UTC: test_every_script_loads, test_n_water_rules, test_swim_pose, test_shoulder_closed, test_out_of_the_water.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | f2af7c01 | pass | 122 | 3.2 | 0 |
| test_n_water_rules | f2af7c01 | pass | 136 | 4.3 | 0 |
| test_swim_pose | f2af7c01 | pass | 178 | 3.2 | 0 |
| test_shoulder_closed | f2af7c01 | pass | 411 | 3.3 | 0 |
| test_out_of_the_water | f2af7c01 | **FAIL** rc=-15 | 1310 | 4.9 | 0 |

**test_out_of_the_water** @ f2af7c01 (rc=-15, 1310 s)
```
  [FAIL] OW8 :: steered as a player does, 0 kg: 3 of 54 places keep him over 10 s, the longest 40.4 s
  [FAIL] OW8 :: steered as a player does, 45 kg: 1 of 54 places keep him over 10 s, the longest 37.6 s
```
