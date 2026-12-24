# Result 1224_011500_cloud-x-join4 (part, 17 to come, by GT6)
- branch: claude/cloud-x-join4 @ 41145e8b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 17 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

Taken by GT6, 24 December 01:14 UTC, since GT7 has more than 500 rows of next5 before it; it comes after key-looks and chart-survey-b.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_z_e_rule | 41145e8b | pass | 369 | 3.8 | 0 |
| test_first_ten_minutes | 41145e8b | **FAIL** rc=1 | 526 | 4.7 | 0 |
| test_delve_e2e | 41145e8b | pass | 279 | 4.7 | 0 |

**test_first_ten_minutes** @ 41145e8b (rc=1, 526 s)
```
  [FAIL] [TM06] scripted talk: the tie partner (tie line), Harl (request hook), Tobble's purse (a witnessed Theft) -- Marta: "" | Harl: "I was going to ask the next honest face. You'll do." | thefts=1 witnesses=6
  FAILURE: [TM06] scripted talk: the tie partner (tie line), Harl (request hook), Tobble's purse (a witnessed Theft) -- Marta: "" | Harl: "I was going to ask the next honest face. You'll do." | thefts=1 witnesses=6
```
