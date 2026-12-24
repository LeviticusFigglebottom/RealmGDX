# Result 1224_214914_chart-survey_gt3 (final, 22:51 UTC, by GT3)
- branch: claude/prod-ui-chart-survey @ 5469db97e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

test_compass_goal, test_told_spell_keys, test_playable_wave4_wiring, test_text_fit_largest: GT8's (_gt8), not run here. test_hud_layout: not run: green on 5469db97 (GT8, GT10).

test_whole_notices: the same row as GT10 has red twice (WN1 at 1.0: the sample fits into three lines, more than three are asked); its answer explains it.

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_map_truth

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_map_truth | PASS | 240 | 3.5 | 2 |
| test_player_screens | PASS | 59 | 2.1 | 3 |
| test_whole_notices | **red** | 47 | 2.0 | 1 |

test_whole_notices:
```
CHECK FAIL WN1 1.0: every word of a long notice [3, 3]
TEST whole_notices FAIL (10 checks, 1 failed)
```
