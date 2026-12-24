# Result 1224_014500_dungeons (part, 4 to come, 01:57 UTC, by GT8)
- branch: claude/prod-lord-probe2@ea15457d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| test_dungeon_roost | 1 | 58 | 0 | 0 |
| test_lord_roofs | 1 | 325 | 0 | 0 |

**test_dungeon_roost** (rc=1, 58 s)
```
  [FAIL] [RO2] seed 0: clear 24.2 m across, built in 4035 ms, walk [] space ["FIGHT_ROOM_TIGHT:L2R03:194<208"]
SUMMARY: 19/20 PASS, 1 FAIL
(tail)
  [PASS] [RO2] seed 2: clear 27.5 m across, built in 3698 ms, walk [] space []
  [PASS] [RO3] seed 2: 19.6 m of air to the sky; the ledge 6.2 m up with 6.1 m over it
  [PASS] [RO4] seed 2: boulders [2.75, 3.0, 2.5] m high, 1604 of the hoard's columns gold
  [PASS] [RO1] seed 3 tier 6: ["den", "den", "roost"] []
  [PASS] [RO2] seed 3: clear 26.8 m across, built in 3617 ms, walk [] space []
  [PASS] [RO3] seed 3: 19.6 m of air to the sky; the ledge 6.2 m up with 6.1 m over it
  [PASS] [RO4] seed 3: boulders [2.75, 2.5, 2.25] m high, 1595 of the hoard's columns gold
SUMMARY: 19/20 PASS, 1 FAIL
```

**test_lord_roofs** (rc=1, 325 s)
```
  [PASS] LR1 :: boss_barrow_king in barrow tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_barrow_king in barrow tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_barrow_king in barrow tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_barrow_king in catacomb tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bone_lich in catacomb tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_cult_hierophant in catacomb tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_barrow_king in catacomb tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bone_lich in catacomb tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_cult_hierophant in catacomb tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_barrow_king in catacomb tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bone_lich in catacomb tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_cult_hierophant in catacomb tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_barrow_king in crypt tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bone_lich in crypt tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_house_founder in crypt tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_grey_lady in crypt tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_barrow_king in crypt tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bone_lich in crypt tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_house_founder in crypt tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_grey_lady in crypt tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_barrow_king in crypt tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bone_lich in crypt tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_house_founder in crypt tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_grey_lady in crypt tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bone_lich in spire tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_obsidian_warden in spire tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_cult_hierophant in spire tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bone_lich in spire tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_obsidian_warden in spire tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_cult_hierophant in spire tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bone_lich in spire tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_obsidian_warden in spire tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_cult_hierophant in spire tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bone_lich in vault_library tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_obsidian_warden in vault_library tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bone_lich in vault_library tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_obsidian_warden in vault_library tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bone_lich in vault_library tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_obsidian_warden in vault_library tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bone_lich in cult_shrine tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_naga_oracle in cult_shrine tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bog_hag in cult_shrine tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_cult_hierophant in cult_shrine tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bone_lich in cult_shrine tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_naga_oracle in cult_shrine tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bog_hag in cult_shrine tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_cult_hierophant in cult_shrine tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bone_lich in cult_shrine tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_naga_oracle in cult_shrine tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bog_hag in cult_shrine tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_cult_hierophant in cult_shrine tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bandit_captain in ruin_hideout tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_basilisk in ruin_hideout tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_cult_hierophant in ruin_hideout tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bandit_captain in ruin_hideout tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_basilisk in ruin_hideout tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_cult_hierophant in ruin_hideout tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bandit_captain in ruin_hideout tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_basilisk in ruin_hideout tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_cult_hierophant in ruin_hideout tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bandit_captain in siege_tunnel tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bandit_captain in siege_tunnel tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bandit_captain in siege_tunnel tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bandit_captain in mine tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_goblin_warchief in mine tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_pillar_troll in mine tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bandit_captain in mine tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_goblin_warchief in mine tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_pillar_troll in mine tier 3: under the roof in 100 of a hundred
  [FAIL] LR2 :: boss_pillar_troll in mine tier 3: room to raise it in 95
  [PASS] LR1 :: boss_bandit_captain in mine tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_goblin_warchief in mine tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_pillar_troll in mine tier 5: under the roof in 100 of a hundred
  [FAIL] LR2 :: boss_pillar_troll in mine tier 5: room to raise it in 95
  [PASS] LR1 :: boss_forge_thrall in delve_hold tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_goblin_warchief in delve_hold tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_pillar_troll in delve_hold tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_obsidian_warden in delve_hold tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_forge_thrall in delve_hold tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_goblin_warchief in delve_hold tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_pillar_troll in delve_hold tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_obsidian_warden in delve_hold tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_forge_thrall in delve_hold tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_goblin_warchief in delve_hold tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_pillar_troll in delve_hold tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_obsidian_warden in delve_hold tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_goblin_warchief in warren tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_rat_king in warren tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_goblin_warchief in warren tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_rat_king in warren tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_goblin_warchief in warren tier 5: under the roof in 100 of a hundred
  [FAIL] LR2 :: boss_goblin_warchief in warren tier 5: room to raise it in 94
  [PASS] LR1 :: boss_rat_king in warren tier 5: under the roof in 100 of a hundred
  [FAIL] LR2 :: boss_rat_king in warren tier 5: room to raise it in 93
  [PASS] LR1 :: boss_goblin_warchief in cave tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_pillar_troll in cave tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_den_mother in cave tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_deep_serpent in cave tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_goblin_warchief in cave tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_pillar_troll in cave tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_den_mother in cave tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_deep_serpent in cave tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_goblin_warchief in cave tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_pillar_troll in cave tier 5: under the roof in 100 of a hundred
  [FAIL] LR2 :: boss_pillar_troll in cave tier 5: room to raise it in 95
  [PASS] LR1 :: boss_den_mother in cave tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_deep_serpent in cave tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_pillar_troll in lair tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_den_mother in lair tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_deep_serpent in lair tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_basilisk in lair tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_pillar_troll in lair tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_den_mother in lair tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_deep_serpent in lair tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_basilisk in lair tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_pillar_troll in lair tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_den_mother in lair tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_deep_serpent in lair tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_basilisk in lair tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_pillar_troll in beast_nest tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_den_mother in beast_nest tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_deep_serpent in beast_nest tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_basilisk in beast_nest tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_pillar_troll in beast_nest tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_den_mother in beast_nest tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_deep_serpent in beast_nest tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_basilisk in beast_nest tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_pillar_troll in beast_nest tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_den_mother in beast_nest tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_deep_serpent in beast_nest tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_basilisk in beast_nest tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_rat_king in sewer tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_flood_spirit in sewer tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_rat_king in sewer tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_flood_spirit in sewer tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_rat_king in sewer tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_flood_spirit in sewer tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_rat_king in oubliette tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_rat_king in oubliette tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_rat_king in oubliette tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_deep_serpent in sunken_temple tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_naga_oracle in sunken_temple tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_flood_spirit in sunken_temple tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bog_hag in sunken_temple tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_deep_serpent in sunken_temple tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_naga_oracle in sunken_temple tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_flood_spirit in sunken_temple tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bog_hag in sunken_temple tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_deep_serpent in sunken_temple tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_naga_oracle in sunken_temple tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_flood_spirit in sunken_temple tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bog_hag in sunken_temple tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_deep_serpent in flooded_depth tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_naga_oracle in flooded_depth tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_flood_spirit in flooded_depth tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_deep_serpent in flooded_depth tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_naga_oracle in flooded_depth tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_flood_spirit in flooded_depth tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_deep_serpent in flooded_depth tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_naga_oracle in flooded_depth tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_flood_spirit in flooded_depth tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_deep_serpent in smugglers_cove tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_deep_serpent in smugglers_cove tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_deep_serpent in smugglers_cove tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_obsidian_warden in lava_depth tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_ember_wyrm in lava_depth tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_obsidian_warden in lava_depth tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_ember_wyrm in lava_depth tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_obsidian_warden in lava_depth tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_ember_wyrm in lava_depth tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bog_hag in haunted_manor tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_grey_lady in haunted_manor tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bog_hag in haunted_manor tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_grey_lady in haunted_manor tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bog_hag in haunted_manor tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_grey_lady in haunted_manor tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bog_hag in fey_hollow tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_thorn_queen in fey_hollow tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bog_hag in fey_hollow tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_thorn_queen in fey_hollow tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_bog_hag in fey_hollow tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_thorn_queen in fey_hollow tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_roost_dragon in dragon_roost tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_roost_dragon in dragon_roost tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_roost_dragon in dragon_roost tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_hive_queen in insect_hive tier 2: under the roof in 100 of a hundred
  [FAIL] LR2 :: boss_hive_queen in insect_hive tier 2: room to raise it in 95
  [PASS] LR1 :: boss_hive_queen in insect_hive tier 3: under the roof in 100 of a hundred
  [FAIL] LR2 :: boss_hive_queen in insect_hive tier 3: room to raise it in 92
  [FAIL] LR3 :: boss_hive_queen in insect_hive tier 3: a plain blow in 95
  [PASS] LR1 :: boss_hive_queen in insect_hive tier 5: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_rime_wight in ice_cavern tier 2: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_rime_wight in ice_cavern tier 3: under the roof in 100 of a hundred
  [PASS] LR1 :: boss_rime_wight in ice_cavern tier 5: under the roof in 100 of a hundred
LORD ROOFS: 561 checks, 8 failed
```

