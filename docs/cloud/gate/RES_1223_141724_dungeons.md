# Result 1223_141724_dungeons (part, 1 to come, 15:03 UTC, by GT8)
- branch: claude/prod-content@8cae4f82; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| loops | 0 | 100 | 0 | 0 |
| loops_on_d58d66a6 | 0 | 90 | 0 | 0 |
| op_lint | 0 | 84 | 0 | 0 |
| test_db_judge | 0 | 79 | 0 | 0 |
| test_db_kinds | 1 | 91 | 0 | 0 |

All 202 rows whole: `RES_1223_141724_dungeons_rows.md` (GT8 may push only RES_*.md files, so not in rows/*.jsonl; every line is one row).

**loops** (rc=0, 100 s)
```
101 rows
```

**loops_on_d58d66a6** (rc=0, 90 s)
```
101 rows
```

**op_lint** (rc=0, 84 s)
```
```

**test_db_judge** (rc=0, 79 s)
```
test_db_judge: 12 passed, 0 failed
```

**test_db_kinds** (rc=1, 91 s)
```
  [FAIL] [K0] 25 kinds; the twelve new ones have entrance, mood, puzzles, programme, text, real species; size text clean -- 25 kinds, missing ["den:rules"]
  [FAIL] [K2] dens at tier 1 only, 2-3 rooms on one level, no stair, lint clean; tiers read as named bands -- 97 dens, bad ["cave s5: 4 rooms 1 levels []", "cave s14: 4 rooms 1 levels []"], above tier 1 0, bands ["hold", "hold", "delve", "delve", "deep_delve", "deep_delve"]
SUMMARY: 19/21 PASS, 2 FAIL
```

**(0) All DIGEST lines agree:** the 50 of 8cae4f82 and the 50 of the same loops.gd in a checkout of d58d66a6 are the same, line for line (sorted and compared with diff). No plan of those kinds, tiers and seeds changed. Both sets stand whole in the rows file (first 8cae4f82, then d58d66a6).

op_lint: 0 open operators, from 62. test_db_judge and test_db_kinds had begun and end here; the other suites are left to 1223_145507 (ca752673), as that request says.

test_db_judge green (J1b, red at 9d3e7139, is mended). **test_db_kinds: 2 of 21 red, down from 7:** K2, some caves of tier 1 have 4 rooms where the test wants 2 or 3 (their own lint now passes, since the den may have 4: test and rules disagree); K0, no size text for "den:rules".


