# Result 1230_113717_creatures_gt13 (finished, 11:46 UTC, by GT13)
- branch: claude/prod-creatures-halls @ c171c09f71; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 11:37 UTC: test_roost_beast, test_lord_rooms, test_creatures, test_lord_bodies, test_every_script_loads.** What is not named here is free.
- **3 pass, 2 not, 0 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 1


- **test_creatures, one row of 1465, KNOWN: the bake is behind its data.** BAKED: 36 creatures are stale, the three new lords among them, as on 7a0e9e44eb (GT11, RES_1230_005526). tools/creatures/bake_creatures.gd run on this commit is what the row asks for; no fault of a creature. Not run a second time.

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
