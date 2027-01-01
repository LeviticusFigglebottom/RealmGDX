# Result 0101_013204_t-player-nights-p4_gt10 (part, 4 to come, by GT10)
- branch: claude/cloud-t-as-player-p4 @ c18a6c04; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 suites green, 2 red at the first run, 4 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

Run on the tip c18a6c0493 (four suites that ask for the old room by name, more than 3260f0880a). A red suite is played once more with REALM_TEST_AS_BEFORE=1.
**Taken by GT10, 02:06 UTC: test_n_waking_e2e, test_n_rv_words_e2e, test_n_time_e2e, test_n_weave_e2e.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_waking_e2e | c18a6c04 | **FAIL** rc=1 | 301 | 5.4 | 0 |
| test_n_rv_words_e2e | c18a6c04 | **FAIL** rc=1 | 307 | 5.2 | 0 |

**test_n_waking_e2e** @ c18a6c04 (rc=1, 301 s)
```
  [FAIL] WK11 :: a paid room is a whole night, though the band is about -- 18:21 sky 18:21 tick 2876760
```

**test_n_rv_words_e2e** @ c18a6c04 (rc=1, 307 s)
```
  [FAIL] NIGHT :: a night at the Flagon brings the morning, when the stalls are kept -- 0 min, 15:00
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
```
