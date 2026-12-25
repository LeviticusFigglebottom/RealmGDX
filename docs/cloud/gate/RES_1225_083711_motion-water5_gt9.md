# Result 1225_083711_motion-water5_gt9 (complete, by GT9)
- branch: claude/prod-motion-water @ 268b7460; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

**Taken by GT9, 08:40 UTC: test_every_script_loads, test_n_water_rules, test_n_water_e2e, test_shoulder_closed.** What is not named here is free.

**test_n_water_e2e: the fall after the load is mended, the drowning is not now.** Every SAVE, RETURN and GEAR row is green and there is no SCRIPT ERROR (on 0534d195 those were the red ones). Red are two DROWN rows: held under he is not down after 25.0 s (hp 63.6), so nobody pulls him out and he stands at (-66.96, -0.88, 41.62). On 0534d195 he was down after 12.2 s. Both rows whole:
- [FAIL] DROWN :: held under past his breath the water beats him: down, not dead -- after 25.0 s, hp 63.6
- [FAIL] DROWN :: Osric Wade had him out: he wakes by the post, three hours on, for the price it says --  | 0 of 524, 45 min, (-66.96258, -0.881822, 41.62074)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 268b7460 | pass | 134 | 3.0 | 0 |
| test_n_water_rules | 268b7460 | pass | 167 | 4.3 | 0 |
| test_n_water_e2e | 268b7460 | **FAIL** rc=1 | 598 | 5.1 | 0 |
| test_shoulder_closed | 268b7460 | pass | 431 | 3.2 | 0 |

**test_n_water_e2e** @ 268b7460 (rc=1, 598 s)
```
  [FAIL] DROWN :: held under past his breath the water beats him: down, not dead -- after 25.0 s, hp 63.6
  [FAIL] DROWN :: Osric Wade had him out: he wakes by the post, three hours on, for the price it says --  | 0 of 524, 45 min, (-66.96258, -0.881822, 41.62074)
```
