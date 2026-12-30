# Result 1229_235501_weapons-round2b_gt6 (part, 5 to come, by GT6)
- branch: claude/prod-weapons-round2-1229 @ 61241e44; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 5 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_every_script_loads, test_wind_mercy_lock, test_fix_defeat, test_defeat_frame, test_town_dead, test_deaths_valley, 00:06 UTC. **What is not named here is free.**

GT6 takes besides, 00:14 UTC: test_throwing; .

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 61241e44 | pass | 124 | 3.2 | 0 |
| test_wind_mercy_lock [--fixed-fps 60] | 61241e44 | **FAIL** rc=1 | 90 | 3.2 | 0 |

**test_wind_mercy_lock [--fixed-fps 60]** @ 61241e44 (rc=1, 90 s)
```
  FAIL MD8: tp, fell (-1.0, 0.0, 0.0), a table its corner by his left, 1.2 m off: 2 of 3 cuts on him ["MISS may true, blade within 0.16, he stands 1.35 off", "on may true, blade within 0.17, he stands 1.25 off (hips, struck 0.32 m high, 0.17 m from his middle, 0.04 toward him)", "on may true, blade within 0.17, he stands 1.25 off (hips, struck 0.32 m high, 0.17 m from his middle, 0.06 toward him)"]
  FAIL MD9: planted, he falls the way he was struck: 0 parts of him in the wood
WIND MERCY LOCK: 101 checks, 2 failed
```
