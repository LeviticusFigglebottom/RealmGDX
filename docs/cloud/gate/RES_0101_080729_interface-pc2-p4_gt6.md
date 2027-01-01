# Result 0101_080729_interface-pc2-p4_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-interface-p4 @ ec367fd6; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

taken by GT6: suites test_life_law_country, test_town_services_gate, test_w_trading_days_live, 08:15 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_life_law_country | ec367fd6 | pass | 560 | 6.7 | 0 |
| test_w_trading_days_live | ec367fd6 | **FAIL** rc=1 | 361 | 6.0 | 0 |

**test_w_trading_days_live** @ ec367fd6 (rc=1, 361 s)
```
  [FAIL] [TD1] every evening a bed, and never an empty purse -- 3 beds, least 150
```
