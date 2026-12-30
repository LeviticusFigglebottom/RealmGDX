# Result 1230_113717_creatures_gt13 (finished, 11:47 UTC, by GT13)
- branch: claude/prod-creatures-halls @ c171c09f71; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 11:37 UTC: test_roost_beast, test_lord_rooms, test_creatures, test_lord_bodies, test_every_script_loads.** What is not named here is free.
- **3 pass, 2 not, 0 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 1


- **test_creatures, one row of 1465, KNOWN: the bake is behind its data.** BAKED: 36 creatures are stale, the three new lords among them, as on 7a0e9e44eb (GT11, RES_1230_005526). tools/creatures/bake_creatures.gd run on this commit is what the row asks for; no fault of a creature. Not run a second time.
- **test_lord_rooms: 870 of 1188 green, 318 red, the same count as on 0c1d787351, but better where you worked:** the troll when he shows had 0 of a hundred at the least and has 73 now (mine 92). The dragon's way down from her ledge (LM9) goes through 12.1, 11.1 and 10.4 m of rock at tiers 2, 3 and 5; it was up to 19.3 m (GT7, RES_1230_110200). **The troll with his pillar (LM6) stays at 0 of a hundred** in cave, mine, lair and beast_nest.
- All rows, by lord (at least 95 of a hundred are asked for). It measures halls, no clock is in it, so it is not run a second time:

| lord | red rows | per pose: rows, the least of a hundred (where) |
|---|---|---|
| deep_serpent | 65 | reels 15, 67 (flooded_depth tier 5); shows 14, 80 (lair tier 2); stands 12, 83 (lair tier 2); struck 11, 85 (lair tier 2); walks 7, 87 (lair tier 2); falls 6, 90 (lair tier 2) |
| pillar_troll | 55 | shows 14, 73 (lair tier 2); stands 14, 74 (lair tier 2); reels 13, 78 (lair tier 2); struck 5, 89 (lair tier 2); falls 5, 89 (lair tier 2); walks 4, 90 (lair tier 2) |
| basilisk | 21 | falls 8, 67 (lair tier 2); reels 5, 87 (lair tier 2); shows 5, 88 (lair tier 2); struck 1, 93 (lair tier 2); stands 1, 94 (lair tier 2); walks 1, 94 (lair tier 2) |
| cult_hierophant | 21 | reels 5, 77 (blight tier 2); falls 4, 83 (blight tier 2); stands 3, 89 (blight tier 2); struck 3, 89 (blight tier 2); walks 3, 89 (blight tier 2); shows 3, 89 (blight tier 2) |
| roost_dragon | 21 | shows 3, 0 (dragon_roost tier 2); flies 3, 0 (dragon_roost tier 2); reels 3, 2 (dragon_roost tier 2); falls 3, 7 (dragon_roost tier 5); struck 3, 15 (dragon_roost tier 5); stands 3, 17 (dragon_roost tier 5); walks 3, 20 (dragon_roost tier 5) |
| bog_hag | 20 | falls 5, 63 (blight tier 2); shows 3, 66 (blight tier 5); reels 3, 71 (blight tier 2); struck 3, 78 (blight tier 2); stands 3, 80 (blight tier 2); walks 3, 81 (blight tier 2) |
| forge_thrall | 17 | reels 3, 86 (delve_hold tier 5); struck 3, 90 (delve_hold tier 2); falls 3, 90 (delve_hold tier 5); shows 3, 90 (delve_hold tier 5); stands 3, 91 (delve_hold tier 5); walks 2, 93 (delve_hold tier 5) |
| obsidian_warden | 14 | reels 5, 88 (delve_hold tier 5); walks 2, 92 (geode tier 3); shows 3, 92 (geode tier 3); stands 2, 92 (geode tier 3); falls 1, 93 (geode tier 3); struck 1, 94 (geode tier 3) |
| den_mother | 12 | reels 3, 90 (lair tier 2); shows 2, 90 (lair tier 2); stands 2, 91 (lair tier 2); walks 2, 91 (lair tier 2); falls 2, 91 (lair tier 2); struck 1, 93 (lair tier 2) |
| naga_oracle | 12 | shows 3, 73 (flooded_depth tier 5); struck 3, 79 (flooded_depth tier 5); reels 3, 80 (flooded_depth tier 5); stands 1, 89 (flooded_depth tier 5); falls 1, 90 (flooded_depth tier 5); walks 1, 91 (flooded_depth tier 5) |
| flood_spirit | 12 | falls 2, 79 (flooded_depth tier 5); reels 2, 86 (flooded_depth tier 5); shows 2, 89 (flooded_depth tier 5); stands 2, 92 (flooded_depth tier 5); struck 2, 93 (flooded_depth tier 5); walks 2, 93 (flooded_depth tier 5) |
| goblin_warchief | 11 | shows 5, 89 (delve_hold tier 5); reels 3, 92 (warren tier 5); stands 1, 94 (warren tier 5); struck 1, 94 (warren tier 5); walks 1, 94 (warren tier 5) |
| rime_wight | 10 | shows 3, 80 (ice_cavern tier 2); reels 3, 87 (ice_cavern tier 2); struck 1, 91 (ice_cavern tier 2); walks 1, 91 (ice_cavern tier 2); falls 1, 91 (ice_cavern tier 2); stands 1, 92 (ice_cavern tier 2) |
| the troll with his pillar | 10 | LM6 10, 0 (beast_nest tier 1) |
| ember_wyrm | 9 | falls 3, 82 (lava_depth tier 2); reels 3, 87 (lava_depth tier 5); shows 3, 88 (lava_depth tier 2) |
| grey_lady | 3 | shows 3, 94 (crypt tier 5) |
| barrow_king | 1 | reels 1, 94 (barrow tier 5) |
| bandit_captain | 1 | shows 1, 94 (siege_tunnel tier 5) |

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_roost_beast | c171c09f71 | PASS | 103 | 3.9 | 0 | 0 |
| test_lord_bodies | c171c09f71 | PASS | 69 | 3.2 | 2 | 0 |
| test_creatures | c171c09f71 | **red** | 268 | 3.2 | 2 | 0 |
| test_every_script_loads | c171c09f71 | PASS | 152 | 3.2 | 2 | 0 |
| test_lord_rooms | c171c09f71 | **red** | 478 | 5.1 | 1 | 0 |

### test_creatures
```
  [FAIL] BAKED :: every creature is baked from its present data - 168 baked, stale ["black_dog", "blight_hound", "boar", "boss_obsidian_warden", "boss_pillar_troll", "boss_roost_dragon", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "cow", "deer", "dire_boar", "dog", "fox", "goat", "hyena_spirit", "jaguar", "kelpie", "lion", "lynx", "lynx_young", "mammoth", "mammoth_revena
```

### test_lord_rooms
```
  [FAIL] LM3 :: boss_barrow_king reels in barrow tier 5: air for it on 94 of a hundred of the floor (369 places)
  [FAIL] LM4 :: boss_grey_lady shows in crypt tier 5: air for it on 94 of a hundred of the floor (362 places)
  [FAIL] LM3 :: boss_basilisk falls in ruin_hideout tier 2: air for it on 89 of a hundred of the floor (308 places)
  [FAIL] LM3 :: boss_cult_hierophant reels in ruin_hideout tier 2: air for it on 92 of a hundred of the floor (441 places)
  [FAIL] LM3 :: boss_cult_hierophant falls in ruin_hideout tier 2: air for it on 94 of a hundred of the floor (441 places)
  [FAIL] LM3 :: boss_basilisk falls in ruin_hideout tier 5: air for it on 90 of a hundred of the floor (348 places)
  [FAIL] LM3 :: boss_cult_hierophant reels in ruin_hideout tier 5: air for it on 93 of a hundred of the floor (468 places)
  [FAIL] LM4 :: boss_bandit_captain shows in siege_tunnel tier 5: air for it on 94 of a hundred of the floor (319 places)
  [FAIL] LM1 :: boss_pillar_troll stands in mine tier 3: air for it on 92 of a hundred of the floor (252 places)
  [FAIL] LM3 :: boss_pillar_troll reels in mine tier 3: air for it on 93 of a hundred of the floor (252 places)
  [FAIL] LM4 :: boss_pillar_troll shows in mine tier 3: air for it on 92 of a hundred of the floor (252 places)
  [FAIL] LM1 :: boss_pillar_troll stands in mine tier 5: air for it on 91 of a hundred of the floor (265 places)
  [FAIL] LM3 :: boss_pillar_troll reels in mine tier 5: air for it on 92 of a hundred of the floor (265 places)
  [FAIL] LM4 :: boss_pillar_troll shows in mine tier 5: air for it on 92 of a hundred of the floor (265 places)
  [FAIL] LM1 :: boss_forge_thrall stands in delve_hold tier 2: air for it on 92 of a hundred of the floor (273 places)
  [FAIL] LM1 :: boss_forge_thrall struck in delve_hold tier 2: air for it on 90 of a hundred of the floor (273 places)
  [FAIL] LM2 :: boss_forge_thrall walks in delve_hold tier 2: air for it on 94 of a hundred of the floor (273 places)
  [FAIL] LM3 :: boss_forge_thrall reels in delve_hold tier 2: air for it on 87 of a hundred of the floor (273 places)
  [FAIL] LM3 :: boss_forge_thrall falls in delve_hold tier 2: air for it on 91 of a hundred of the floor (273 places)
  [FAIL] LM4 :: boss_forge_thrall shows in delve_hold tier 2: air for it on 91 of a hundred of the floor (273 places)
  [FAIL] LM4 :: boss_goblin_warchief shows in delve_hold tier 2: air for it on 92 of a hundred of the floor (363 places)
  [FAIL] LM1 :: boss_pillar_troll stands in delve_hold tier 2: air for it on 85 of a hundred of the floor (282 places)
  [FAIL] LM1 :: boss_pillar_troll struck in delve_hold tier 2: air for it on 91 of a hundred of the floor (282 places)
  [FAIL] LM2 :: boss_pillar_troll walks in delve_hold tier 2: air for it on 92 of a hundred of the floor (282 places)
  [FAIL] LM3 :: boss_pillar_troll reels in delve_hold tier 2: air for it on 85 of a hundred of the floor (282 places)
  [FAIL] LM3 :: boss_pillar_troll falls in delve_hold tier 2: air for it on 91 of a hundred of the floor (282 places)
  [FAIL] LM4 :: boss_pillar_troll shows in delve_hold tier 2: air for it on 85 of a hundred of the floor (282 places)
  [FAIL] LM3 :: boss_obsidian_warden reels in delve_hold tier 2: air for it on 91 of a hundred of the floor (327 places)
  [FAIL] LM1 :: boss_forge_thrall stands in delve_hold tier 3: air for it on 94 of a hundred of the floor (277 places)
  [FAIL] LM1 :: boss_forge_thrall struck in delve_hold tier 3: air for it on 93 of a hundred of the floor (277 places)
  [FAIL] LM3 :: boss_forge_thrall reels in delve_hold tier 3: air for it on 91 of a hundred of the floor (277 places)
  [FAIL] LM3 :: boss_forge_thrall falls in delve_hold tier 3: air for it on 93 of a hundred of the floor (277 places)
  [FAIL] LM4 :: boss_forge_thrall shows in delve_hold tier 3: air for it on 93 of a hundred of the floor (277 places)
  [FAIL] LM3 :: boss_goblin_warchief reels in delve_hold tier 3: air for it on 94 of a hundred of the floor (365 places)
  [FAIL] LM4 :: boss_goblin_warchief shows in delve_hold tier 3: air for it on 91 of a hundred of the floor (365 places)
  [FAIL] LM1 :: boss_pillar_troll stands in delve_hold tier 3: air for it on 89 of a hundred of the floor (284 places)
  [FAIL] LM1 :: boss_pillar_troll struck in delve_hold tier 3: air for it on 94 of a hundred of the floor (284 places)
  [FAIL] LM2 :: boss_pillar_troll walks in delve_hold tier 3: air for it on 94 of a hundred of the floor (284 places)
  [FAIL] LM3 :: boss_pillar_troll reels in delve_hold tier 3: air for it on 89 of a hundred of the floor (284 places)
  [FAIL] LM3 :: boss_pillar_troll falls in delve_hold tier 3: air for it on 94 of a hundred of the floor (284 places)
```
