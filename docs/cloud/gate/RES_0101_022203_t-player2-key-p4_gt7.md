# RES 0101_022203_t-player2-key-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 07:32 UTC. claude/cloud-t-as-player-p4 eb1142ca4. **Taken by GT7, 02:25 UTC: test_first_evening_hall, test_first_ten_minutes, test_first_evening_keys, test_evening_by_mouse.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **4 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**test_first_evening_keys FE3** ([1, 0, 0]) is the row that came and went on the previews too (1231_175233_db-evening-p4, 0101 people's FE3 requests).
With REALM_TEST_AS_BEFORE=1 it is green (267 s); one run each, and FE3 is a row that comes and goes, so this does not yet say that the hall is the cause.

## Red
- `test_first_evening_keys` rc 1, 302 s, 0 SCRIPT ERROR, peak 6442 MB, 1 beside at start
    - FAIL FE3 one place for the lens in each conversation -- [1, 0, 0]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_first_evening_hall | eb1142ca4 | pass | 334 | 5.6 | 0 |
| test_first_ten_minutes | eb1142ca4 | pass | 431 | 5.8 | 0 |
| test_evening_by_mouse | eb1142ca4 | pass | 326 | 5.6 | 0 |
| test_first_evening_keys -- REALM_TEST_AS_BEFORE=1 | eb1142ca4 | pass | 267 | 6.7 | 0 |
