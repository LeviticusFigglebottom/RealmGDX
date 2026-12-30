# RES 1230_001214_dungeons_r29_gt7
- **in work, 2 to go**, GT7, 2026-12-30 06:03 UTC. claude/prod-dungeons-r29 6347eecd2. **Taken by GT7, 05:44 UTC: test_last_procession, test_last_procession_live, test_site_level_ahead, test_site_presets, test_site_puzzles, test_db_loot_rules, test_db_loot_roller, test_db_bosses_e2e, test_valley_site_dungeon_mount.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **6 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

- Run on the branch's next requested commit, **1b989dd74** (1230_002523), which holds 6347eecd2. The head, 8b68ad182, is work in progress and not asked for.
- `test_site_puzzles` S3: the family `bearers_fires` appears in no place of the regions looked at ("every family appears"); every other row is green.

## Red
- `test_site_puzzles` rc 1, 227 s, 0 SCRIPT ERROR, peak 3305 MB, 1 beside at start
    - [FAIL] [S3] every family appears -- missing ["bearers_fires"]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_last_procession | 1b989dd74 | pass | 58 | 3.7 | 0 |
| test_site_level_ahead | 1b989dd74 | pass | 253 | 5.5 | 0 |
| test_last_procession_live | 1b989dd74 | pass | 340 | 5.2 | yes |
| test_site_presets | 1b989dd74 | pass | 295 | 4.4 | 0 |
| test_db_loot_rules | 1b989dd74 | pass | 38 | 3.3 | 0 |
| test_db_loot_roller | 1b989dd74 | pass | 38 | 3.2 | 0 |
