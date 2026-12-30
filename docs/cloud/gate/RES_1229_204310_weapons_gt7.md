# RES 1229_204310_weapons_gt7
- **FINAL**, GT7, 2026-12-30 11:46 UTC. claude/prod-weapons-r29 a95d29531. **Taken by GT7, 20:45 UTC: test_sk_finesse, test_near_miss, test_bout_and_guard, test_shot_as_drawn, test_throwing, test_yard_lessons_near.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **5 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

- **`test_sk_finesse`: both faults of e642390ab are gone on a95d29531** (blows and arrows land on the posts, no SCRIPT ERROR; FIN9, the whistle, green). FIN4 alone is red, the old row, the same on 86ae59887d (RES_1229_181704_weapons_gt7).

## Red
- `test_sk_finesse` rc 1, 391 s, 0 SCRIPT ERROR, peak 4827 MB, 1 beside at start
    - FAIL FIN4 planted fault (no riding perk): from 232 m the whistle is not heard; ridden, she ran at x1.00  [mode idle toast 'Bramble is too far away to hear you. Maud's lads at Harrow's Stable fetch strays, and so does any town's ostler.']

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_near_miss | a95d29531 | pass | 231 | 4.7 | 0 |
| test_bout_and_guard | a95d29531 | pass | 193 | 4.8 | 0 |
| test_throwing | a95d29531 | pass | 155 | 4.5 | 0 |
| test_shot_as_drawn | a95d29531 | pass | 281 | 4.7 | 0 |
| test_yard_lessons_near | a95d29531 | pass | 243 | 4.4 | 0 |
