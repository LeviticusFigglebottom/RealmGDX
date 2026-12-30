# Result 1230_195502_dungeons-z3_gt5 (partial, 20:11 UTC, by GT5; 8 of 10)
- taken by GT5, 2026-12-30 19:56 UTC
- branch: claude/prod-dungeons-r29-z @ 373f2e84; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_country_rumours | PASS | 169 | 4.7 | 0 | 1 |
| test_valley_site_dungeon_mount | **red** (exit 1) | 347 | 6.6 | 0 | 3 |
| test_howe_rumour | PASS | 46 | 3.3 | 0 | 0 |
| test_wild_monsters | PASS | 90 | 3.3 | 0 | 0 |
| test_creature_model_turns | PASS | 67 | 3.3 | 0 | 0 |
| test_db_bosses_unit | PASS | 75 | 3.3 | 0 | 0 |
| test_lord_bodies | PASS | 157 | 3.4 | 0 | 0 |
| test_db_lord_ship | PASS | 127 | 4.1 | 0 | 0 |

Still to come: test_valley_site_dungeon_mount_why_slot_11, test_life_dungeon_defeat

### test_valley_site_dungeon_mount: failing lines
```
  [FAIL] SM1 every mouth's slot stands as its site's own level (11 of 12)
SUMMARY: 24/25 PASS, 1 FAIL
```

## Notes
- test_site_made: GT3 claimed them first.
- test_list_guard (tools/ci/test_list_guard/test_list_guard.py, a Python check): exit 0 on 373f2e84.
