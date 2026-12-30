# Result 1230_143042_creatures_gt6 (complete, by GT6)
- branch: claude/prod-creatures-b12-lords @ 16ed80e5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_lord_bodies, test_lord_roofs, test_db_bosses_unit, 14:30 UTC. **What is not named here is free.**

**test_lord_bodies, one row, and it is a number in the test:** no clip counts wrongly (22 lords, an empty list). The row also asks that `needs.high` of boss_pillar_troll is 3.81, and this very commit wrote 3.79 into data/creatures/boss_pillar_troll.json (3.81 on e107f4fb before it). The roost dragon's 17.58 still holds. If 3.79 is meant, the test has to follow.

**test_lord_roofs: 441 of 588 green, 147 red.** LR1 (the shape he strikes in goes under the roof) all 195 green. LR2 (room for the blow he raises on 95 of a hundred places) 112 red; LR3 (a plain blow) 35 red.
- **No room at all to raise it, 0 of a hundred at every tier:** bog hag and cult hierophant in blight, naga oracle in flooded_depth, roost dragon in dragon_roost.
- 0 at some tiers: pillar troll in mine, cave and beast_nest; basilisk in beast_nest; flood spirit in flooded_depth; obsidian warden in geode and lava_depth; ember wyrm in lava_depth; hive queen in insect_hive.
- Near the 95: rat king, goblin warchief and bandit captain everywhere (88 to 95).
- The same count as on 7a0e9e44eb early this morning (147 of 588: LR2 112, LR3 35; another runner), so nothing has moved here since.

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

test_lord_roofs @ 16ed80e5, lines asked for:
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
  [FAIL] LR3 :: boss_pillar_troll in cave tier 5: a plain blow in 94
  [FAIL] LR2 :: boss_den_mother in cave tier 5: room to raise it in 18
  [FAIL] LR3 :: boss_den_mother in cave tier 5: a plain blow in 92
  [FAIL] LR2 :: boss_deep_serpent in cave tier 5: room to raise it in 25
  [FAIL] LR3 :: boss_deep_serpent in cave tier 5: a plain blow in 84
  [FAIL] LR2 :: boss_pillar_troll in lair tier 2: room to raise it in 57
  [FAIL] LR2 :: boss_den_mother in lair tier 2: room to raise it in 73
  [FAIL] LR3 :: boss_den_mother in lair tier 2: a plain blow in 94
  [FAIL] LR2 :: boss_deep_serpent in lair tier 2: room to raise it in 75
  [FAIL] LR3 :: boss_deep_serpent in lair tier 2: a plain blow in 92
  [FAIL] LR2 :: boss_basilisk in lair tier 2: room to raise it in 48
  [FAIL] LR2 :: boss_pillar_troll in lair tier 3: room to raise it in 69
  [FAIL] LR2 :: boss_den_mother in lair tier 3: room to raise it in 84
  [FAIL] LR2 :: boss_deep_serpent in lair tier 3: room to raise it in 87
  [FAIL] LR2 :: boss_basilisk in lair tier 3: room to raise it in 52
  [FAIL] LR2 :: boss_pillar_troll in lair tier 5: room to raise it in 49
  [FAIL] LR2 :: boss_den_mother in lair tier 5: room to raise it in 61
  [FAIL] LR3 :: boss_den_mother in lair tier 5: a plain blow in 94
  [FAIL] LR2 :: boss_deep_serpent in lair tier 5: room to raise it in 63
  [FAIL] LR3 :: boss_deep_serpent in lair tier 5: a plain blow in 89
  [FAIL] LR2 :: boss_basilisk in lair tier 5: room to raise it in 38
  [FAIL] LR2 :: boss_pillar_troll in beast_nest tier 2: room to raise it in 37
  [FAIL] LR2 :: boss_den_mother in beast_nest tier 2: room to raise it in 61
  [FAIL] LR3 :: boss_den_mother in beast_nest tier 2: a plain blow in 94
  [FAIL] LR2 :: boss_deep_serpent in beast_nest tier 2: room to raise it in 66
  [FAIL] LR3 :: boss_deep_serpent in beast_nest tier 2: a plain blow in 90
  [FAIL] LR2 :: boss_basilisk in beast_nest tier 2: room to raise it in 13
  [FAIL] LR2 :: boss_pillar_troll in beast_nest tier 3: room to raise it in 0
  [FAIL] LR2 :: boss_den_mother in beast_nest tier 3: room to raise it in 31
  [FAIL] LR2 :: boss_deep_serpent in beast_nest tier 3: room to raise it in 37
  [FAIL] LR3 :: boss_deep_serpent in beast_nest tier 3: a plain blow in 90
  [FAIL] LR2 :: boss_basilisk in beast_nest tier 3: room to raise it in 0
  [FAIL] LR2 :: boss_pillar_troll in beast_nest tier 5: room to raise it in 34
  [FAIL] LR3 :: boss_pillar_troll in beast_nest tier 5: a plain blow in 94
  [FAIL] LR2 :: boss_den_mother in beast_nest tier 5: room to raise it in 51
  [FAIL] LR3 :: boss_den_mother in beast_nest tier 5: a plain blow in 92
  [FAIL] LR2 :: boss_deep_serpent in beast_nest tier 5: room to raise it in 54
  [FAIL] LR3 :: boss_deep_serpent in beast_nest tier 5: a plain blow in 87
  [FAIL] LR2 :: boss_basilisk in beast_nest tier 5: room to raise it in 17
  [FAIL] LR3 :: boss_basilisk in beast_nest tier 5: a plain blow in 95
  [FAIL] LR2 :: boss_flood_spirit in sewer tier 2: room to raise it in 92
  [FAIL] LR2 :: boss_flood_spirit in sewer tier 3: room to raise it in 88
  [FAIL] LR2 :: boss_flood_spirit in sewer tier 5: room to raise it in 93
  [FAIL] LR2 :: boss_naga_oracle in sunken_temple tier 2: room to raise it in 71
  [FAIL] LR2 :: boss_flood_spirit in sunken_temple tier 2: room to raise it in 94
  [FAIL] LR2 :: boss_bog_hag in sunken_temple tier 2: room to raise it in 24
  [FAIL] LR2 :: boss_bog_hag in sunken_temple tier 3: room to raise it in 16
  [FAIL] LR2 :: boss_bog_hag in sunken_temple tier 5: room to raise it in 92
  [FAIL] LR2 :: boss_deep_serpent in flooded_depth tier 2: room to raise it in 81
  [FAIL] LR2 :: boss_naga_oracle in flooded_depth tier 2: room to raise it in 0
  [FAIL] LR2 :: boss_flood_spirit in flooded_depth tier 2: room to raise it in 20
  [FAIL] LR2 :: boss_deep_serpent in flooded_depth tier 3: room to raise it in 72
  [FAIL] LR2 :: boss_naga_oracle in flooded_depth tier 3: room to raise it in 0
  [FAIL] LR3 :: boss_naga_oracle in flooded_depth tier 3: a plain blow in 94
  [FAIL] LR2 :: boss_flood_spirit in flooded_depth tier 3: room to raise it in 0
  [FAIL] LR2 :: boss_deep_serpent in flooded_depth tier 5: room to raise it in 95
  [FAIL] LR2 :: boss_naga_oracle in flooded_depth tier 5: room to raise it in 0
  [FAIL] LR2 :: boss_flood_spirit in flooded_depth tier 5: room to raise it in 44
  [FAIL] LR2 :: boss_deep_serpent in smugglers_cove tier 2: room to raise it in 80
  [FAIL] LR2 :: boss_deep_serpent in smugglers_cove tier 5: room to raise it in 92
  [FAIL] LR2 :: boss_obsidian_warden in geode tier 2: room to raise it in 68
  [FAIL] LR3 :: boss_obsidian_warden in geode tier 2: a plain blow in 94
  [FAIL] LR2 :: boss_obsidian_warden in geode tier 3: room to raise it in 0
  [FAIL] LR3 :: boss_obsidian_warden in geode tier 3: a plain blow in 80
  [FAIL] LR2 :: boss_obsidian_warden in geode tier 5: room to raise it in 66
  [FAIL] LR3 :: boss_obsidian_warden in geode tier 5: a plain blow in 94
  [FAIL] LR2 :: boss_obsidian_warden in lava_depth tier 2: room to raise it in 0
  [FAIL] LR2 :: boss_ember_wyrm in lava_depth tier 2: room to raise it in 0
  [FAIL] LR2 :: boss_obsidian_warden in lava_depth tier 3: room to raise it in 4
  [FAIL] LR2 :: boss_ember_wyrm in lava_depth tier 3: room to raise it in 23
  [FAIL] LR2 :: boss_obsidian_warden in lava_depth tier 5: room to raise it in 0
  [FAIL] LR2 :: boss_ember_wyrm in lava_depth tier 5: room to raise it in 3
  [FAIL] LR2 :: boss_bog_hag in blight tier 2: room to raise it in 0
  [FAIL] LR3 :: boss_bog_hag in blight tier 2: a plain blow in 40
  [FAIL] LR2 :: boss_cult_hierophant in blight tier 2: room to raise it in 0
  [FAIL] LR3 :: boss_cult_hierophant in blight tier 2: a plain blow in 46
  [FAIL] LR2 :: boss_bog_hag in blight tier 3: room to raise it in 0
  [FAIL] LR3 :: boss_bog_hag in blight tier 3: a plain blow in 22
  [FAIL] LR2 :: boss_cult_hierophant in blight tier 3: room to raise it in 0
  [FAIL] LR3 :: boss_cult_hierophant in blight tier 3: a plain blow in 28
  [FAIL] LR2 :: boss_bog_hag in blight tier 5: room to raise it in 0
  [FAIL] LR3 :: boss_bog_hag in blight tier 5: a plain blow in 37
  [FAIL] LR2 :: boss_cult_hierophant in blight tier 5: room to raise it in 0
  [FAIL] LR3 :: boss_cult_hierophant in blight tier 5: a plain blow in 44
  [FAIL] LR2 :: boss_bog_hag in haunted_manor tier 2: room to raise it in 15
  [FAIL] LR2 :: boss_bog_hag in haunted_manor tier 3: room to raise it in 17
  [FAIL] LR2 :: boss_bog_hag in haunted_manor tier 5: room to raise it in 14
  [FAIL] LR2 :: boss_bog_hag in fey_hollow tier 2: room to raise it in 22
  [FAIL] LR2 :: boss_thorn_queen in fey_hollow tier 2: room to raise it in 74
  [FAIL] LR2 :: boss_bog_hag in fey_hollow tier 3: room to raise it in 25
  [FAIL] LR2 :: boss_thorn_queen in fey_hollow tier 3: room to raise it in 92
  [FAIL] LR2 :: boss_bog_hag in fey_hollow tier 5: room to raise it in 30
  [FAIL] LR2 :: boss_thorn_queen in fey_hollow tier 5: room to raise it in 72
  [FAIL] LR2 :: boss_roost_dragon in dragon_roost tier 2: room to raise it in 0
  [FAIL] LR3 :: boss_roost_dragon in dragon_roost tier 2: a plain blow in 0
  [FAIL] LR2 :: boss_roost_dragon in dragon_roost tier 3: room to raise it in 0
  [FAIL] LR3 :: boss_roost_dragon in dragon_roost tier 3: a plain blow in 0
  [FAIL] LR2 :: boss_roost_dragon in dragon_roost tier 5: room to raise it in 0
  [FAIL] LR3 :: boss_roost_dragon in dragon_roost tier 5: a plain blow in 0
  [FAIL] LR2 :: boss_hive_queen in insect_hive tier 2: room to raise it in 0
  [FAIL] LR3 :: boss_hive_queen in insect_hive tier 2: a plain blow in 63
  [FAIL] LR2 :: boss_hive_queen in insect_hive tier 3: room to raise it in 0
  [FAIL] LR3 :: boss_hive_queen in insect_hive tier 3: a plain blow in 59
  [FAIL] LR2 :: boss_hive_queen in insect_hive tier 5: room to raise it in 13
  [FAIL] LR2 :: boss_rime_wight in ice_cavern tier 2: room to raise it in 48
  [FAIL] LR2 :: boss_rime_wight in ice_cavern tier 3: room to raise it in 67
  [FAIL] LR2 :: boss_rime_wight in ice_cavern tier 5: room to raise it in 93
```
