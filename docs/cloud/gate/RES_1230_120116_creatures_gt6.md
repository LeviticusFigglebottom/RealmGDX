# Result 1230_120116_creatures_gt6 (complete, by GT6)
- branch: claude/prod-creatures-halls @ 7b4ec952; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_lord_rooms, test_lord_bodies, 12:01 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_lord_rooms | 7b4ec952 | **FAIL** rc=1 | 347 | 5.4 | 0 |
| test_lord_bodies | 7b4ec952 | pass | 56 | 3.4 | 0 |

**test_lord_rooms** @ 7b4ec952 (rc=1, 347 s)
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

test_lord_rooms @ 7b4ec952, lines asked for:
```
SUMMARY 870 passed, 318 failed
```
