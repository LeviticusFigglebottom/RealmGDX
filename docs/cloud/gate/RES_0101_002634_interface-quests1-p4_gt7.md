# RES 0101_002634_interface-quests1-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 09:20 UTC. claude/prod-interface-p4 3e4cec4d1. **Taken by GT7, 00:34 UTC: test_orientation_live, test_whole_notices, test_player_screens, test_text_fit_in_world, test_z_long_play.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **4 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

**test_z_long_play: one of the soak's 14 bands missed, S16, memory:** 3022.1 to 3042.9 MB, 408 KB a day late in the run. **Old: the same band is red on plain fab4e31a8.**

## Red
- `test_z_long_play` rc 1, 910 s, 0 SCRIPT ERROR, peak 5204 MB, 1 beside at start
    - FAIL LP4 the P soak's bands hold over 30 days (14 bands)  [["S16"]]
    - base fab4e31a8: RED too (rc 1): FAIL LP4 the P soak's bands hold over 30 days (14 bands)  [["S16"]] 890 s

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_orientation_live | 3e4cec4d1 | pass | 193 | 5.7 | yes |
| test_whole_notices | 3e4cec4d1 | pass | 36 | 3.3 | 0 |
| test_player_screens | 3e4cec4d1 | pass | 38 | 3.2 | 0 |
| test_text_fit_in_world | 3e4cec4d1 | pass | 225 | 4.9 | 0 |
