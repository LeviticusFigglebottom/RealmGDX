# RES 1224_230524_dungeons-db-bodies6_gt7
- **FINAL**, GT7, 2026-12-25 20:47 UTC. claude/cloud-db-bodies6 3a1efe52e. **Taken by GT7: test_db_bots, test_db_boss_duels, test_db_boss_bodies, test_s_site_dungeon_reach** (delve_e2e and db_posts_e2e are left to GT9). What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

- `test_site_dungeon_reach` is on no path of 3a1efe52e (there is `test_s_site_dungeon_reach`, which runs); it did not run.
- `test_db_boss_duels` DD1: the known row (barrow_king by guard), alone among 25 bosses three ways.

## Red
- `test_db_boss_duels` rc 1, 1210 s, 0 SCRIPT ERROR, peak 4762 MB, 2 beside at start
    - [FAIL] DD1 whoever reads it beats every boss (25), by parry, by dodge and by guard -- ["barrow_king/guard:fell boss 22%, and again"]
    - SUMMARY: 9/10 PASS, 1 FAIL

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_db_bots | 3a1efe52e | pass | 1380 | 3.8 | 0 |
| test_db_boss_bodies | 3a1efe52e | pass | 72 | 2.7 | 0 |
| test_s_site_dungeon_reach | 3a1efe52e | pass | 354 | 5.9 | yes |
