# Result 1223_045829_perf-prompt (final, 05:57 UTC, by GT5; 15 of 15)
- branch: claude/prod-perf-prompt @ f721f6dd; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_hud_layout | PASS | 28 | 1.4 | 0 | 0 |
| test_overhaul_p1_ui_detox | PASS | 43 | 1.7 | 0 | 1 |
| test_key_as_told | PASS | 102 | 2.4 | 0 | 0 |
| test_valley_interact_pick | PASS | 94 | 2.4 | 0 | 1 |
| test_barrow_end | PASS | 144 | 2.7 | 0 | 0 |
| test_bout_and_guard | PASS | 160 | 2.4 | 0 | 0 |
| test_barrow_mouth | PASS | 279 | 2.7 | 0 | 0 |
| test_ws8b_valley_barrow | PASS | 206 | 2.7 | 0 | 1 |
| test_flagon_night_counts | PASS | 334 | 3.2 | 0 | 0 |
| test_orientation_live | PASS | 262 | 4.4 | 0 | 1 |
| test_flagon_door | PASS | 99 | 4.4 | 0 | 0 |
| test_throwing | PASS | 97 | 2.7 | 0 | 0 |
| test_m2_ux_and_knobs | **red** (exit 1) | 251 | 4.8 | 0 | 0 |
| test_items_valley_live | PASS | 102 | 2.9 | 0 | 0 |
| test_live_play_fixes_a | PASS | 67 | 2.7 | 0 | 1 |

test_m2_ux_and_knobs:
```
  [FAIL] U1 negative control: old close camera offset fails comfortable two-shot distance & head-size gates old_close d_marta=0.62 m ok=false marta_head=18.0%
M2 UX AND KNOBS FAIL 19/20
```

## Notes
- Run on the branch tip f721f6dd (033ee9b0 plus the KT9 test only), so this answers 033ee9b0 as well.
- **test_m2_ux_and_knobs is red on the base too, not from this branch.** 2d92b4e3 (the commit before the two on this branch) gives the same single failing line, 19/20, and the same 18.0 %. It is the test's own planted fault: with the old close camera Marta's head must fill more than 20 % of the frame (`TWO_SHOT_SPEAKER_HEAD_FRAC` 0.20, inn_evening.gd:2829); it now fills 17.9 to 18.0 %. The camera is still refused (`ok=false`) and stands 0.62 m off, so only the threshold for the control fails. The comment there says the limit was 25 % "for the old, larger heads".
- A second run on the tip gave the same line (17.9 %), then was killed for memory before its end; the machine was overloaded by GT5's own jobs, not by the suite.
