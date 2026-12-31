# Result 1231_190105_dungeons-t21-p4_gt3 (final, 19:08 UTC, by GT3)
- branch: claude/prod-dungeons-trial21-p4 @ 1f9a5b6cd; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_db_barrow_e2e_dodge_journey1

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_barrow_e2e_dodge_journey1 | **red** | 165 | 5.1 | 2 |

test_db_barrow_e2e_dodge_journey1:
```
  [FAIL] BE1 whatever hangs in the barrow is drawn in its own colours, not as bare white boards -- 0 pieces, bare: []
SUMMARY: 11/12 PASS, 1 FAIL
```
