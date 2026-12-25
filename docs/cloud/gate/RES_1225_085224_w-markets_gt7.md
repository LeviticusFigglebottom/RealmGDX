# RES 1225_085224_w-markets_gt7
- **FINAL**, GT7, 2026-12-25 20:00 UTC. claude/cloud-w-markets 06ec5fee5. **Taken by GT7, 10:23 UTC: test_w_country_run_live, test_w_far_haggle_live, test_w_grain_run_live, test_w_place_trade_live, test_n_away_markets.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **4 green, 1 red.** SCRIPT ERROR lines: 1. Orphan or leak lines: 4 suites.

- `test_w_far_haggle_live`: in Halafell no seller haggles at all ([] twice), so FH2 and FH4 fail with it; the SCRIPT ERROR is the test's, which reads the first of none. On batch 9 e6a20152c the suite is green, so it comes with this branch.

## Red
- `test_w_far_haggle_live` rc 1, 195 s, 1 SCRIPT ERROR, peak 4358 MB, 1 beside at start
    - [FAIL] [FH1] in Halafell a seller haggles -- [] then [] |
    - [FAIL] [FH2] the price struck stands on his card and is what he pays -- : -1, then -1, paid 0
    - [FAIL] [FH4] he does not bargain twice a day
    - SCRIPT ERROR: Out of bounds get index '0' (on base: 'Dictionary')
    - claude/cloud-z-batch9 e6a20152c: green 192 s

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_w_country_run_live | 06ec5fee5 | pass | 246 | 4.8 | yes |
| test_n_away_markets | 06ec5fee5 | pass | 56 | 3.0 | 0 |
| test_w_place_trade_live | 06ec5fee5 | pass | 266 | 4.4 | yes |
| test_w_grain_run_live | 06ec5fee5 | pass | 469 | 4.8 | yes |
