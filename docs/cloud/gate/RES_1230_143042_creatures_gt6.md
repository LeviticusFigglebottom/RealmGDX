# Result 1230_143042_creatures_gt6 (complete, by GT6)
- branch: claude/prod-creatures-b12-lords @ 16ed80e5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_lord_bodies, test_lord_roofs, test_db_bosses_unit, 14:30 UTC. **What is not named here is free.**

**test_lord_bodies, one row, and it is a number in the test:** no clip counts wrongly (22 lords, an empty list). The row also asks that `needs.high` of boss_pillar_troll is 3.81, and this very commit wrote 3.79 into data/creatures/boss_pillar_troll.json (3.81 on e107f4fb before it). The roost dragon's 17.58 still holds. If 3.79 is meant, the test has to follow.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_lord_bodies | 16ed80e5 | **FAIL** rc=1 | 74 | 3.3 | 0 |
| test_lord_roofs | 16ed80e5 | **FAIL** rc=1 | 335 | 5.1 | 0 |
| test_db_bosses_unit | 16ed80e5 | pass | 64 | 3.3 | 0 |

**test_lord_bodies** @ 16ed80e5 (rc=1, 74 s)
```
  [FAIL] EVENT :: a clip his hall calls for never counts into how tall he is - 22 lords []
SUMMARY 374 passed, 1 failed
```

**test_lord_roofs** @ 16ed80e5 (rc=1, 335 s)
```
  [FAIL] LR2 :: boss_cult_hierophant in catacomb tier 2: room to raise it in 91
  [FAIL] LR2 :: boss_obsidian_warden in spire tier 2: room to raise it in 62
  [FAIL] LR2 :: boss_cult_hierophant in spire tier 2: room to raise it in 35
  [FAIL] LR2 :: boss_cult_hierophant in spire tier 3: room to raise it in 83
  [FAIL] LR2 :: boss_obsidian_warden in spire tier 5: room to raise it in 52
  [FAIL] LR2 :: boss_cult_hierophant in spire tier 5: room to raise it in 12
  [FAIL] LR2 :: boss_bone_lich in vault_library tier 3: room to raise it in 67
  [FAIL] LR2 :: boss_obsidian_warden in vault_library tier 3: room to raise it in 67
  [FAIL] LR2 :: boss_bog_hag in cult_shrine tier 2: room to raise it in 18
  [FAIL] LR2 :: boss_bog_hag in cult_shrine tier 5: room to raise it in 85
  [FAIL] LR2 :: boss_bandit_captain in siege_tunnel tier 2: room to raise it in 93
  [FAIL] LR2 :: boss_bandit_captain in siege_tunnel tier 3: room to raise it in 92
  [FAIL] LR2 :: boss_bandit_captain in siege_tunnel tier 5: room to raise it in 89
  [FAIL] LR2 :: boss_pillar_troll in mine tier 2: room to raise it in 89
  [FAIL] LR2 :: boss_bandit_captain in mine tier 3: room to raise it in 94
  [FAIL] LR2 :: boss_pillar_troll in mine tier 3: room to raise it in 13
  [FAIL] LR2 :: boss_bandit_captain in mine tier 5: room to raise it in 91
  [FAIL] LR2 :: boss_goblin_warchief in mine tier 5: room to raise it in 93
  [FAIL] LR2 :: boss_pillar_troll in mine tier 5: room to raise it in 0
  [FAIL] LR3 :: boss_pillar_troll in mine tier 5: a plain blow in 93
  [FAIL] LR2 :: boss_goblin_warchief in warren tier 2: room to raise it in 93
  [FAIL] LR2 :: boss_rat_king in warren tier 2: room to raise it in 91
  [FAIL] LR2 :: boss_goblin_warchief in warren tier 3: room to raise it in 92
  [FAIL] LR2 :: boss_rat_king in warren tier 3: room to raise it in 90
  [FAIL] LR2 :: boss_goblin_warchief in warren tier 5: room to raise it in 90
  [FAIL] LR3 :: boss_goblin_warchief in warren tier 5: a plain blow in 93
  [FAIL] LR2 :: boss_rat_king in warren tier 5: room to raise it in 88
  [FAIL] LR2 :: boss_goblin_warchief in cave tier 2: room to raise it in 95
  [FAIL] LR2 :: boss_pillar_troll in cave tier 2: room to raise it in 16
  [FAIL] LR3 :: boss_pillar_troll in cave tier 2: a plain blow in 95
  [FAIL] LR2 :: boss_den_mother in cave tier 2: room to raise it in 40
  [FAIL] LR3 :: boss_den_mother in cave tier 2: a plain blow in 90
  [FAIL] LR2 :: boss_deep_serpent in cave tier 2: room to raise it in 44
  [FAIL] LR3 :: boss_deep_serpent in cave tier 2: a plain blow in 84
  [FAIL] LR2 :: boss_pillar_troll in cave tier 3: room to raise it in 61
  [FAIL] LR2 :: boss_den_mother in cave tier 3: room to raise it in 73
  [FAIL] LR2 :: boss_deep_serpent in cave tier 3: room to raise it in 76
  [FAIL] LR3 :: boss_deep_serpent in cave tier 3: a plain blow in 95
  [FAIL] LR2 :: boss_goblin_warchief in cave tier 5: room to raise it in 94
  [FAIL] LR2 :: boss_pillar_troll in cave tier 5: room to raise it in 0
```
