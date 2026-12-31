# Result 1231_183854_dungeons-t13-p4_gt5 (final, 18:54 UTC, by GT5; 3 of 3)
- taken by GT5, 2026-12-31 18:39 UTC
- branch: claude/prod-dungeons-trial13-p4 @ 51a52917; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 189 | 3.3 | 0 | 0 |
| test_db_barrow_king | **red** (exit 1) | 152 | 3.9 | 0 | 0 |
| test_db_lord_ship | PASS | 130 | 4.1 | 0 | 0 |



### test_db_barrow_king: failing lines
```
  [FAIL] BK5 beaten by one whose answer is the guard: 21 s, 94% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 3, "blocked": 3, "guard_break": 1 }, flanged_mace
SUMMARY: 29/30 PASS, 1 FAIL
```

## Notes
- test_howe_keeper: GT3 named it first.
