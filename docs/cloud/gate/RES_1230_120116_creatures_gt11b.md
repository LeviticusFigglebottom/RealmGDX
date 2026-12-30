# Result 1230_120116_creatures_gt11b (part, 1 to come, 12:28 UTC, by GT11's second session)
- branch: claude/prod-creatures-halls @ 7b4ec95246; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **1 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 12:01 UTC: the suites named here; what nobody has named is free.

Still to come: test_lord_rooms

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_lord_bodies | 7b4ec95246 | pass | 64 | 3.2 | 0 | 0 | 2 |
| test_lord_rooms | 7b4ec95246 | RED | 406 | 5.7 | 0 | 0 | 2 |

### test_lord_rooms, run 1: RED (exit 1)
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
... 278 more such lines
--- last lines
  [FAIL] LM6 :: the troll with his pillar in delve_hold tier 3: air for it on 91 of a hundred of the floor (423 places)
  [PASS] LM7 :: 22 bodies measured, 22 asked; without a row: []; without a hall: []
  [PASS] LM8 :: planted: in a hall as low as they were the hag stands upright on 33 of a hundred
SUMMARY 870 passed, 318 failed
```
