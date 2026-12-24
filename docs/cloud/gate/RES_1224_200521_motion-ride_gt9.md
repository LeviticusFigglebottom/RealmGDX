# Result 1224_200521_motion-ride_gt9 (complete, by GT9)
- branch: claude/prod-motion-ride @ 59508262; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT9, 20:06 UTC: test_valley_saddle, test_directional_live, test_anim_events, test_we_horse_unit.** Free: test_creatures, test_we_horse_e2e, test_n_water_e2e, test_every_script_loads.

**test_valley_saddle, one row of 55, not this branch's:** riding by with the arming sword on the rider's right, "and the steel is in him", 0.45 m from his body (0.30 allowed). claude/cloud-z-next6 b8ece370 has the same row alone at 0.46 m, and N's 6519a2df at 0.47 (1224_183201). The new gaits have not moved it.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_valley_saddle | 59508262 | **FAIL** rc=1 | 398 | 4.0 | 0 |
| test_directional_live [--fixed-fps 60] | 59508262 | pass | 6 | 0.3 | 0 |
| test_anim_events | 59508262 | pass | 6 | 0.3 | 0 |
| test_we_horse_unit | 59508262 | pass | 4 | 0.3 | 0 |

**test_valley_saddle** @ 59508262 (rc=1, 398 s)
```
  [FAIL] SADDLE :: and the steel is in him -- 0.45 m from his body
```
