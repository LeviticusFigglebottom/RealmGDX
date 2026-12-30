# Result 1230_004535_ui-smith_gt6 (complete, by GT6)
- branch: claude/prod-ui-r29-second @ b69aa59e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_town_trade_rooms, test_town_home_visits, test_sk_teachers_live, 00:48 UTC. **What is not named here is free.**

GT6 takes besides, 00:57 UTC: test_every_script_loads; .

Replaced by 1230_005942_ui-final2 (160fd36d).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_town_trade_rooms | b69aa59e | **FAIL** rc=1 | 237 | 5.1 | 0 |
| test_town_home_visits | b69aa59e | pass | 36 | 3.2 | 0 |
| test_sk_teachers_live | b69aa59e | pass | 421 | 5.3 | 0 |
| test_every_script_loads | b69aa59e | pass | 120 | 3.2 | 0 |

**test_town_trade_rooms** @ b69aa59e (rc=1, 237 s)
```
FAIL VR3 smithy the keeper's own card, and one job done:   ['[@interact] Look at the small anvil' ]
```
