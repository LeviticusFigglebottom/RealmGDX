# Result 1230_104044_creatures_gt9 (complete, by GT9)
- branch: claude/prod-creatures-halls @ 5e11934c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 10:42 UTC: test_lord_rooms.** What is not named here is free.

- **test_lord_rooms: 491 of 1185 checks green, 694 red; 684 of the red say that a boss has too little air.** The numbers are how many of a hundred places of the floor have room for him in that pose (95 are asked for, `MOST`). The planted row LM8 bites.
- **Where it is worst:**
  - **roost_dragon in his dragon_roost: 0 to 2 of a hundred in every pose, on every tier.** He fits nowhere.
  - **pillar_troll, when he "shows": 0 of a hundred** in beast_nest, cave, lair and mine on every tier (31 to 58 in delve_hold). Standing he has 45 to 73. **It is his pillar:** the ten rows of LM6, "the troll with his pillar", are 0 of a hundred in cave, mine, lair and beast_nest, 66 and 50 in delve_hold (these ten are the other red rows, not in the table).
  - deep_serpent: 34 to 56 standing in cave, lair and beast_nest; basilisk: 50 to 71 in lair and beast_nest, 20 to 39 when he falls; bog_hag: 27 to 38 when she shows in blight.
- **Nearly right (90 and more):** barrow_king, grey_lady, bone_lich, house_founder in their crypts, bog_hag and flood_spirit in sunken_temple, cult_hierophant in catacomb and spire.
- The whole table, only what is red:

| boss | hall | pose and places of a hundred |
|---|---|---|
| bandit_captain | mine tier 3 | shows 88 |
| bandit_captain | mine tier 5 | shows 90 |
| bandit_captain | ruin_hideout tier 2 | shows 93 |
| bandit_captain | ruin_hideout tier 5 | shows 92 |
| bandit_captain | siege_tunnel tier 2 | shows 83 |
| bandit_captain | siege_tunnel tier 3 | shows 85 |
| bandit_captain | siege_tunnel tier 5 | shows 74 |
| barrow_king | barrow tier 5 | stands 93, struck 93, walks 93, reels 85, falls 93, shows 93 |
| barrow_king | crypt tier 3 | stands 93, shows 93 |
| barrow_king | crypt tier 5 | stands 93, reels 94, shows 93 |
| basilisk | beast_nest tier 2 | stands 67, struck 67, walks 68, reels 45, falls 30, shows 47 |
| basilisk | beast_nest tier 3 | stands 64, struck 64, walks 65, reels 43, falls 26, shows 44 |
| basilisk | beast_nest tier 5 | stands 66, struck 67, walks 68, reels 50, falls 34, shows 50 |
| basilisk | lair tier 2 | stands 50, struck 50, walks 52, reels 35, falls 20, shows 34 |
| basilisk | lair tier 3 | stands 65, struck 64, walks 66, reels 50, falls 30, shows 48 |
| basilisk | lair tier 5 | stands 71, struck 71, walks 72, reels 55, falls 39, shows 53 |
| basilisk | ruin_hideout tier 2 | stands 83, struck 83, walks 85, reels 77, falls 63, shows 74 |
| basilisk | ruin_hideout tier 3 | stands 90, struck 90, walks 92, reels 86, falls 78, shows 83 |
| basilisk | ruin_hideout tier 5 | stands 83, struck 83, walks 83, reels 72, falls 56, shows 72 |
| bog_hag | blight tier 2 | stands 61, struck 61, walks 61, reels 44, falls 42, shows 38 |
| bog_hag | blight tier 3 | stands 65, struck 65, walks 65, reels 46, falls 38, shows 36 |
| bog_hag | blight tier 5 | stands 57, struck 58, walks 58, reels 45, falls 36, shows 27 |
| bog_hag | cult_shrine tier 2 | reels 93, falls 92, shows 90 |
| bog_hag | cult_shrine tier 5 | reels 94, falls 94, shows 94 |
| bog_hag | fey_hollow tier 2 | shows 91 |
| bog_hag | fey_hollow tier 3 | falls 94, shows 90 |
| bog_hag | fey_hollow tier 5 | falls 63, shows 62 |
| bog_hag | haunted_manor tier 2 | stands 89, struck 89, walks 89, reels 79, falls 79, shows 79 |
| bog_hag | haunted_manor tier 3 | stands 91, struck 91, walks 91, reels 81, falls 81, shows 81 |
| bog_hag | haunted_manor tier 5 | stands 91, struck 91, walks 91, reels 83, falls 83, shows 83 |
| bog_hag | sunken_temple tier 2 | reels 94, falls 94, shows 94 |
| bog_hag | sunken_temple tier 3 | reels 93, falls 91, shows 87 |
| bog_hag | sunken_temple tier 5 | stands 93, struck 93, walks 93, reels 93, falls 93, shows 87 |
| bone_lich | crypt tier 5 | reels 94, shows 94 |
| cult_hierophant | blight tier 2 | stands 88, struck 88, walks 87, reels 61, falls 67, shows 88 |
| cult_hierophant | blight tier 3 | stands 91, struck 91, walks 89, reels 62, falls 70, shows 90 |
| cult_hierophant | blight tier 5 | stands 86, struck 86, walks 84, reels 55, falls 67, shows 85 |
| cult_hierophant | catacomb tier 2 | reels 94 |
| cult_hierophant | catacomb tier 5 | reels 90 |
| cult_hierophant | ruin_hideout tier 2 | stands 93, struck 93, walks 93, reels 85, falls 93, shows 93 |
| cult_hierophant | ruin_hideout tier 3 | reels 94 |
| cult_hierophant | ruin_hideout tier 5 | stands 94, struck 94, walks 94, reels 86, falls 92, shows 94 |
| cult_hierophant | spire tier 2 | reels 94 |
| deep_serpent | beast_nest tier 2 | stands 44, struck 50, walks 56, reels 37, falls 50, shows 40 |
| deep_serpent | beast_nest tier 3 | stands 44, struck 45, walks 56, reels 39, falls 46, shows 41 |
| deep_serpent | beast_nest tier 5 | stands 50, struck 50, walks 61, reels 45, falls 50, shows 47 |
| deep_serpent | cave tier 2 | stands 56, struck 59, walks 68, reels 48, falls 60, shows 56 |
| deep_serpent | cave tier 3 | stands 42, struck 45, walks 59, reels 34, falls 45, shows 41 |
| deep_serpent | cave tier 5 | stands 34, struck 37, walks 44, reels 33, falls 38, shows 34 |
| deep_serpent | flooded_depth tier 2 | stands 74, struck 76, walks 78, reels 69, falls 76, shows 73 |
| deep_serpent | flooded_depth tier 3 | stands 56, struck 57, walks 63, reels 50, falls 58, shows 56 |
| deep_serpent | flooded_depth tier 5 | stands 49, struck 50, walks 54, reels 40, falls 50, shows 47 |
| deep_serpent | lair tier 2 | stands 34, struck 35, walks 39, reels 31, falls 36, shows 33 |
| deep_serpent | lair tier 3 | stands 48, struck 50, walks 52, reels 36, falls 50, shows 44 |
| deep_serpent | lair tier 5 | stands 53, struck 55, walks 67, reels 52, falls 55, shows 55 |
| deep_serpent | smugglers_cove tier 2 | stands 73, struck 75, walks 77, reels 66, falls 75, shows 69 |
| deep_serpent | smugglers_cove tier 3 | stands 82, struck 82, walks 83, reels 79, falls 82, shows 82 |
| deep_serpent | smugglers_cove tier 5 | stands 74, struck 74, walks 74, reels 70, falls 74, shows 73 |
| deep_serpent | sunken_temple tier 2 | stands 88, struck 92, reels 88, falls 94, shows 92 |
| deep_serpent | sunken_temple tier 3 | stands 87, struck 90, reels 86, falls 93, shows 90 |
| deep_serpent | sunken_temple tier 5 | stands 89, reels 87, shows 88 |
| den_mother | beast_nest tier 2 | stands 85, struck 87, walks 85, reels 86, falls 85, shows 86 |
| den_mother | beast_nest tier 3 | stands 84, struck 88, walks 84, reels 84, falls 83, shows 84 |
| den_mother | beast_nest tier 5 | stands 83, struck 83, walks 83, reels 83, falls 83, shows 83 |
| den_mother | cave tier 2 | stands 90, struck 90, walks 90, reels 90, falls 90, shows 90 |
| den_mother | cave tier 3 | stands 83, struck 83, walks 83, reels 83, falls 83, shows 83 |
| den_mother | cave tier 5 | stands 84, struck 86, walks 83, reels 84, falls 84, shows 84 |
| den_mother | lair tier 2 | stands 71, struck 74, walks 73, reels 73, falls 73, shows 71 |
| den_mother | lair tier 3 | stands 82, struck 83, walks 83, reels 83, falls 82, shows 83 |
| den_mother | lair tier 5 | stands 85, struck 87, walks 85, reels 85, falls 85, shows 85 |
| ember_wyrm | lava_depth tier 2 | stands 84, struck 86, walks 88, reels 72, falls 56, shows 62 |
| ember_wyrm | lava_depth tier 3 | stands 82, struck 84, walks 90, reels 70, falls 56, shows 64 |
| ember_wyrm | lava_depth tier 5 | stands 84, struck 86, walks 87, reels 74, falls 55, shows 61 |
| flood_spirit | flooded_depth tier 2 | stands 91, struck 93, walks 93, reels 78, falls 84, shows 84 |
| flood_spirit | flooded_depth tier 3 | stands 82, struck 84, walks 84, reels 63, falls 71, shows 71 |
| flood_spirit | flooded_depth tier 5 | stands 74, struck 78, walks 78, reels 53, falls 63, shows 63 |
| flood_spirit | sunken_temple tier 2 | reels 94 |
| flood_spirit | sunken_temple tier 3 | reels 93 |
| forge_thrall | delve_hold tier 2 | stands 79, struck 79, walks 79, reels 79, falls 72, shows 79 |
| forge_thrall | delve_hold tier 3 | stands 82, struck 82, walks 82, reels 82, falls 73, shows 82 |
| forge_thrall | delve_hold tier 5 | stands 72, struck 72, walks 72, reels 72, falls 58, shows 72 |
| goblin_warchief | cave tier 2 | stands 94, struck 93, walks 94, reels 90, shows 90 |
| goblin_warchief | cave tier 3 | stands 91, struck 85, walks 91, reels 83, shows 83 |
| goblin_warchief | cave tier 5 | stands 90, struck 87, walks 90, reels 86, shows 84 |
| goblin_warchief | delve_hold tier 2 | stands 93, struck 93, walks 87, reels 93, falls 93, shows 79 |
| goblin_warchief | delve_hold tier 3 | stands 87, struck 87, walks 85, reels 87, falls 87, shows 82 |
| goblin_warchief | delve_hold tier 5 | stands 84, struck 84, walks 80, reels 84, falls 84, shows 72 |
| goblin_warchief | mine tier 3 | stands 91, struck 91, walks 91, reels 89, falls 91, shows 88 |
| goblin_warchief | mine tier 5 | stands 90, struck 90, walks 90, reels 90, falls 90, shows 89 |
| goblin_warchief | warren tier 2 | stands 94, struck 94, walks 94, reels 94, falls 94, shows 93 |
| goblin_warchief | warren tier 3 | stands 89, struck 89, walks 89, reels 89, falls 91, shows 87 |
| goblin_warchief | warren tier 5 | stands 78, struck 78, walks 78, reels 78, falls 78, shows 78 |
| grey_lady | crypt tier 3 | reels 94 |
| grey_lady | crypt tier 5 | stands 93, struck 93, walks 93, reels 91, falls 93, shows 93 |
| grey_lady | haunted_manor tier 2 | stands 89, struck 89, walks 89, reels 89, falls 89, shows 89 |
| grey_lady | haunted_manor tier 3 | stands 91, struck 91, walks 91, reels 91, falls 91, shows 91 |
| grey_lady | haunted_manor tier 5 | stands 91, struck 91, walks 91, reels 91, falls 91, shows 91 |
| hive_queen | insect_hive tier 2 | stands 86, struck 86, walks 86, reels 85, falls 86, shows 86 |
| hive_queen | insect_hive tier 3 | stands 93, struck 93, walks 93, reels 90, falls 90, shows 90 |
| hive_queen | insect_hive tier 5 | stands 92, struck 92, walks 92, reels 92, falls 92, shows 92 |
| house_founder | crypt tier 5 | falls 94 |
| naga_oracle | flooded_depth tier 2 | stands 94, struck 89, walks 94, reels 89, falls 94, shows 89 |
| naga_oracle | flooded_depth tier 3 | stands 84, struck 76, walks 87, reels 76, falls 83, shows 70 |
| naga_oracle | flooded_depth tier 5 | stands 77, struck 66, walks 80, reels 66, falls 76, shows 59 |
| naga_oracle | sunken_temple tier 5 | struck 93, reels 93 |
| obsidian_warden | delve_hold tier 2 | stands 79, struck 79, walks 79, reels 79, falls 79, shows 79 |
| obsidian_warden | delve_hold tier 3 | stands 82, struck 82, walks 82, reels 82, falls 82, shows 82 |
| obsidian_warden | delve_hold tier 5 | stands 72, struck 72, walks 72, reels 72, falls 72, shows 72 |
| obsidian_warden | geode tier 2 | stands 80, struck 81, walks 79, reels 81, falls 81, shows 80 |
| obsidian_warden | geode tier 3 | stands 75, struck 75, walks 75, reels 75, falls 75, shows 75 |
| obsidian_warden | geode tier 5 | stands 81, struck 83, walks 81, reels 83, falls 83, shows 81 |
| obsidian_warden | lava_depth tier 2 | stands 82, struck 86, walks 82, reels 86, falls 86, shows 82 |
| obsidian_warden | lava_depth tier 3 | stands 84, struck 87, walks 85, reels 87, falls 87, shows 84 |
| obsidian_warden | lava_depth tier 5 | stands 80, struck 82, walks 79, reels 82, falls 82, shows 80 |
| pillar_troll | beast_nest tier 2 | stands 56, struck 75, walks 81, reels 61, falls 75, shows 0 |
| pillar_troll | beast_nest tier 3 | stands 57, struck 76, walks 80, reels 61, falls 76, shows 0 |
| pillar_troll | beast_nest tier 5 | stands 64, struck 80, walks 80, reels 64, falls 80, shows 0 |
| pillar_troll | cave tier 2 | stands 70, struck 87, walks 90, reels 74, falls 87, shows 0 |
| pillar_troll | cave tier 3 | stands 54, struck 80, walks 82, reels 60, falls 80, shows 0 |
| pillar_troll | cave tier 5 | stands 54, struck 80, walks 83, reels 57, falls 80, shows 0 |
| pillar_troll | delve_hold tier 2 | stands 65, struck 79, walks 79, reels 65, falls 79, shows 49 |
| pillar_troll | delve_hold tier 3 | stands 71, struck 82, walks 82, reels 71, falls 82, shows 58 |
| pillar_troll | delve_hold tier 5 | stands 52, struck 72, walks 72, reels 52, falls 72, shows 31 |
| pillar_troll | lair tier 2 | stands 45, struck 64, walks 67, reels 48, falls 64, shows 0 |
| pillar_troll | lair tier 3 | stands 53, struck 77, walks 79, reels 62, falls 77, shows 0 |
| pillar_troll | lair tier 5 | stands 69, struck 84, walks 84, reels 70, falls 84, shows 0 |
| pillar_troll | mine tier 3 | stands 72, struck 88, walks 88, reels 75, falls 88, shows 0 |
| pillar_troll | mine tier 5 | stands 73, struck 88, walks 89, reels 75, falls 88, shows 0 |
| rime_wight | ice_cavern tier 2 | stands 78, struck 77, walks 77, reels 70, falls 77, shows 52 |
| rime_wight | ice_cavern tier 3 | stands 88, struck 87, walks 87, reels 79, falls 87, shows 65 |
| rime_wight | ice_cavern tier 5 | stands 86, struck 86, walks 85, reels 78, falls 85, shows 63 |
| roost_dragon | dragon_roost tier 2 | stands 1, struck 0, walks 2, reels 0, falls 0, shows 0, flies 0 |
| roost_dragon | dragon_roost tier 3 | stands 1, struck 0, walks 2, reels 0, falls 0, shows 0, flies 0 |
| roost_dragon | dragon_roost tier 5 | stands 1, struck 0, walks 1, reels 0, falls 0, shows 0, flies 0 |

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_lord_rooms | 5e11934c | **FAIL** rc=1 | 589 | 5.6 | 0 |

**test_lord_rooms** @ 5e11934c (rc=1, 589 s)
```
  [FAIL] LM1 :: boss_barrow_king stands in barrow tier 5: air for it on 93 of a hundred of the floor (814 places)
  [FAIL] LM1 :: boss_barrow_king struck in barrow tier 5: air for it on 93 of a hundred of the floor (814 places)
  [FAIL] LM2 :: boss_barrow_king walks in barrow tier 5: air for it on 93 of a hundred of the floor (814 places)
  [FAIL] LM3 :: boss_barrow_king reels in barrow tier 5: air for it on 85 of a hundred of the floor (814 places)
  [FAIL] LM3 :: boss_barrow_king falls in barrow tier 5: air for it on 93 of a hundred of the floor (814 places)
  [FAIL] LM4 :: boss_barrow_king shows in barrow tier 5: air for it on 93 of a hundred of the floor (814 places)
  [FAIL] LM3 :: boss_cult_hierophant reels in catacomb tier 2: air for it on 94 of a hundred of the floor (769 places)
  [FAIL] LM3 :: boss_cult_hierophant reels in catacomb tier 5: air for it on 90 of a hundred of the floor (1190 places)
  [FAIL] LM1 :: boss_barrow_king stands in crypt tier 3: air for it on 93 of a hundred of the floor (772 places)
  [FAIL] LM4 :: boss_barrow_king shows in crypt tier 3: air for it on 93 of a hundred of the floor (772 places)
  [FAIL] LM3 :: boss_grey_lady reels in crypt tier 3: air for it on 94 of a hundred of the floor (772 places)
  [FAIL] LM1 :: boss_barrow_king stands in crypt tier 5: air for it on 93 of a hundred of the floor (795 places)
  [FAIL] LM3 :: boss_barrow_king reels in crypt tier 5: air for it on 94 of a hundred of the floor (795 places)
  [FAIL] LM4 :: boss_barrow_king shows in crypt tier 5: air for it on 93 of a hundred of the floor (795 places)
  [FAIL] LM3 :: boss_bone_lich reels in crypt tier 5: air for it on 94 of a hundred of the floor (795 places)
  [FAIL] LM4 :: boss_bone_lich shows in crypt tier 5: air for it on 94 of a hundred of the floor (795 places)
  [FAIL] LM3 :: boss_house_founder falls in crypt tier 5: air for it on 94 of a hundred of the floor (795 places)
  [FAIL] LM1 :: boss_grey_lady stands in crypt tier 5: air for it on 93 of a hundred of the floor (795 places)
  [FAIL] LM1 :: boss_grey_lady struck in crypt tier 5: air for it on 93 of a hundred of the floor (795 places)
  [FAIL] LM2 :: boss_grey_lady walks in crypt tier 5: air for it on 93 of a hundred of the floor (795 places)
  [FAIL] LM3 :: boss_grey_lady reels in crypt tier 5: air for it on 91 of a hundred of the floor (795 places)
  [FAIL] LM3 :: boss_grey_lady falls in crypt tier 5: air for it on 93 of a hundred of the floor (795 places)
  [FAIL] LM4 :: boss_grey_lady shows in crypt tier 5: air for it on 93 of a hundred of the floor (795 places)
  [FAIL] LM3 :: boss_cult_hierophant reels in spire tier 2: air for it on 94 of a hundred of the floor (761 places)
  [FAIL] LM3 :: boss_bog_hag reels in cult_shrine tier 2: air for it on 93 of a hundred of the floor (751 places)
  [FAIL] LM3 :: boss_bog_hag falls in cult_shrine tier 2: air for it on 92 of a hundred of the floor (751 places)
  [FAIL] LM4 :: boss_bog_hag shows in cult_shrine tier 2: air for it on 90 of a hundred of the floor (751 places)
  [FAIL] LM3 :: boss_bog_hag reels in cult_shrine tier 5: air for it on 94 of a hundred of the floor (725 places)
  [FAIL] LM3 :: boss_bog_hag falls in cult_shrine tier 5: air for it on 94 of a hundred of the floor (725 places)
  [FAIL] LM4 :: boss_bog_hag shows in cult_shrine tier 5: air for it on 94 of a hundred of the floor (725 places)
  [FAIL] LM4 :: boss_bandit_captain shows in ruin_hideout tier 2: air for it on 93 of a hundred of the floor (961 places)
  [FAIL] LM1 :: boss_basilisk stands in ruin_hideout tier 2: air for it on 83 of a hundred of the floor (961 places)
  [FAIL] LM1 :: boss_basilisk struck in ruin_hideout tier 2: air for it on 83 of a hundred of the floor (961 places)
  [FAIL] LM2 :: boss_basilisk walks in ruin_hideout tier 2: air for it on 85 of a hundred of the floor (961 places)
  [FAIL] LM3 :: boss_basilisk reels in ruin_hideout tier 2: air for it on 77 of a hundred of the floor (961 places)
  [FAIL] LM3 :: boss_basilisk falls in ruin_hideout tier 2: air for it on 63 of a hundred of the floor (961 places)
  [FAIL] LM4 :: boss_basilisk shows in ruin_hideout tier 2: air for it on 74 of a hundred of the floor (961 places)
  [FAIL] LM1 :: boss_cult_hierophant stands in ruin_hideout tier 2: air for it on 93 of a hundred of the floor (961 places)
  [FAIL] LM1 :: boss_cult_hierophant struck in ruin_hideout tier 2: air for it on 93 of a hundred of the floor (961 places)
  [FAIL] LM2 :: boss_cult_hierophant walks in ruin_hideout tier 2: air for it on 93 of a hundred of the floor (961 places)
```
