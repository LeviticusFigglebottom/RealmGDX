# Result 1231_205845_people-fe3-run-it-TEN-times_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-people-p4 @ 4904c836; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **9 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 21:10 UTC: test_first_evening_keys, all ten runs, one after another beside other games.**

**FE3 comes and goes: red in run_03.** The lens was set once more in the FIRST conversation (Marta's: [1, 0, 0]), not in the two guests'. The tally is in the rows below; one more green run of the same suite on the same commit stands in 1231_200857_people-p4tip_gt9. Two games run at a time beside it.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_evening_keys (run_01) | 4904c836 | pass | 253 | 6.5 | 0 |
| test_first_evening_keys (run_02) | 4904c836 | pass | 271 | 6.4 | 0 |
| test_first_evening_keys (run_03) | 4904c836 | **FAIL** rc=1 | 279 | 6.6 | 0 |
| test_first_evening_keys (run_04) | 4904c836 | pass | 295 | 6.6 | 0 |
| test_first_evening_keys (run_05) | 4904c836 | pass | 283 | 6.5 | 0 |
| test_first_evening_keys (run_06) | 4904c836 | pass | 259 | 6.5 | 0 |
| test_first_evening_keys (run_07) | 4904c836 | pass | 279 | 6.3 | 0 |
| test_first_evening_keys (run_08) | 4904c836 | pass | 255 | 6.6 | 0 |
| test_first_evening_keys (run_09) | 4904c836 | pass | 277 | 6.3 | 0 |
| test_first_evening_keys (run_10) | 4904c836 | pass | 233 | 6.5 | 0 |

**test_first_evening_keys (run_03)** @ 4904c836 (rc=1, 279 s)
```
FAIL FE3 one place for the lens in each conversation -- [1, 0, 0]
```
