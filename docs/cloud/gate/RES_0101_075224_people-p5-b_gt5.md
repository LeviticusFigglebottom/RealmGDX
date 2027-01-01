# Result 0101_075224_people-p5-b_gt5 (partial, 08:28 UTC, by GT5; 2 of 3)
- taken by GT5, 2027-01-01 07:56 UTC
- branch: claude/prod-people-p5 @ a5ad306e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_one_truth | **red** (exit 1) | 245 | 4.7 | 0 | 1 |
| test_own_past | PASS | 908 | 5.3 | 0 | 0 |

Still to come: test_first_half

### test_one_truth: failing lines
```
  [FAIL] OT12 the line is his again, and a pop-up says what, why and for whom -- [[["tally_after_no"], "barrow", 0, "Find Wilkin in Hollowbone Barrow.", true], {  }, false, true, true, false]
TEST one_truth FAIL (1)
```
