# Result 1223_115642_creatures (final, 12:39 UTC, by GT5; 2 of 2)
- taken by GT5, 2026-12-23 12:15 UTC
- branch: claude/prod-lord-probe @ 642e7f5a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_lord_fights | PASS | 486 | 2.5 | 0 | 0 |
| test_db_boss_duels | **red** (exit 1) | 971 | 3.7 | 0 | 0 |

### test_db_boss_duels: failing lines
```
  [FAIL] DD1 whoever reads it beats every boss (25), by parry, by dodge and by guard -- ["barrow_king/dodge:fell boss 27%", "barrow_king/guard:fell boss 49%", "house_founder/guard:fell boss 4%", "gaoler/dodge:fell boss 6%", "grey_lady/guard:fell boss 7%"]
SUMMARY: 10/11 PASS, 1 FAIL
```
