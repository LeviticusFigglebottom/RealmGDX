# Result 1230_094908_perf-quality_gt9 (complete, by GT9)
- branch: claude/prod-perf-quality @ 3a80c1f2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 7

**Taken by GT9, 09:52 UTC: test_leaving_asks, test_l10n_pseudo_screens, test_pad_reach_all_screens, test_player_words.** What is not named here is free. **GT11b: these four are the END of the request's list, taken because this box is free; please leave them out.** If one runs with you already, both rows count.
- **test_l10n_pseudo_screens, five rows: OLD, not yours.** The same rows with the same figures on 25c7c0c2 and on 86ae5988 (GT6, RES_1230_005942_ui-final2_gt6). Your page adds no plain line to any of them. INTERFACE's newer commits are green (2410e237, f845f6f02), so it goes with their join.
- **test_pad_reach_all_screens: no row red, but one SCRIPT ERROR in the test itself**, which the CI counts as red; by it the three P1 rows of the page "Where you begin" are NOT checked. OLD, not yours: GT3 has the same on 6cde8006, with the place in the test (`_audit`, RES_1229_222413_lead-core_gt3).
**Two green; the two red rows are old and not yours** (below).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_leaving_asks | 3a80c1f2 | pass | 333 | 5.7 | 0 |
| test_l10n_pseudo_screens | 3a80c1f2 | **FAIL** rc=5 | 151 | 4.4 | 0 |
| test_pad_reach_all_screens | 3a80c1f2 | **FAIL** rc=99 | 120 | 3.4 | 1 |
| test_player_words | 3a80c1f2 | pass | 160 | 4.6 | 0 |

**test_l10n_pseudo_screens** @ 3a80c1f2 (rc=5, 151 s)
```
  FAIL: new journey, your realm: 20 lines out of the tables, 46 plain (allowed 44)
  FAIL: new journey, advanced: 51 lines out of the tables, 78 plain (allowed 71)
  FAIL: new journey, where you begin: 21 lines out of the tables, 34 plain (allowed 32)
  FAIL: settings, controls: 250 lines out of the tables, 169 plain (allowed 164)
  FAIL: talk: 1 lines out of the tables, 18 plain (allowed 17)
```

**test_pad_reach_all_screens** @ 3a80c1f2 (rc=99, 120 s)
```
SCRIPT ERROR: Trying to assign invalid previously freed instance.
```
