# Result 0101_135755_sk-after-i_gt8 (part, 5 to come, 15:00 UTC, by GT8)
- branch: claude/cloud-sk-after@070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_at_ease | **FAIL** | 1 | 227 | 0 | 0 |
| test_guild_stall_live | PASS | 0 | 213 | 0 | 0 |
| test_law_tasks | PASS | 0 | 133 | 0 | 0 |

**test_at_ease** (rc=1, 227 s)
```
  [FAIL] small: sit stow_hip is off the ground -- -2.1 cm
  [FAIL] tall: ride arms_hip touches him -- off him 5.8 cm (arming_sword heater_shield), into him 0.0 cm (war_hammer ; torso, -25 cm under the seat's middle)
  [FAIL] robe: run stow_hip touches him -- off him 3.2 cm (war_hammer ), into him 6.0 cm (battle_axe kite_shield; skirt, 36 cm under the seat's middle)
  [FAIL] robe: sprint stow_hip touches him -- off him 3.2 cm (war_hammer ), into him 5.9 cm (battle_axe kite_shield; skirt, 36 cm under the seat's middle)
  [FAIL] robe: sit stow_hip is off the ground -- -2.1 cm
```

**test_guild_stall_live** (rc=0, 213 s)
```
SUMMARY 9/9
```

**test_law_tasks** (rc=0, 133 s)
```
LAW_TASKS_SUMMARY: passed=10 failed=0
```

**Taken by GT8, 14:36 UTC: test_guild_stall_live, test_w_stall_day_live, test_siege_asked_live, test_n_own_tasks, test_law_tasks, test_at_ease, test_falls_footing, test_falls_rim.** What is not named here is free.

**test_at_ease on 070e4a28: five rows red, none of them new:** robe run and sprint with the kite on the hip (6.0 and 5.9 cm into the skirt), robe and small sitting (2.1 cm into the ground), tall riding (5.8 cm off him). The same five, number for number, stand on two pages of today for WEAPONS (RES_0101_072044_weapons-scab2-p4_gt10, RES_0101_133838_weapons-round-p4_gt6). They are the gear's, not the join's.

