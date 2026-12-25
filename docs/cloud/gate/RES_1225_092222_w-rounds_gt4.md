# Result 1225_092222_w-rounds_gt4 (final)
- branch: claude/cloud-w-rounds; run on 7aad9679; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 3 pass, 1 not green; SCRIPT ERROR 1

**test_w_far_haggle_live, 2 of 5: he never gets to a seller, so nobody is asked to haggle.** The same red as GT7 has on 06ec5fee5. Halafell is there with 5 stalls; the test goes to the first of them, turns round it in eight steps and waits for a prompt with "Trade", which does not come from any side: `_open` gives [] and FH1, FH2 and FH4 follow from that (the script error too: line 123 reads the first ware of none). By reading, not traced: since a26232c18 and 7587c8e5b (batch 9) a stall in the country is only a stall while its own keeper stands behind it, and the test takes stall 0 at whatever hour he arrives. Let it take the first stall that is kept, or wait for the market's hour. Whether batch 9 alone is red too is being asked by GT7.

test_w_grain_run_live is not run on this commit: it is in batch 9 and 10 by now and the branch is far beyond it.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_w_country_run_live | - | PASS | 245 | 4.7 | 0 | 1415 | 7aad9679 |
| test_w_far_haggle_live | - | RED (exit 1) | 126 | 4.4 | 1 | 1414 | 7aad9679 |
| test_w_travel_live | - | PASS | 300 | 4.9 | 0 | 2829 | 7aad9679 |
| test_w_duties_live | - | PASS | 216 | 4.5 | 0 | 1414 | 7aad9679 |

test_w_far_haggle_live, the failing lines:
```
  [FAIL] [FH1] in Halafell a seller haggles -- [] then [] | 
  [FAIL] [FH2] the price struck stands on his card and is what he pays -- : -1, then -1, paid 0
  [FAIL] [FH4] he does not bargain twice a day
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Dictionary')
W_FAR_HAGGLE_SUMMARY: passed=2 failed=3
```
