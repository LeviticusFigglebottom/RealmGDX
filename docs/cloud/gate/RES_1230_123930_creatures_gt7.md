# RES 1230_123930_creatures_gt7
- **FINAL**, GT7, 2026-12-30 16:16 UTC. claude/prod-creatures-halls e422ff97e. **Taken by GT7, 12:40 UTC: test_roost_beast, test_lord_rooms.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- `test_roost_beast`: **green, 24 of 24.**
- `test_lord_rooms` on e422ff97e: 870 green, 318 red, **the same rows and the same numbers as on 7b4ec9524 (RES_1230_120116) but for one thing: LM9, the dragon's way down from her ledge, went from 10.4 to 11.1 m down to 3.9 m of rock in her**, alike at tiers 2, 3 and 5. The 3.9 m is now at the very start (landing 1, 0 of a hundred of the way, 8 m from her middle on side 1), then it falls to 0.0 at the landing. So what is left is where she sits on the ledge, not the leap.
- Moment by moment, tier 2: 3.9 3.6 2.9 1.7 1.9 1.9 2.0 1.4 2.9 1.5 1.1 1.6 1.5 0.6 0.6 1.1 1.5 1.3 0.8 0.8 0.0

## Red
- `test_lord_rooms` rc 1, 533 s, 0 SCRIPT ERROR, peak 5354 MB, 0 beside at start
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
| test_roost_beast | e422ff97e | pass | 76 | 3.9 | 0 |
