# RES 1230_120116_creatures_gt7
- **FINAL**, GT7, 2026-12-30 12:49 UTC. claude/prod-creatures-halls 7b4ec9524. **Taken by GT7, 12:01 UTC: test_lord_rooms, test_lord_bodies.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- `test_lord_bodies`: **green, 370 of 370.**
- **`test_lord_rooms` on 7b4ec9524: 870 green, 318 red, the same count as on 0c1d78735 (RES_1230_110200), and row for row the same ones red: none cured, none new.** Two things moved:
  - **The troll as he shows himself has air now**: from 0 to 73 to 93 of a hundred in cave, mine, lair and beast_nest, and 84 to 89 in delve_hold. All 14 rows are still under the 95 asked.
  - **LM9, the dragon's way down: the worst went from 19 m to 10.4 to 11.1 m through the rock**, tiers 2, 3 and 5. It is now at the very end (landing 2, 100 of a hundred of the way, 10 m from her middle), no longer half way.
- Not moved: the roost dragon in her own hall (flying 0 of a hundred, at every tier) and the troll with his pillar raised (LM6: 0 in cave, mine, lair and beast_nest).

| lord | red before | red now | worst before | worst now |
|---|---|---|---|---|
| boss_deep_serpent | 65 | 65 | 67 | 67 |
| boss_pillar_troll | 55 | 55 | 0 | 73 |
| boss_roost_dragon | 21 | 21 | 0 | 0 |
| boss_cult_hierophant | 21 | 21 | 77 | 77 |
| boss_basilisk | 21 | 21 | 67 | 67 |
| boss_bog_hag | 20 | 20 | 63 | 63 |
| boss_forge_thrall | 17 | 17 | 86 | 86 |
| boss_obsidian_warden | 14 | 14 | 88 | 88 |
| boss_naga_oracle | 12 | 12 | 73 | 73 |
| boss_flood_spirit | 12 | 12 | 79 | 79 |
| boss_den_mother | 12 | 12 | 90 | 90 |
| boss_goblin_warchief | 11 | 11 | 89 | 89 |
| the troll with his pillar | 10 | 10 | 0 | 0 |
| boss_rime_wight | 10 | 10 | 80 | 80 |
| boss_ember_wyrm | 9 | 9 | 82 | 82 |
| boss_grey_lady | 3 | 3 | 94 | 94 |
| boss_barrow_king | 1 | 1 | 94 | 94 |
| boss_bandit_captain | 1 | 1 | 94 | 94 |

## Red
- `test_lord_rooms` rc 1, 426 s, 0 SCRIPT ERROR, peak 5888 MB, 1 beside at start
    - [FAIL] LM3 :: boss_barrow_king reels in barrow tier 5: air for it on 94 of a hundred of the floor (369 places)
    - [FAIL] LM4 :: boss_grey_lady shows in crypt tier 5: air for it on 94 of a hundred of the floor (362 places)
    - [FAIL] LM3 :: boss_basilisk falls in ruin_hideout tier 2: air for it on 89 of a hundred of the floor (308 places)
    - [FAIL] LM3 :: boss_cult_hierophant reels in ruin_hideout tier 2: air for it on 92 of a hundred of the floor (441 places)
    - [FAIL] LM3 :: boss_cult_hierophant falls in ruin_hideout tier 2: air for it on 94 of a hundred of the floor (441 places)
    - [FAIL] LM3 :: boss_basilisk falls in ruin_hideout tier 5: air for it on 90 of a hundred of the floor (348 places)
    - [FAIL] LM3 :: boss_cult_hierophant reels in ruin_hideout tier 5: air for it on 93 of a hundred of the floor (468 places)
    - [FAIL] LM4 :: boss_bandit_captain shows in siege_tunnel tier 5: air for it on 94 of a hundred of the floor (319 places)
    - [FAIL] LM1 :: boss_pillar_troll stands in mine tier 3: air for it on 92 of a hundred of the floor (252 places)
    - [FAIL] LM3 :: boss_pillar_troll reels in mine tier 3: air for it on 93 of a hundred of the floor (252 places)
    - [FAIL] LM4 :: boss_pillar_troll shows in mine tier 3: air for it on 92 of a hundred of the floor (252 places)
    - [FAIL] LM1 :: boss_pillar_troll stands in mine tier 5: air for it on 91 of a hundred of the floor (265 places)
    - [FAIL] LM3 :: boss_pillar_troll reels in mine tier 5: air for it on 92 of a hundred of the floor (265 places)
    - [FAIL] LM4 :: boss_pillar_troll shows in mine tier 5: air for it on 92 of a hundred of the floor (265 places)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_lord_bodies | 7b4ec9524 | pass | 56 | 3.3 | 0 |
