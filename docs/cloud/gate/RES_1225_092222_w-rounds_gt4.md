# Result 1225_092222_w-rounds_gt4 (part, 11:25 UTC, 3 to come)
- branch: claude/cloud-w-rounds; run on 7aad9679; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 1

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_w_country_run_live | - | PASS | 245 | 4.7 | 0 | 1415 | 7aad9679 |
| test_w_far_haggle_live | - | RED (exit 1) | 126 | 4.4 | 1 | 1414 | 7aad9679 |

test_w_far_haggle_live, the failing lines:
```
  [FAIL] [FH1] in Halafell a seller haggles -- [] then [] | 
  [FAIL] [FH2] the price struck stands on his card and is what he pays -- : -1, then -1, paid 0
  [FAIL] [FH4] he does not bargain twice a day
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Dictionary')
W_FAR_HAGGLE_SUMMARY: passed=2 failed=3
```

To come: test_w_travel_live, test_w_duties_live, test_w_grain_run_live
