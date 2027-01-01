# Result 0101_130144_interface-pr1-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-interface-p4 @ c47e765f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 suites green, 1 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 13:08 UTC: test_every_script_loads, test_sk_sheet_live, test_book_head, test_hero_page.** What is not named here is free.
test_sk_sheet_live: red in SHL5 only (a staff-bearer and a taken-over person read as themselves).
test_sk_sheet_live SHL5: red twice.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | c47e765f | pass | 157 | 3.7 | 0 |
| test_sk_sheet_live | c47e765f | **FAIL** rc=1 | 315 | 5.2 | 0 |
| test_book_head | c47e765f | pass | 197 | 5.0 | 0 |
| test_hero_page | c47e765f | pass | 46 | 3.5 | 0 |
| test_sk_sheet_live (once more) | c47e765f | **FAIL** rc=1 | 315 | 5.2 | 0 |

**test_sk_sheet_live** @ c47e765f (rc=1, 315 s)
```
FAIL SHL5 a staff-bearer and a taken-over person read as themselves  [raw: [] []; Corwin of Rosaeholt, a merchant]
sk_sheet_live: 5 checks, 1 failed
```

**test_sk_sheet_live (once more)** @ c47e765f (rc=1, 315 s)
```
FAIL SHL5 a staff-bearer and a taken-over person read as themselves  [raw: [] []; Corwin of Rosaeholt, a merchant]
sk_sheet_live: 5 checks, 1 failed
```
