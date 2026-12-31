# Result 1231_181324_dungeons-king3-p4_gt5 (partial, 18:25 UTC, by GT5; 1 of 2)
- taken by GT5, 2026-12-31 18:14 UTC
- branch: claude/prod-dungeons-trial9-p4 @ a5b071bf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_db_barrow_king | **red** (exit 1) | 192 | 3.9 | 0 | 0 |

Still to come: test_site_composer

### test_db_barrow_king: failing lines
```
  [FAIL] BK4 he calls: one of his people comes, and when that one has fallen the next steps out some seconds later -- { &"first": 1, "waiting": 2, "after_fall": 0, "soon": 0, "later": 0 }
  [FAIL] BK5 beaten by one whose answer is the guard: 21 s, 94% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 3, "blocked": 3, "guard_break": 1 }, flanged_mace
SUMMARY: 28/30 PASS, 2 FAIL
```

## Notes
- The lane asks anew (1231_182207_dungeons-t10-p4) and lets go what was waiting here: not run.
