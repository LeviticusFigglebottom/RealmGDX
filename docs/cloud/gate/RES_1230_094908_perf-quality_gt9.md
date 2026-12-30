# Result 1230_094908_perf-quality_gt9 (part, 3 to come, by GT9)
- branch: claude/prod-perf-quality @ 3a80c1f2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT9, 09:52 UTC: test_leaving_asks, test_l10n_pseudo_screens, test_pad_reach_all_screens, test_player_words.** What is not named here is free. **GT11b: these four are the END of the request's list, taken because this box is free; please leave them out.** If one runs with you already, both rows count.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_l10n_pseudo_screens | 3a80c1f2 | **FAIL** rc=5 | 151 | 4.4 | 0 |

**test_l10n_pseudo_screens** @ 3a80c1f2 (rc=5, 151 s)
```
  FAIL: new journey, your realm: 20 lines out of the tables, 46 plain (allowed 44)
  FAIL: new journey, advanced: 51 lines out of the tables, 78 plain (allowed 71)
  FAIL: new journey, where you begin: 21 lines out of the tables, 34 plain (allowed 32)
  FAIL: settings, controls: 250 lines out of the tables, 169 plain (allowed 164)
  FAIL: talk: 1 lines out of the tables, 18 plain (allowed 17)
```
